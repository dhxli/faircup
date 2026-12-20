// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Tournament} from "../src/Tournament.sol";

contract TournamentTest is Test {
    uint256 private constant FEE = 1 ether;
    uint64 private constant DEADLINE = 2 days;

    Tournament private tournament;
    address private organizer = makeAddr("organizer");
    address private trophy = makeAddr("trophy");
    address private alice = makeAddr("alice");
    address private bob = makeAddr("bob");
    address private carol = makeAddr("carol");
    address private dan = makeAddr("dan");

    function setUp() public {
        vm.warp(1 days);
        tournament = new Tournament(organizer, trophy, FEE, DEADLINE, 4);
    }

    function testInitialState() public view {
        assertEq(tournament.organizer(), organizer);
        assertEq(address(tournament.trophy()), trophy);
        assertEq(tournament.entryFee(), FEE);
        assertEq(tournament.registrationDeadline(), DEADLINE);
        assertEq(tournament.getTeams().length, 0);
        assertEq(tournament.prizePool(), 0);
        assertEq(tournament.champion(), address(0));
        assertEq(tournament.runnerUp(), address(0));
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));
    }

    function testConstructorRejectsZeroFee() public {
        vm.expectRevert(Tournament.ZeroEntryFee.selector);
        new Tournament(organizer, trophy, 0, DEADLINE, 4);
    }

    function testConstructorAcceptsSupportedTeamCounts() public {
        assertEq(tournament.maxTeams(), 4);
        Tournament eight = new Tournament(organizer, trophy, FEE, DEADLINE, 8);
        assertEq(eight.maxTeams(), 8);
        Tournament sixteen = new Tournament(organizer, trophy, FEE, DEADLINE, 16);
        assertEq(sixteen.maxTeams(), 16);
    }

    function testConstructorRejectsInvalidTeamCounts() public {
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        new Tournament(organizer, trophy, FEE, DEADLINE, 3);
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        new Tournament(organizer, trophy, FEE, DEADLINE, 5);
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        new Tournament(organizer, trophy, FEE, DEADLINE, 32);
    }

    function testConstructorRejectsCurrentOrPastDeadline() public {
        vm.expectRevert(Tournament.InvalidRegistrationDeadline.selector);
        new Tournament(organizer, trophy, FEE, 1 days, 4);

        vm.expectRevert(Tournament.InvalidRegistrationDeadline.selector);
        new Tournament(organizer, trophy, FEE, 1 days - 1, 4);
    }

    function testRegisterStoresCaptainNameAndFee() public {
        vm.warp(DEADLINE - 1);
        vm.expectEmit(true, false, false, true, address(tournament));
        emit Tournament.TeamRegistered(alice, "Falcons");
        _register(alice, "Falcons");

        address[] memory teams = tournament.getTeams();
        assertEq(teams.length, 1);
        assertEq(teams[0], alice);
        assertEq(tournament.teamNames(alice), "Falcons");
        assertEq(tournament.prizePool(), FEE);
        assertEq(address(tournament).balance, FEE);
    }

    function testRegisterRejectsUnderpaymentAndOverpayment() public {
        vm.deal(alice, 2 * FEE);
        vm.startPrank(alice);
        vm.expectRevert(Tournament.IncorrectEntryFee.selector);
        tournament.register{value: FEE - 1}("Falcons");
        vm.expectRevert(Tournament.IncorrectEntryFee.selector);
        tournament.register{value: FEE + 1}("Falcons");
        vm.stopPrank();

        assertEq(tournament.getTeams().length, 0);
        assertEq(tournament.prizePool(), 0);
        assertEq(alice.balance, 2 * FEE);
    }

    function testRegisterRejectsSameCaptainWithAnotherName() public {
        _register(alice, "Falcons");
        vm.expectRevert(Tournament.AlreadyRegistered.selector);
        _register(alice, "Wolves");

        assertEq(tournament.teamNames(alice), "Falcons");
        assertEq(tournament.getTeams().length, 1);
        assertEq(tournament.prizePool(), FEE);
    }

    function testRegisterRejectsDuplicateEvenIfFirstNameIsEmpty() public {
        _register(alice, "");
        vm.expectRevert(Tournament.AlreadyRegistered.selector);
        _register(alice, "Falcons");
    }

    function testRegisterRejectsAtAndAfterDeadline() public {
        vm.warp(DEADLINE);
        vm.expectRevert(Tournament.RegistrationClosed.selector);
        _register(alice, "Falcons");

        vm.warp(DEADLINE + 1);
        vm.expectRevert(Tournament.RegistrationClosed.selector);
        _register(bob, "Bears");
        assertEq(tournament.getTeams().length, 0);
    }

    function testFourthTeamStartsTournamentAndClosesRegistration() public {
        _register(alice, "Falcons");
        _register(bob, "Bears");
        _register(carol, "Wolves");
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));

        vm.expectEmit(true, false, false, true, address(tournament));
        emit Tournament.TeamRegistered(dan, "Lions");
        vm.expectEmit(address(tournament));
        emit Tournament.TournamentStarted();
        _register(dan, "Lions");

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Active));
        address eve = makeAddr("eve");
        vm.expectRevert(Tournament.RegistrationClosed.selector);
        _register(eve, "Foxes");

        address[] memory teams = tournament.getTeams();
        assertEq(teams.length, 4);
        assertEq(teams[0], alice);
        assertEq(teams[1], bob);
        assertEq(teams[2], carol);
        assertEq(teams[3], dan);
        assertEq(tournament.prizePool(), 4 * FEE);
        assertEq(address(tournament).balance, 4 * FEE);
    }

    function testEightTeamTournamentStartsOnlyOnEighthRegistration() public {
        tournament = new Tournament(organizer, trophy, FEE, DEADLINE, 8);
        for (uint256 i = 1; i <= 7; i++) {
            string memory name = vm.toString(i);
            _register(makeAddr(name), name);
        }
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));

        _register(alice, "Falcons");
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Active));

        vm.expectRevert(Tournament.RegistrationClosed.selector);
        _register(bob, "Bears");
        assertEq(tournament.getTeams().length, 8);
    }

    function _register(address captain, string memory name) private {
        vm.deal(captain, FEE);
        vm.prank(captain);
        tournament.register{value: FEE}(name);
    }
}
