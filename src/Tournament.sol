// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Address} from "@openzeppelin/contracts/utils/Address.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";

interface ITrophyNFT {
    function mint(address to) external returns (uint256);
}

contract Tournament is ReentrancyGuard {
    enum State {
        Registration,
        Active,
        Finished,
        Cancelled
    }

    struct Match {
        address teamA;
        address teamB;
        address winner;
    }

    error ZeroEntryFee();
    error InvalidRegistrationDeadline();
    error InvalidTeamCount();
    error RegistrationClosed();
    error IncorrectEntryFee();
    error AlreadyRegistered();
    error CannotStart();
    error NotOrganizer();
    error TournamentNotActive();
    error MatchNotReady();
    error ResultAlreadyReported();
    error InvalidWinner();
    error TournamentNotFinished();
    error NotFinalist();
    error PrizeAlreadyClaimed();
    error CannotCancel();
    error TournamentNotCancelled();
    error NoRefundAvailable();
    error ZeroSponsorshipAmount();
    error SponsorshipClosed();

    event TeamRegistered(address indexed captain, string teamName);
    event TournamentStarted();
    event ResultReported(uint8 matchId, address winner);
    event TournamentFinished(address champion, address runnerUp);
    event PrizeClaimed(address indexed to, uint256 amount);
    event TournamentCancelled(address indexed by);
    event RefundWithdrawn(address indexed to, uint256 amount);
    event Sponsored(address indexed sponsor, uint256 amount);

    address public immutable organizer;
    ITrophyNFT public immutable trophy;
    uint256 public immutable entryFee;
    uint64 public immutable startTime;
    uint64 public immutable registrationDeadline;
    uint8 public immutable maxTeams;

    State public state;
    uint256 public prizePool;
    address public champion;
    address public runnerUp;

    address[] private teams;
    Match[] private matches;
    mapping(address => string) public teamNames;
    mapping(address => bool) private registered;
    mapping(address => bool) private prizeClaimed;
    mapping(address => uint256) public sponsorships;

    constructor(address organizer_, address trophy_, uint256 entryFee_, uint64 startTime_, uint8 maxTeams_) {
        if (entryFee_ == 0) revert ZeroEntryFee();
        if (startTime_ <= block.timestamp + 3 hours) revert InvalidRegistrationDeadline();
        if (maxTeams_ != 4 && maxTeams_ != 8 && maxTeams_ != 16) revert InvalidTeamCount();

        organizer = organizer_;
        trophy = ITrophyNFT(trophy_);
        entryFee = entryFee_;
        startTime = startTime_;
        registrationDeadline = startTime_ - 3 hours;
        maxTeams = maxTeams_;
        state = State.Registration;

        for (uint256 i = 0; i < maxTeams_ - 1; i++) {
            matches.push();
        }
    }

    function register(string calldata teamName) external payable nonReentrant {
        if (state != State.Registration || block.timestamp >= registrationDeadline || teams.length >= maxTeams) {
            revert RegistrationClosed();
        }
        if (msg.value != entryFee) revert IncorrectEntryFee();
        if (registered[msg.sender]) revert AlreadyRegistered();

        registered[msg.sender] = true;
        teams.push(msg.sender);
        teamNames[msg.sender] = teamName;
        prizePool += msg.value;
        emit TeamRegistered(msg.sender, teamName);
    }

    function start() external {
        if (state != State.Registration || teams.length != maxTeams) revert CannotStart();
        if (block.timestamp < startTime && msg.sender != organizer) revert NotOrganizer();

        for (uint256 i = teams.length - 1; i > 0; i--) {
            uint256 j = uint256(keccak256(abi.encode(block.prevrandao, block.timestamp, address(this), i))) % (i + 1);
            (teams[i], teams[j]) = (teams[j], teams[i]);
        }

        for (uint256 i = 0; i < maxTeams / 2; i++) {
            matches[i].teamA = teams[2 * i];
            matches[i].teamB = teams[2 * i + 1];
        }
        state = State.Active;
        emit TournamentStarted();
    }

    function sponsor() external payable nonReentrant {
        if (state != State.Registration && state != State.Active) revert SponsorshipClosed();
        if (msg.value == 0) revert ZeroSponsorshipAmount();

        sponsorships[msg.sender] += msg.value;
        prizePool += msg.value;

        emit Sponsored(msg.sender, msg.value);
    }

    function getTeams() external view returns (address[] memory) {
        return teams;
    }

    function getMatch(uint8 matchId) external view returns (address teamA, address teamB, address winner) {
        Match storage game = matches[matchId];
        return (game.teamA, game.teamB, game.winner);
    }

    function reportResult(uint8 matchId, address winner) external nonReentrant {
        if (msg.sender != organizer) revert NotOrganizer();
        if (state != State.Active) revert TournamentNotActive();

        Match storage game = matches[matchId];
        if (game.teamA == address(0) || game.teamB == address(0)) revert MatchNotReady();
        if (game.winner != address(0)) revert ResultAlreadyReported();
        if (winner != game.teamA && winner != game.teamB) revert InvalidWinner();

        game.winner = winner;
        emit ResultReported(matchId, winner);

        if (matchId == maxTeams - 2) {
            state = State.Finished;
            champion = winner;
            runnerUp = winner == game.teamA ? game.teamB : game.teamA;
            emit TournamentFinished(champion, runnerUp);
            trophy.mint(champion);
            return;
        }

        Match storage nextMatch = matches[maxTeams / 2 + matchId / 2];
        if (matchId % 2 == 0) {
            nextMatch.teamA = winner;
        } else {
            nextMatch.teamB = winner;
        }
    }

    function claimPrize() external nonReentrant {
        if (state != State.Finished) revert TournamentNotFinished();
        if (msg.sender != champion && msg.sender != runnerUp) revert NotFinalist();
        if (prizeClaimed[msg.sender]) revert PrizeAlreadyClaimed();

        uint256 championPrize = Math.mulDiv(prizePool, 70, 100);
        uint256 amount = msg.sender == champion ? championPrize : prizePool - championPrize;
        prizeClaimed[msg.sender] = true;
        emit PrizeClaimed(msg.sender, amount);
        Address.sendValue(payable(msg.sender), amount);
    }

    function cancel() external {
        bool underfilled = block.timestamp >= registrationDeadline && teams.length < maxTeams;
        bool canCancelRegistration = state == State.Registration && (msg.sender == organizer || underfilled);
        bool timedOut = state == State.Active && block.timestamp >= uint256(startTime) + 14 days;
        if (!canCancelRegistration && !timedOut) revert CannotCancel();

        state = State.Cancelled;
        emit TournamentCancelled(msg.sender);
    }

    function withdrawRefund() external nonReentrant {
        if (state != State.Cancelled) revert TournamentNotCancelled();

        uint256 amount = sponsorships[msg.sender];

        if (registered[msg.sender]) {
            registered[msg.sender] = false;
            amount += entryFee;
        }

        if (amount == 0) revert NoRefundAvailable();

        sponsorships[msg.sender] = 0;

        emit RefundWithdrawn(msg.sender, amount);
        Address.sendValue(payable(msg.sender), amount);
    }
}
