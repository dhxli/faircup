// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Script} from "forge-std/Script.sol";
import {console2} from "forge-std/console2.sol";
import {Tournament} from "../src/Tournament.sol";
import {TournamentFactory} from "../src/TournamentFactory.sol";

contract Demo is Script {
    string private constant MNEMONIC = "test test test test test test test test test test test junk";

    uint256 private constant ENTRY_FEE = 0.01 ether;
    uint8 private constant MAX_TEAMS = 4;
    uint256 private constant ORGANIZER_KEY = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

    function run() external {
        vm.startBroadcast(ORGANIZER_KEY);

        TournamentFactory factory = new TournamentFactory();

        address tournamentAddress = factory.createTournament(ENTRY_FEE, uint64(block.timestamp + 4 hours), MAX_TEAMS);

        vm.stopBroadcast();

        string[4] memory names = ["Falcons", "Bears", "Wolves", "Lions"];

        for (uint32 i = 0; i < MAX_TEAMS; i++) {
            uint256 teamKey = vm.deriveKey(MNEMONIC, i + 1);

            vm.startBroadcast(teamKey);
            Tournament(tournamentAddress).register{value: ENTRY_FEE}(names[i]);
            vm.stopBroadcast();
        }

        vm.startBroadcast(ORGANIZER_KEY);
        Tournament(tournamentAddress).start();
        vm.stopBroadcast();

        address[] memory teams = Tournament(tournamentAddress).getTeams();

        vm.startBroadcast(ORGANIZER_KEY);

        Tournament(tournamentAddress).reportResult(0, teams[0]);
        Tournament(tournamentAddress).reportResult(1, teams[2]);
        Tournament(tournamentAddress).reportResult(2, teams[0]);

        vm.stopBroadcast();

        uint256 championKey;
        uint256 runnerUpKey;

        for (uint32 i = 0; i < MAX_TEAMS; i++) {
            uint256 teamKey = vm.deriveKey(MNEMONIC, i + 1);
            address teamAddress = vm.addr(teamKey);

            if (teamAddress == teams[0]) championKey = teamKey;
            if (teamAddress == teams[2]) runnerUpKey = teamKey;
        }

        vm.startBroadcast(championKey);
        Tournament(tournamentAddress).claimPrize();
        vm.stopBroadcast();

        vm.startBroadcast(runnerUpKey);
        Tournament(tournamentAddress).claimPrize();
        vm.stopBroadcast();

        console2.log("Trophy:", address(factory.trophy()));
        console2.log("Champion:", teams[0]);
        console2.log("Runner-up:", teams[2]);

        console2.log("Champion balance:", teams[0].balance);
        console2.log("Runner-up balance:", teams[2].balance);
        console2.log("Prize pool:", Tournament(tournamentAddress).prizePool());
        console2.log("Factory:", address(factory));
        console2.log("Tournament:", tournamentAddress);
    }
}
