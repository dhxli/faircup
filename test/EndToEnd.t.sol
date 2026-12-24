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

    function _playAll(Tournament tournament, uint8 teamCount) private {
        for (uint8 i = 0; i < teamCount - 1; i++) {
            (address teamA,,) = tournament.getMatch(i);
            vm.prank(organizer);
            tournament.reportResult(i, teamA);
        }
    }

    function testFullTournamentWithSponsorAndPrizes() public {
        Tournament tournament = _create(4);
        address[] memory captains = _fill(tournament, 4);
        vm.deal(backer, 2 ether);
        vm.prank(backer);
        tournament.sponsor{value: 2 ether}();

        _playAll(tournament, 4);

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
        assertEq(tournament.champion(), captains[0]);
        assertEq(tournament.runnerUp(), captains[2]);

        TrophyNFT trophy = TrophyNFT(address(factory.trophy()));
        assertEq(trophy.ownerOf(0), captains[0]);

        uint256 pool = 6 ether;
        vm.prank(captains[0]);
        tournament.claimPrize();
        vm.prank(captains[2]);
        tournament.claimPrize();

        assertEq(captains[0].balance, pool * 70 / 100);
        assertEq(captains[2].balance, pool - pool * 70 / 100);
        assertEq(address(tournament).balance, 0);
    }

    function testTournamentFinishesForEverySupportedSize() public {
        uint8[3] memory sizes = [uint8(4), 8, 16];
        for (uint256 i = 0; i < sizes.length; i++) {
            Tournament tournament = _create(sizes[i]);
            address[] memory captains = _fill(tournament, sizes[i]);
            _playAll(tournament, sizes[i]);
            assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
            assertEq(tournament.champion(), captains[0]);
            assertEq(tournament.runnerUp(), captains[sizes[i] / 2]);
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
