// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Tournament} from "../src/Tournament.sol";

contract TournamentEdgeTest is Test {
    uint256 private constant FEE = 1 ether;
    uint64 private constant DEADLINE = 2 days;

    address private organizer = makeAddr("organizer");
    address private trophy = makeAddr("trophy");
    address private alice = makeAddr("alice");

    function setUp() public {
        vm.warp(1 days);
    }

    function _create(uint8 count) private returns (Tournament) {
        return new Tournament(organizer, trophy, FEE, DEADLINE, count);
    }

    function _register(Tournament tournament, address captain, string memory name) private {
        vm.deal(captain, FEE);
        vm.prank(captain);
        tournament.register{value: FEE}(name);
    }

    function testConstructorRejectsTeamCountsBelowFour() public {
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        _create(0);
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        _create(2);
    }

    function testConstructorRejectsNonPowerOfTwoInRange() public {
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        _create(12);
    }

    function testFuzzConstructorRejectsUnsupportedTeamCount(uint8 count) public {
        vm.assume(count != 4 && count != 8 && count != 16);
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        _create(count);
    }

    function testFuzzRegisterRejectsWrongFee(uint256 value) public {
        vm.assume(value != FEE);
        Tournament tournament = _create(4);
        vm.deal(alice, value);
        vm.prank(alice);
        vm.expectRevert(Tournament.IncorrectEntryFee.selector);
        tournament.register{value: value}("Falcons");
    }

    function testFuzzPrizePoolGrowsWithEachRegistration(uint8 count) public {
        count = uint8(bound(count, 1, 15));
        Tournament tournament = _create(16);
        for (uint256 i = 0; i < count; i++) {
            _register(tournament, makeAddr(vm.toString(i)), "team");
        }
        assertEq(tournament.prizePool(), uint256(count) * FEE);
        assertEq(address(tournament).balance, uint256(count) * FEE);
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));
    }

    function testTeamNameOfUnregisteredAddressIsEmpty() public {
        Tournament tournament = _create(4);
        assertEq(tournament.teamNames(alice), "");
    }

    function testSixteenTeamTournamentStartsOnlyAfterExplicitStart() public {
        Tournament tournament = _create(16);

        for (uint256 i = 0; i < 15; i++) {
            _register(tournament, makeAddr(vm.toString(i)), vm.toString(i));
        }

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));

        _register(tournament, alice, "Falcons");

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));
        assertEq(tournament.getTeams().length, 16);
        assertEq(tournament.prizePool(), 16 * FEE);

        vm.prank(organizer);
        tournament.start();

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Active));
        assertEq(tournament.getTeams().length, 16);
    }

    function testTeamsKeepRegistrationOrderInEightTeamTournament() public {
        Tournament tournament = _create(8);
        address[] memory captains = new address[](8);
        for (uint256 i = 0; i < 8; i++) {
            captains[i] = makeAddr(vm.toString(i));
            _register(tournament, captains[i], "team");
        }
        address[] memory teams = tournament.getTeams();
        for (uint256 i = 0; i < 8; i++) {
            assertEq(teams[i], captains[i]);
        }
    }

    function testSameCaptainCanRegisterInDifferentTournaments() public {
        Tournament first = _create(4);
        Tournament second = _create(8);
        _register(first, alice, "Falcons");
        _register(second, alice, "Falcons");
        assertEq(first.getTeams().length, 1);
        assertEq(second.getTeams().length, 1);
    }
}
