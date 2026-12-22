// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Tournament} from "./Tournament.sol";
import {TrophyNFT} from "./TrophyNFT.sol";

contract TournamentFactory {
    TrophyNFT public immutable trophy;

    address[] private tournaments;

    event TournamentCreated(address indexed tournament, address indexed organizer);

    constructor() {
        trophy = new TrophyNFT(address(this));
    }

    function createTournament(uint256 entryFee, uint64 registrationDeadline, uint8 maxTeams)
        external
        returns (address)
    {
        Tournament tournament = new Tournament(msg.sender, address(trophy), entryFee, registrationDeadline, maxTeams);

        tournaments.push(address(tournament));

        emit TournamentCreated(address(tournament), msg.sender);

        trophy.setMinter(address(tournament), true);
        return address(tournament);
    }

    function getTournaments() external view returns (address[] memory) {
        return tournaments;
    }

    function tournamentsCount() external view returns (uint256) {
        return tournaments.length;
    }
}
