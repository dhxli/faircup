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
}
