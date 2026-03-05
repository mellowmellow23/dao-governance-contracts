// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/Voting.sol";

contract VotingTest is Test {
    Voting voting;

    address owner = address(0xABCD);
    address user1 = address(0x1111);
    address user2 = address(0x2222);
    address attacker = address(0x9999);

    uint64 start;
    uint64 end;

    // Manual setup path: addProposal + allowlist + openElection
    function setUp() public {
        vm.prank(owner);
        voting = new Voting(owner);

        vm.startPrank(owner);
        voting.addProposal("Alice");
        voting.addProposal("Bob");

        voting.allowVoter(user1);
        voting.allowVoter(user2);

        start = uint64(block.timestamp + 10);
        end = uint64(block.timestamp + 1000);
        voting.openElection(start, end);
        vm.stopPrank();

        vm.warp(start + 1);
    }

    function test_InitialState_ownerIsDeployer() public view {
        assertEq(voting.owner(), owner);
    }

    function test_UserCanVote_WhenAllowedAndWithinWindow() public {
        vm.prank(user1);
        voting.vote(0);

        assertTrue(voting.hasVoted(user1));
        assertEq(voting.votedFor(user1), 0);

        (, uint256 votes) = voting.getProposal(0);
        assertEq(votes, 1);
    }

    function test_Revert_NotAllowlistedCannotVote() public {
        vm.prank(attacker);
        vm.expectRevert(Voting.NotAllowedToVote.selector);
        voting.vote(0);
    }

    function test_Revert_CannotAllowVoterAfterOpen() public {
        address newVoter = address(0x3333);

        vm.prank(owner);
        vm.expectRevert(Voting.AllowlistLocked.selector);
        voting.allowVoter(newVoter);
    }

    function test_Revert_CannotRemoveVoterAfterOpen() public {
        vm.prank(owner);
        vm.expectRevert(Voting.AllowlistLocked.selector);
        voting.removeVoter(user1);
    }

    function test_Revert_VoteBeforeStart() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        vm.startPrank(owner);
        v.addProposal("Alice");
        v.allowVoter(user1);

        uint64 s = uint64(block.timestamp + 100);
        uint64 e = uint64(block.timestamp + 200);
        v.openElection(s, e);
        vm.stopPrank();

        vm.prank(user1);
        vm.expectRevert(Voting.ElectionNotOpen.selector);
        v.vote(0);
    }

    function test_Revert_VoteAfterEnd() public {
        vm.warp(end + 1);

        vm.prank(user1);
        vm.expectRevert(Voting.ElectionNotOpen.selector);
        voting.vote(0);
    }

    function test_Revert_DoubleVote() public {
        vm.prank(user1);
        voting.vote(1);

        vm.prank(user1);
        vm.expectRevert(Voting.AlreadyVoted.selector);
        voting.vote(0);
    }

    function test_Revert_InvalidProposal() public {
        vm.prank(user1);
        vm.expectRevert(Voting.InvalidProposal.selector);
        voting.vote(99);
    }

    function test_Revert_OwnerCannotCloseEarly() public {
        vm.prank(owner);
        vm.expectRevert(Voting.ElectionStillRunning.selector);
        voting.closeElection();
    }

    function test_CloseElection_AfterEndStopsVoting() public {
        vm.warp(end + 1);

        vm.prank(owner);
        voting.closeElection();

        vm.prank(user2);
        vm.expectRevert(Voting.ElectionNotOpen.selector);
        voting.vote(0);
    }

    function test_Revert_EmptyProposalName() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        vm.prank(owner);
        vm.expectRevert(Voting.EmptyProposalName.selector);
        v.addProposal("");
    }

    function test_Winner_TiePicksLowestId() public {
        vm.prank(user1);
        voting.vote(0);

        vm.prank(user2);
        voting.vote(1);

        (uint256 winId, uint256 winVotes) = voting.winner();
        assertEq(winVotes, 1);
        assertEq(winId, 0);
    }

    function test_Winner_ReturnsHighestVotes() public {
        vm.prank(user1);
        voting.vote(0);

        vm.prank(user2);
        voting.vote(0);

        (uint256 winId, uint256 winVotes) = voting.winner();
        assertEq(winId, 0);
        assertEq(winVotes, 2);
    }

    function test_Revert_NonOwnerCannotAddProposal() public {
        vm.prank(user1);
        vm.expectRevert(Voting.NotOwner.selector);
        voting.addProposal("Hacker Proposal");
    }

    function test_Revert_NonOwnerCannotOpenElection() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        vm.startPrank(owner);
        v.addProposal("Alice");
        uint64 s = uint64(block.timestamp + 10);
        uint64 e = uint64(block.timestamp + 20);
        vm.stopPrank();

        vm.prank(user1);
        vm.expectRevert(Voting.NotOwner.selector);
        v.openElection(s, e);
    }

    function test_Revert_NonOwnerCannotCloseElection() public {
        vm.warp(end + 1);

        vm.prank(user1);
        vm.expectRevert(Voting.NotOwner.selector);
        voting.closeElection();
    }

    // =========================================================
    // Atomic setup tests: setupAndOpen
    // =========================================================

    function test_SetupAndOpen_WorksAndLocksAllowlist() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        string[] memory names = new string[](2);
        names[0] = "Yes";
        names[1] = "No";

        address[] memory voters = new address[](2);
        voters[0] = user1;
        voters[1] = user2;

        uint64 s = uint64(block.timestamp + 10);
        uint64 e = uint64(block.timestamp + 1000);

        vm.prank(owner);
        v.setupAndOpen(names, voters, s, e);

        assertEq(v.proposalCount(), 2);
        assertTrue(v.allowedVoter(user1));
        assertTrue(v.allowedVoter(user2));
        assertTrue(v.allowlistLocked());
        assertEq(uint256(v.status()), uint256(Voting.Status.Open));

        vm.warp(s + 1);

        vm.prank(user1);
        v.vote(0);

        (, uint256 votes) = v.getProposal(0);
        assertEq(votes, 1);
    }

    function test_Revert_SetupAndOpen_OnlyOnce() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        string[] memory names = new string[](1);
        names[0] = "Alice";

        address[] memory voters = new address[](1);
        voters[0] = user1;

        uint64 s = uint64(block.timestamp + 10);
        uint64 e = uint64(block.timestamp + 1000);

        vm.prank(owner);
        v.setupAndOpen(names, voters, s, e);

        vm.prank(owner);
        vm.expectRevert(Voting.AlreadyInitialized.selector);
        v.setupAndOpen(names, voters, s, e);
    }

    function test_Revert_SetupAndOpen_EmptyProposalName() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        string[] memory names = new string[](1);
        names[0] = "";

        address[] memory voters = new address[](1);
        voters[0] = user1;

        uint64 s = uint64(block.timestamp + 10);
        uint64 e = uint64(block.timestamp + 1000);

        vm.prank(owner);
        vm.expectRevert(Voting.EmptyProposalName.selector);
        v.setupAndOpen(names, voters, s, e);
    }

    function test_Revert_SetupAndOpen_InvalidTimeWindow() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        string[] memory names = new string[](1);
        names[0] = "Alice";

        address[] memory voters = new address[](1);
        voters[0] = user1;

        uint64 s = uint64(block.timestamp + 100);
        uint64 e = uint64(block.timestamp + 50);

        vm.prank(owner);
        vm.expectRevert(Voting.InvalidTimeWindow.selector);
        v.setupAndOpen(names, voters, s, e);
    }

    function test_Revert_SetupAndOpen_NonOwnerNonFactory() public {
        vm.prank(owner);
        Voting v = new Voting(owner);

        string[] memory names = new string[](1);
        names[0] = "Alice";

        address[] memory voters = new address[](1);
        voters[0] = user1;

        uint64 s = uint64(block.timestamp + 10);
        uint64 e = uint64(block.timestamp + 1000);

        vm.prank(attacker);
        vm.expectRevert(Voting.NotOwner.selector);
        v.setupAndOpen(names, voters, s, e);
    }
}