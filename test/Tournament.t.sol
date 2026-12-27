// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Errors} from "@openzeppelin/contracts/utils/Errors.sol";
import {Tournament} from "../src/Tournament.sol";
import {TournamentFactory} from "../src/TournamentFactory.sol";

contract TournamentTest is Test {
    uint256 private constant FEE = 1 ether;
    uint64 private constant START_TIME = 2 days;
    uint64 private constant DEADLINE = START_TIME - 3 hours;

    Tournament private tournament;
    TournamentFactory private factory;
    address private organizer = makeAddr("organizer");
    address private trophy = makeAddr("trophy");
    address private alice = makeAddr("alice");
    address private bob = makeAddr("bob");
    address private carol = makeAddr("carol");
    address private dan = makeAddr("dan");

    function setUp() public {
        vm.warp(1 days);
        tournament = new Tournament(organizer, trophy, FEE, START_TIME, 4);
    }

    function testInitialState() public view {
        assertEq(tournament.organizer(), organizer);
        assertEq(address(tournament.trophy()), trophy);
        assertEq(tournament.entryFee(), FEE);
        assertEq(tournament.startTime(), START_TIME);
        assertEq(tournament.registrationDeadline(), DEADLINE);
        assertEq(tournament.getTeams().length, 0);
        assertEq(tournament.prizePool(), 0);
        assertEq(tournament.champion(), address(0));
        assertEq(tournament.runnerUp(), address(0));
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));
    }

    function testConstructorRejectsZeroFee() public {
        vm.expectRevert(Tournament.ZeroEntryFee.selector);
        new Tournament(organizer, trophy, 0, START_TIME, 4);
    }

    function testConstructorAcceptsSupportedTeamCounts() public {
        assertEq(tournament.maxTeams(), 4);
        Tournament eight = new Tournament(organizer, trophy, FEE, START_TIME, 8);
        assertEq(eight.maxTeams(), 8);
        Tournament sixteen = new Tournament(organizer, trophy, FEE, START_TIME, 16);
        assertEq(sixteen.maxTeams(), 16);
    }

    function testConstructorRejectsInvalidTeamCounts() public {
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        new Tournament(organizer, trophy, FEE, START_TIME, 3);
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        new Tournament(organizer, trophy, FEE, START_TIME, 5);
        vm.expectRevert(Tournament.InvalidTeamCount.selector);
        new Tournament(organizer, trophy, FEE, START_TIME, 32);
    }

    function testConstructorRejectsCurrentOrPastStartTime() public {
        vm.expectRevert(Tournament.InvalidRegistrationDeadline.selector);
        new Tournament(organizer, trophy, FEE, 1 days, 4);

        vm.expectRevert(Tournament.InvalidRegistrationDeadline.selector);
        new Tournament(organizer, trophy, FEE, 1 days - 1, 4);
    }

    function testStartTimeMustBeMoreThanThreeHoursAway() public {
        uint64 limit = uint64(block.timestamp) + 3 hours;
        vm.expectRevert(Tournament.InvalidRegistrationDeadline.selector);
        new Tournament(organizer, trophy, FEE, limit - 1, 4);
        vm.expectRevert(Tournament.InvalidRegistrationDeadline.selector);
        new Tournament(organizer, trophy, FEE, limit, 4);

        Tournament valid = new Tournament(organizer, trophy, FEE, limit + 1, 4);
        assertEq(valid.registrationDeadline(), block.timestamp + 1);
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

    function testFullTournamentWaitsForStartAndRejectsExtraTeam() public {
        _register(alice, "Falcons");
        _register(bob, "Bears");
        _register(carol, "Wolves");
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));

        vm.expectEmit(true, false, false, true, address(tournament));
        emit Tournament.TeamRegistered(dan, "Lions");
        _register(dan, "Lions");

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));
        _assertMatch(0, address(0), address(0), address(0));
        _assertMatch(1, address(0), address(0), address(0));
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

    function testOrganizerStartsFullTournamentEarly() public {
        _fillTournament(8);
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Registration));

        vm.expectEmit(address(tournament));
        emit Tournament.TournamentStarted();
        vm.prank(organizer);
        tournament.start();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Active));

        vm.expectRevert(Tournament.RegistrationClosed.selector);
        _register(bob, "Bears");
        assertEq(tournament.getTeams().length, 8);
    }

    function testOnlyOrganizerCanStartBeforeStartTime() public {
        _fillTournament(4);
        vm.warp(START_TIME - 1);
        vm.expectRevert(Tournament.NotOrganizer.selector);
        tournament.start();

        vm.prank(organizer);
        tournament.start();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Active));
    }

    function testAnyoneCanStartAtStartTime() public {
        _fillTournament(4);
        vm.warp(START_TIME);
        tournament.start();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Active));
    }

    function testAnyoneCanStartAfterStartTime() public {
        _fillTournament(4);
        vm.warp(START_TIME + 1);
        tournament.start();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Active));
    }

    function testIncompleteTournamentCannotStart() public {
        _register(alice, "Falcons");
        vm.prank(organizer);
        vm.expectRevert(Tournament.CannotStart.selector);
        tournament.start();

        vm.warp(START_TIME);
        vm.expectRevert(Tournament.CannotStart.selector);
        tournament.start();
    }

    function testCannotStartTwice() public {
        address[] memory teams = _startTournament(4);
        vm.prank(organizer);
        vm.expectRevert(Tournament.CannotStart.selector);
        tournament.start();
        assertEq(tournament.getTeams(), teams);
    }

    function testShuffleKeepsEveryTeamExactlyOnce() public {
        _fillTournament(16);
        address[] memory original = tournament.getTeams();
        vm.prank(organizer);
        tournament.start();
        address[] memory shuffled = tournament.getTeams();

        assertEq(shuffled.length, original.length);
        for (uint256 i = 0; i < original.length; i++) {
            uint256 count;
            for (uint256 j = 0; j < shuffled.length; j++) {
                if (shuffled[j] == original[i]) count++;
            }
            assertEq(count, 1);
        }
        for (uint8 i = 0; i < 8; i++) {
            _assertMatch(i, shuffled[2 * i], shuffled[2 * i + 1], address(0));
        }
    }

    function testDifferentPrevrandaoChangesTeamOrder() public {
        _fillTournament(16);
        uint256 snapshot = vm.snapshotState();
        vm.prevrandao(bytes32(uint256(1)));
        vm.prank(organizer);
        tournament.start();
        address[] memory first = tournament.getTeams();

        assertTrue(vm.revertToState(snapshot));
        vm.prevrandao(bytes32(uint256(2)));
        vm.prank(organizer);
        tournament.start();
        assertNotEq(first, tournament.getTeams());
    }

    function testFourTeamTournamentFinishes() public {
        address[] memory teams = _startTournament(4);
        _assertMatch(0, teams[0], teams[1], address(0));
        _assertMatch(1, teams[2], teams[3], address(0));
        _assertMatch(2, address(0), address(0), address(0));

        vm.startPrank(organizer);
        tournament.reportResult(1, teams[3]);
        _assertMatch(2, address(0), teams[3], address(0));
        tournament.reportResult(0, teams[0]);
        _assertMatch(2, teams[0], teams[3], address(0));

        vm.expectEmit(address(tournament));
        emit Tournament.ResultReported(2, teams[3]);
        vm.expectEmit(address(tournament));
        emit Tournament.TournamentFinished(teams[3], teams[0]);
        tournament.reportResult(2, teams[3]);
        vm.stopPrank();

        _assertMatch(2, teams[0], teams[3], teams[3]);
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
        assertEq(tournament.champion(), teams[3]);
        assertEq(tournament.runnerUp(), teams[0]);
        assertEq(factory.trophy().ownerOf(0), teams[3]);
        assertEq(factory.trophy().balanceOf(teams[3]), 1);
        assertEq(factory.trophy().balanceOf(teams[0]), 0);
    }

    function testEightTeamTournamentFinishes() public {
        address[] memory teams = _startTournament(8);
        vm.startPrank(organizer);
        tournament.reportResult(0, teams[1]);
        tournament.reportResult(1, teams[2]);
        tournament.reportResult(2, teams[5]);
        tournament.reportResult(3, teams[6]);
        _assertMatch(4, teams[1], teams[2], address(0));
        _assertMatch(5, teams[5], teams[6], address(0));

        tournament.reportResult(5, teams[5]);
        tournament.reportResult(4, teams[2]);
        _assertMatch(6, teams[2], teams[5], address(0));
        tournament.reportResult(6, teams[2]);
        vm.stopPrank();

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
        assertEq(tournament.champion(), teams[2]);
        assertEq(tournament.runnerUp(), teams[5]);
    }

    function testSixteenTeamTournamentFinishes() public {
        address[] memory teams = _startTournament(16);
        vm.startPrank(organizer);
        for (uint8 i = 0; i < 8; i++) {
            tournament.reportResult(i, teams[2 * i]);
        }
        for (uint8 i = 0; i < 4; i++) {
            tournament.reportResult(8 + i, teams[4 * i]);
        }
        tournament.reportResult(12, teams[4]);
        tournament.reportResult(13, teams[12]);
        _assertMatch(14, teams[4], teams[12], address(0));
        tournament.reportResult(14, teams[12]);
        vm.stopPrank();

        assertEq(uint256(tournament.state()), uint256(Tournament.State.Finished));
        assertEq(tournament.champion(), teams[12]);
        assertEq(tournament.runnerUp(), teams[4]);
    }

    function testReportResultRejectsDuringRegistration() public {
        vm.prank(organizer);
        vm.expectRevert(Tournament.TournamentNotActive.selector);
        tournament.reportResult(0, alice);
    }

    function testReportResultRejectsNonOrganizer() public {
        address[] memory teams = _startTournament(4);
        vm.prank(teams[0]);
        vm.expectRevert(Tournament.NotOrganizer.selector);
        tournament.reportResult(0, teams[0]);
    }

    function testReportResultRejectsWinnerFromAnotherMatch() public {
        address[] memory teams = _startTournament(4);
        vm.prank(organizer);
        vm.expectRevert(Tournament.InvalidWinner.selector);
        tournament.reportResult(0, teams[2]);
    }

    function testReportResultRejectsSecondResult() public {
        address[] memory teams = _startTournament(4);
        vm.startPrank(organizer);
        tournament.reportResult(0, teams[0]);
        vm.expectRevert(Tournament.ResultAlreadyReported.selector);
        tournament.reportResult(0, teams[1]);
        vm.stopPrank();
        _assertMatch(0, teams[0], teams[1], teams[0]);
    }

    function testFinalRequiresBothTeams() public {
        address[] memory teams = _startTournament(4);
        vm.startPrank(organizer);
        vm.expectRevert(Tournament.MatchNotReady.selector);
        tournament.reportResult(2, teams[0]);

        tournament.reportResult(0, teams[0]);
        vm.expectRevert(Tournament.MatchNotReady.selector);
        tournament.reportResult(2, teams[0]);
        vm.stopPrank();
    }

    function testReportResultRejectsAfterFinal() public {
        address[] memory teams = _finishTournament();
        vm.prank(organizer);
        vm.expectRevert(Tournament.TournamentNotActive.selector);
        tournament.reportResult(2, teams[2]);
    }

    function testFinalistsClaimPrizes() public {
        address[] memory teams = _finishTournament();
        assertEq(address(tournament).balance, 4 ether);

        vm.expectEmit(true, false, false, true, address(tournament));
        emit Tournament.PrizeClaimed(teams[0], 2.8 ether);
        vm.prank(teams[0]);
        tournament.claimPrize();
        assertEq(teams[0].balance, 2.8 ether);

        vm.expectEmit(true, false, false, true, address(tournament));
        emit Tournament.PrizeClaimed(teams[2], 1.2 ether);
        vm.prank(teams[2]);
        tournament.claimPrize();
        assertEq(teams[2].balance, 1.2 ether);
        assertEq(address(tournament).balance, 0);
    }

    function testClaimPrizeRejectsBeforeFinal() public {
        address[] memory teams = _startTournament(4);
        vm.prank(teams[0]);
        vm.expectRevert(Tournament.TournamentNotFinished.selector);
        tournament.claimPrize();
    }

    function testClaimPrizeRejectsNonFinalist() public {
        address[] memory teams = _finishTournament();
        vm.prank(teams[1]);
        vm.expectRevert(Tournament.NotFinalist.selector);
        tournament.claimPrize();
    }

    function testClaimPrizeRejectsSecondClaim() public {
        address[] memory teams = _finishTournament();
        vm.startPrank(teams[2]);
        tournament.claimPrize();
        vm.expectRevert(Tournament.PrizeAlreadyClaimed.selector);
        tournament.claimPrize();
        vm.stopPrank();
        assertEq(address(tournament).balance, 2.8 ether);
    }

    function testPrizeCanBeClaimedAfterFailedTransfer() public {
        address[] memory teams = _finishTournament();
        vm.mockCallRevert(teams[0], bytes(""), "");
        vm.prank(teams[0]);
        vm.expectRevert(Errors.FailedCall.selector);
        tournament.claimPrize();

        vm.clearMockedCalls();
        vm.prank(teams[0]);
        tournament.claimPrize();
        assertEq(teams[0].balance, 2.8 ether);
    }

    function testSponsorIncreasesPrizePoolDuringRegistration() public {
        address sponsor = makeAddr("sponsor");
        vm.deal(sponsor, 1 ether);

        vm.prank(sponsor);
        tournament.sponsor{value: 1 ether}();

        assertEq(tournament.prizePool(), 1 ether);
        assertEq(tournament.sponsorships(sponsor), 1 ether);
    }

    function testSponsorIncreasesPrizePoolDuringActive() public {
        _startTournament(4);

        address sponsor = makeAddr("activeSponsor");
        vm.deal(sponsor, 1 ether);

        vm.prank(sponsor);
        tournament.sponsor{value: 1 ether}();

        assertEq(tournament.prizePool(), 5 ether);
        assertEq(tournament.sponsorships(sponsor), 1 ether);
    }

    function testSponsorRejectsZeroAmount() public {
        address sponsor = makeAddr("sponsor");

        vm.prank(sponsor);
        vm.expectRevert(Tournament.ZeroSponsorshipAmount.selector);
        tournament.sponsor();

        assertEq(tournament.prizePool(), 0);
    }

    function testSponsorRevertsAfterFinished() public {
        _finishTournament();

        address sponsor = makeAddr("sponsor");
        vm.deal(sponsor, 1 ether);

        vm.prank(sponsor);
        vm.expectRevert(Tournament.SponsorshipClosed.selector);
        tournament.sponsor{value: 1 ether}();
    }

    function testSponsorRevertsAfterCancelled() public {
        vm.prank(organizer);
        tournament.cancel();

        address sponsor = makeAddr("sponsor");
        vm.deal(sponsor, 1 ether);

        vm.prank(sponsor);
        vm.expectRevert(Tournament.SponsorshipClosed.selector);
        tournament.sponsor{value: 1 ether}();
    }

    function testSponsorshipIncreasesChampionPrize() public {
        address[] memory teams = _startTournament(4);

        address sponsor = makeAddr("sponsor");
        vm.deal(sponsor, 1 ether);

        vm.prank(sponsor);
        tournament.sponsor{value: 1 ether}();

        vm.startPrank(organizer);
        tournament.reportResult(0, teams[0]);
        tournament.reportResult(1, teams[2]);
        tournament.reportResult(2, teams[0]);
        vm.stopPrank();

        vm.prank(teams[0]);
        tournament.claimPrize();

        assertEq(teams[0].balance, 3.5 ether);
    }

    function testSponsorCanRefundAfterCancellation() public {
        address sponsor = makeAddr("sponsor");
        vm.deal(sponsor, 1 ether);

        vm.prank(sponsor);
        tournament.sponsor{value: 1 ether}();

        vm.prank(organizer);
        tournament.cancel();

        vm.prank(sponsor);
        tournament.withdrawRefund();

        assertEq(sponsor.balance, 1 ether);
        assertEq(address(tournament).balance, 0);
    }

    function testCaptainCanRefundEntryFeeAndSponsorship() public {
        address captain = makeAddr("captain");
        _register(captain, "Captain Team");

        vm.deal(captain, 2 ether);

        vm.prank(captain);
        tournament.sponsor{value: 1 ether}();

        vm.prank(organizer);
        tournament.cancel();

        vm.prank(captain);
        tournament.withdrawRefund();

        assertEq(captain.balance, 3 ether);
        assertEq(address(tournament).balance, 0);
    }

    function testFuzzPrizePayoutsDoNotExceedPrizePool(uint256 sponsorAmount) public {
        vm.assume(sponsorAmount > 0 && sponsorAmount <= 100 ether);

        address[] memory teams = _startTournament(4);

        address sponsor = makeAddr("sponsor");
        vm.deal(sponsor, sponsorAmount);

        vm.prank(sponsor);
        tournament.sponsor{value: sponsorAmount}();

        vm.startPrank(organizer);
        tournament.reportResult(0, teams[0]);
        tournament.reportResult(1, teams[2]);
        tournament.reportResult(2, teams[0]);
        vm.stopPrank();

        vm.prank(teams[0]);
        tournament.claimPrize();

        vm.prank(teams[2]);
        tournament.claimPrize();

        uint256 totalPayout = teams[0].balance + teams[2].balance;
        assertLe(totalPayout, tournament.prizePool());
    }

    function testSponsorCannotRefundTwice() public {
        address sponsor = makeAddr("sponsor");
        vm.deal(sponsor, 1 ether);

        vm.prank(sponsor);
        tournament.sponsor{value: 1 ether}();

        vm.prank(organizer);
        tournament.cancel();

        vm.prank(sponsor);
        tournament.withdrawRefund();

        vm.prank(sponsor);
        vm.expectRevert(Tournament.NoRefundAvailable.selector);
        tournament.withdrawRefund();
    }

    function testOrganizerCancelsDuringRegistration() public {
        _register(alice, "Falcons");
        vm.expectEmit(true, false, false, false, address(tournament));
        emit Tournament.TournamentCancelled(organizer);
        vm.prank(organizer);
        tournament.cancel();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Cancelled));

        vm.expectRevert(Tournament.RegistrationClosed.selector);
        _register(bob, "Bears");
    }

    function testAnyoneCanCancelIncompleteTournamentAtDeadline() public {
        _register(alice, "Falcons");
        vm.warp(DEADLINE - 1);
        vm.expectRevert(Tournament.CannotCancel.selector);
        tournament.cancel();

        vm.warp(DEADLINE);
        tournament.cancel();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Cancelled));
    }

    function testOnlyOrganizerCanCancelFullTournamentWaitingForStart() public {
        _fillTournament(4);
        vm.warp(DEADLINE);
        vm.expectRevert(Tournament.CannotCancel.selector);
        tournament.cancel();

        vm.warp(START_TIME + 1);
        vm.expectRevert(Tournament.CannotCancel.selector);
        tournament.cancel();
        vm.prank(organizer);
        tournament.cancel();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Cancelled));

        vm.expectRevert(Tournament.CannotStart.selector);
        tournament.start();
    }

    function testActiveTournamentCanOnlyBeCancelledAfterTimeout() public {
        _startTournament(4);
        vm.warp(START_TIME + 14 days - 1);
        vm.prank(organizer);
        vm.expectRevert(Tournament.CannotCancel.selector);
        tournament.cancel();

        vm.warp(START_TIME + 14 days);
        tournament.cancel();
        assertEq(uint256(tournament.state()), uint256(Tournament.State.Cancelled));
    }

    function testFinishedTournamentCannotBeCancelledAfterTimeout() public {
        _finishTournament();
        vm.warp(START_TIME + 15 days);
        vm.expectRevert(Tournament.CannotCancel.selector);
        tournament.cancel();
    }

    function testCannotCancelTwice() public {
        vm.prank(organizer);
        tournament.cancel();
        vm.warp(START_TIME + 15 days);
        vm.expectRevert(Tournament.CannotCancel.selector);
        tournament.cancel();
    }

    function testCaptainsWithdrawTheirOwnFees() public {
        _register(alice, "Falcons");
        _register(bob, "Bears");
        vm.prank(organizer);
        tournament.cancel();

        vm.expectEmit(true, false, false, true, address(tournament));
        emit Tournament.RefundWithdrawn(alice, FEE);
        vm.prank(alice);
        tournament.withdrawRefund();
        assertEq(alice.balance, FEE);
        assertEq(address(tournament).balance, FEE);

        vm.prank(bob);
        tournament.withdrawRefund();
        assertEq(bob.balance, FEE);
        assertEq(address(tournament).balance, 0);
    }

    function testRefundRejectsBeforeCancellation() public {
        _register(alice, "Falcons");
        vm.prank(alice);
        vm.expectRevert(Tournament.TournamentNotCancelled.selector);
        tournament.withdrawRefund();
    }

    function testRefundRejectsUnregisteredAddress() public {
        _register(alice, "Falcons");
        vm.warp(DEADLINE);
        tournament.cancel();
        vm.prank(bob);
        vm.expectRevert(Tournament.NoRefundAvailable.selector);
        tournament.withdrawRefund();
    }

    function testRefundRejectsSecondWithdrawal() public {
        _register(alice, "Falcons");
        _register(bob, "Bears");
        vm.warp(DEADLINE);
        tournament.cancel();

        vm.startPrank(alice);
        tournament.withdrawRefund();
        vm.expectRevert(Tournament.NoRefundAvailable.selector);
        tournament.withdrawRefund();
        vm.stopPrank();
        assertEq(address(tournament).balance, FEE);
    }

    function testAllTeamsCanWithdrawAfterTimeout() public {
        address[] memory teams = _startTournament(4);
        vm.prank(organizer);
        tournament.reportResult(0, teams[0]);
        vm.warp(START_TIME + 14 days);
        tournament.cancel();

        for (uint256 i = 0; i < teams.length; i++) {
            vm.prank(teams[i]);
            tournament.withdrawRefund();
            assertEq(teams[i].balance, FEE);
        }
        assertEq(address(tournament).balance, 0);
    }

    function _finishTournament() private returns (address[] memory) {
        address[] memory teams = _startTournament(4);
        vm.startPrank(organizer);
        tournament.reportResult(0, teams[0]);
        tournament.reportResult(1, teams[2]);
        tournament.reportResult(2, teams[0]);
        vm.stopPrank();
        return teams;
    }

    function _fillTournament(uint8 size) private {
        factory = new TournamentFactory();
        vm.prank(organizer);
        tournament = Tournament(factory.createTournament(FEE, START_TIME, size));
        for (uint256 i = 1; i <= size; i++) {
            string memory name = vm.toString(i);
            _register(makeAddr(name), name);
        }
    }

    function _startTournament(uint8 size) private returns (address[] memory) {
        _fillTournament(size);
        vm.prank(organizer);
        tournament.start();
        return tournament.getTeams();
    }

    function _assertMatch(uint8 id, address expectedA, address expectedB, address expectedWinner) private view {
        (address teamA, address teamB, address winner) = tournament.getMatch(id);
        assertEq(teamA, expectedA);
        assertEq(teamB, expectedB);
        assertEq(winner, expectedWinner);
    }

    function _register(address captain, string memory name) private {
        vm.deal(captain, FEE);
        vm.prank(captain);
        tournament.register{value: FEE}(name);
    }
}
