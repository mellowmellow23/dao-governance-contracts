// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Voting.sol";

contract VotingTest is Test {
    Voting voting;

    address owner = address(0xABCD);
    address user1 = address(0x1111);
    address user2 = address(0x2222);
    address attacker = address(0x9999);

    uint64 start;
    uint64 end;

    function setUp() public {
        vm.prank(owner);
        voting = new Voting();

        // Draft: add proposals
        vm.startPrank(owner);
        voting.addProposal("Alice");
        voting.addProposal("Bob");

        // Allowlist voters
        voting.allowVoter(user1);
        voting.allowVoter(user2);

        // Open election with a time window
        start = uint64(block.timestamp + 10);
        end = uint64(block.timestamp + 1000);
        voting.openElection(start, end);
        vm.stopPrank();

        // Move time into the voting window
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

    function test_Revert_VoteBeforeStart() public {
        // fresh deployment to control timing precisely
        vm.prank(owner);
        Voting v = new Voting();

        vm.startPrank(owner);
        v.addProposal("Alice");
        v.allowVoter(user1);

        uint64 s = uint64(block.timestamp + 100);
        uint64 e = uint64(block.timestamp + 200);
        v.openElection(s, e);
        vm.stopPrank();

        // we are still before start time
        vm.prank(user1);
        vm.expectRevert(Voting.ElectionNotOpen.selector);
        v.vote(0);
    }

    function test_Revert_VoteAfterEnd() public {
        // move beyond end time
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
        // move beyond end time then close
        vm.warp(end + 1);

        vm.prank(owner);
        voting.closeElection();

        vm.prank(user2);
        vm.expectRevert(Voting.ElectionNotOpen.selector);
        voting.vote(0);
    }

    function test_Revert_EmptyProposalName() public {
        vm.prank(owner);
        Voting v = new Voting();

        vm.startPrank(owner);
        vm.expectRevert(Voting.EmptyProposalName.selector);
        v.addProposal("");
        vm.stopPrank();
    }

    function test_Winner_TiePicksLowestId() public {
        // user1 votes Alice (0), user2 votes Bob (1)
        vm.prank(user1);
        voting.vote(0);

        vm.prank(user2);
        voting.vote(1);

        // Tie: both have 1 vote. Rule: lowest proposalId wins.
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

    // -------- Access control tests (important) --------

    function test_Revert_NonOwnerCannotAddProposal() public {
        vm.prank(user1);
        vm.expectRevert(Voting.NotOwner.selector);
        voting.addProposal("Hacker Proposal");
    }

    function test_Revert_NonOwnerCannotOpenElection() public {
        vm.prank(owner);
        Voting v = new Voting();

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

    function test_Revert_CannotAllowVoterAfterOpen() public {
    address newVoter = address(0x3333);

    vm.prank(owner);
    vm.expectRevert(Voting.AllowlistLocked.selector);
    voting.allowVoter(newVoter);
}

function test_Revert_CannotRemoveVoterAfterOpen() public {
    // user1 was allowlisted in setUp, try removing after open
    vm.prank(owner);
    vm.expectRevert(Voting.AllowlistLocked.selector);
    voting.removeVoter(user1);
}
}