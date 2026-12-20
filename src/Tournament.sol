// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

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

    event TeamRegistered(address indexed captain, string teamName);
    event TournamentStarted();

    address public immutable organizer;
    ITrophyNFT public immutable trophy;
    uint256 public immutable entryFee;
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

    constructor(address organizer_, address trophy_, uint256 entryFee_, uint64 registrationDeadline_, uint8 maxTeams_) {
        if (entryFee_ == 0) revert ZeroEntryFee();
        if (registrationDeadline_ <= block.timestamp) revert InvalidRegistrationDeadline();
        if (maxTeams_ != 4 && maxTeams_ != 8 && maxTeams_ != 16) revert InvalidTeamCount();

        organizer = organizer_;
        trophy = ITrophyNFT(trophy_);
        entryFee = entryFee_;
        registrationDeadline = registrationDeadline_;
        maxTeams = maxTeams_;
        state = State.Registration;

        for (uint256 i = 0; i < maxTeams_ - 1; i++) {
            matches.push();
        }
    }

    function register(string calldata teamName) external payable nonReentrant {
        if (state != State.Registration || block.timestamp >= registrationDeadline) revert RegistrationClosed();
        if (msg.value != entryFee) revert IncorrectEntryFee();
        if (registered[msg.sender]) revert AlreadyRegistered();

        registered[msg.sender] = true;
        teams.push(msg.sender);
        teamNames[msg.sender] = teamName;
        prizePool += msg.value;
        emit TeamRegistered(msg.sender, teamName);

        if (teams.length == maxTeams) {
            for (uint256 i = 0; i < maxTeams / 2; i++) {
                matches[i].teamA = teams[2 * i];
                matches[i].teamB = teams[2 * i + 1];
            }
            state = State.Active;
            emit TournamentStarted();
        }
    }

    function getTeams() external view returns (address[] memory) {
        return teams;
    }

    function getMatch(uint8 matchId) external view returns (address teamA, address teamB, address winner) {
        Match storage game = matches[matchId];
        return (game.teamA, game.teamB, game.winner);
    }
}
