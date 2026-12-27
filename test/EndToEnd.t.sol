// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Tournament} from "../src/Tournament.sol";
import {TournamentFactory} from "../src/TournamentFactory.sol";
import {TrophyNFT} from "../src/TrophyNFT.sol";

contract EndToEndTest is Test {
    uint256 private constant FEE = 1 ether;

    TournamentFactory private factory;
    address private organizer = makeAddr("organizer");
    address private backer = makeAddr("backer");

    function setUp() public {
        vm.warp(1 days);
        factory = new TournamentFactory();
    }

    function _create(uint8 teamCount) private returns (Tournament) {
        vm.prank(organizer);
        return Tournament(factory.createTournament(FEE, uint64(block.timestamp + 2 days), teamCount));
    }

    function _fill(Tournament tournament, uint8 teamCount) private returns (address[] memory captains) {
        captains = new address[](teamCount);
        for (uint256 i = 0; i < teamCount; i++) {
            captains[i] = makeAddr(vm.toString(i));
            vm.deal(captains[i], FEE);
            vm.prank(captains[i]);
            tournament.register{value: FEE}(vm.toString(i));
        }
    }

    function _start(Tournament tournament) private {
        vm.prank(organizer);
        tournament.start();
    }

    function _playAll(Tournament tournament, uint8 teamCount) private {
        for (uint8 i = 0; i < teamCount - 1; i++) {
            (address teamA,,) = tournament.getMatch(i);
            vm.prank(organizer);
            tournament.reportResult(i, teamA);
        }
    }

    function _teamA(Tournament tournament, uint8 matchId) private view returns (address teamA) {
        (teamA,,) = tournament.getMatch(matchId);
    }

    function testFullTournamentWithSponsorAndPrizes() public {
        Tournament tournament = _create(4);
        _fill(tournament, 4);
        vm.deal(backer, 2 ether);
        vm.prank(backer);
        tournament.sponsor{value: 2 ether}();

        _start(tournament);
        address expectedChampion = _teamA(tournament, 0);
        address expectedRunnerUp = _teamA(tournament, 1);
        _playAll(tournament, 4);

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
        assertEq(tournament.champion(), expectedChampion);
        assertEq(tournament.runnerUp(), expectedRunnerUp);

        TrophyNFT trophy = TrophyNFT(address(factory.trophy()));
        assertEq(trophy.ownerOf(0), expectedChampion);

        uint256 pool = 6 ether;
        vm.prank(expectedChampion);
        tournament.claimPrize();
        vm.prank(expectedRunnerUp);
        tournament.claimPrize();

        assertEq(expectedChampion.balance, pool * 70 / 100);
        assertEq(expectedRunnerUp.balance, pool - pool * 70 / 100);
        assertEq(address(tournament).balance, 0);
    }

    function testTournamentFinishesForEverySupportedSize() public {
        uint8[3] memory sizes = [uint8(4), 8, 16];
        for (uint256 i = 0; i < sizes.length; i++) {
            Tournament tournament = _create(sizes[i]);
            _fill(tournament, sizes[i]);
            _start(tournament);
            address expectedChampion = _teamA(tournament, 0);
            address expectedRunnerUp = _teamA(tournament, sizes[i] / 4);
            _playAll(tournament, sizes[i]);
            assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
            assertEq(tournament.champion(), expectedChampion);
            assertEq(tournament.runnerUp(), expectedRunnerUp);
        }
    }

    function testCancelledTournamentRefundsCaptainsAndSponsor() public {
        Tournament tournament = _create(8);
        address[] memory captains = _fill(tournament, 2);
        vm.deal(backer, 1 ether);
        vm.prank(backer);
        tournament.sponsor{value: 1 ether}();

        vm.warp(block.timestamp + 2 days);
        tournament.cancel();

        vm.prank(captains[0]);
        tournament.withdrawRefund();
        vm.prank(captains[1]);
        tournament.withdrawRefund();
        vm.prank(backer);
        tournament.withdrawRefund();

        assertEq(captains[0].balance, FEE);
        assertEq(captains[1].balance, FEE);
        assertEq(backer.balance, 1 ether);
        assertEq(address(tournament).balance, 0);
    }
}
