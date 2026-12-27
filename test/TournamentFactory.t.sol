// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Tournament} from "../src/Tournament.sol";
import {TournamentFactory} from "../src/TournamentFactory.sol";
import {TrophyNFT} from "../src/TrophyNFT.sol";

contract TournamentFactoryTest is Test {
    uint256 private constant FEE = 1 ether;
    uint64 private constant START_TIME = 2 days;

    TournamentFactory private factory;
    address private organizer = makeAddr("organizer");

    function setUp() public {
        vm.warp(1 days);
        factory = new TournamentFactory();
    }

    function testCreateTournamentWithFourTeams() public {
        vm.prank(organizer);

        address tournamentAddress = factory.createTournament(FEE, START_TIME, 4);

        assertTrue(tournamentAddress != address(0));

        Tournament tournament = Tournament(tournamentAddress);
        assertEq(tournament.maxTeams(), 4);
    }

    function testCreateTournamentWithEightTeams() public {
        vm.prank(organizer);

        address tournamentAddress = factory.createTournament(FEE, START_TIME, 8);

        Tournament tournament = Tournament(tournamentAddress);
        assertEq(tournament.maxTeams(), 8);
    }

    function testCreateTournamentWithSixteenTeams() public {
        vm.prank(organizer);

        address tournamentAddress = factory.createTournament(FEE, START_TIME, 16);

        Tournament tournament = Tournament(tournamentAddress);
        assertEq(tournament.maxTeams(), 16);
    }

    function testCreatedTournamentHasCorrectOrganizer() public {
        vm.prank(organizer);

        address tournamentAddress = factory.createTournament(FEE, START_TIME, 4);

        Tournament tournament = Tournament(tournamentAddress);

        assertEq(tournament.organizer(), organizer);
    }

    function testCreatedTournamentIsStoredAndEnabledAsMinter() public {
        vm.prank(organizer);

        address tournamentAddress = factory.createTournament(FEE, START_TIME, 4);

        assertEq(factory.tournamentsCount(), 1);

        address[] memory tournaments = factory.getTournaments();

        assertEq(tournaments.length, 1);
        assertEq(tournaments[0], tournamentAddress);

        TrophyNFT trophy = factory.trophy();
        assertTrue(trophy.isMinter(tournamentAddress));
    }

    function testCreateTwoTournaments() public {
        vm.startPrank(organizer);

        address firstTournament = factory.createTournament(FEE, START_TIME, 4);
        address secondTournament = factory.createTournament(FEE, START_TIME, 8);

        vm.stopPrank();

        address[] memory tournaments = factory.getTournaments();

        assertEq(factory.tournamentsCount(), 2);
        assertEq(tournaments.length, 2);
        assertEq(tournaments[0], firstTournament);
        assertEq(tournaments[1], secondTournament);
        assertTrue(firstTournament != secondTournament);
    }

    function testRejectsInvalidTeamCount() public {
        vm.expectRevert(Tournament.InvalidTeamCount.selector);

        factory.createTournament(FEE, START_TIME, 5);
    }

    function testFuzzRejectsInvalidTeamCount(uint8 maxTeams) public {
        vm.assume(maxTeams != 4);
        vm.assume(maxTeams != 8);
        vm.assume(maxTeams != 16);

        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        factory.createTournament(FEE, START_TIME, maxTeams);
    }

    function testRejectsStartTimeWithinThreeHours() public {
        uint64 startTime = uint64(block.timestamp + 3 hours);

        vm.expectRevert(Tournament.InvalidRegistrationDeadline.selector);
        factory.createTournament(FEE, startTime, 4);
    }

    function testCreatedTournamentHasCorrectRegistrationDeadline() public {
        address tournamentAddress = factory.createTournament(FEE, START_TIME, 4);

        Tournament tournament = Tournament(tournamentAddress);

        assertEq(tournament.startTime(), START_TIME);
        assertEq(tournament.registrationDeadline(), START_TIME - 3 hours);
    }
}
