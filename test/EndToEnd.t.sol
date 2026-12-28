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
            string memory name = vm.toString(i);
            captains[i] = makeAddr(name);
            vm.deal(captains[i], FEE);
            vm.prank(captains[i]);
            tournament.register{value: FEE}(name);
        }
    }

    function _start(Tournament tournament) private {
        vm.prank(organizer);
        tournament.start();
    }

    function _playAll(Tournament tournament, uint8 teamCount) private returns (address champion, address runnerUp) {
        for (uint8 i = 0; i < teamCount - 1; i++) {
            (address teamA, address teamB,) = tournament.getMatch(i);

            if (i == teamCount - 2) {
                champion = teamA;
                runnerUp = teamB;
            }

            vm.prank(organizer);
            tournament.reportResult(i, teamA);
        }
    }

    function _finish(uint8 teamCount, uint256 sponsorAmount)
        private
        returns (Tournament tournament, address champion, address runnerUp)
    {
        tournament = _create(teamCount);
        _fill(tournament, teamCount);

        if (sponsorAmount > 0) {
            vm.deal(backer, sponsorAmount);
            vm.prank(backer);
            tournament.sponsor{value: sponsorAmount}();
        }

        _start(tournament);
        (champion, runnerUp) = _playAll(tournament, teamCount);

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
        assertEq(tournament.champion(), champion);
        assertEq(tournament.runnerUp(), runnerUp);
    }

    function testFullTournamentWithSponsorAndPrizes() public {
        (Tournament tournament, address champion, address runnerUp) = _finish(4, 2 ether);

        TrophyNFT trophy = TrophyNFT(address(factory.trophy()));
        assertEq(trophy.ownerOf(0), champion);

        uint256 pool = 4 * FEE + 2 ether;

        vm.prank(champion);
        tournament.claimPrize();

        vm.prank(runnerUp);
        tournament.claimPrize();

        assertEq(champion.balance, pool * 70 / 100);
        assertEq(runnerUp.balance, pool - pool * 70 / 100);
        assertEq(address(tournament).balance, 0);
    }

    function testTournamentFinishesForEverySupportedSize() public {
        uint8[3] memory sizes = [uint8(4), 8, 16];

        for (uint256 i = 0; i < sizes.length; i++) {
            _finish(sizes[i], 0);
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
