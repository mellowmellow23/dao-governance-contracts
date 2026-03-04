// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Voting.sol";

contract VotingTest is Test{
    Voting voting;

    address public owner = address(0xABCDEF);
    address public user1= address(0x123456);
    address public user2= address(0x789012);
    

    function setUp() public {
        // Deploy the Voting contract as the owner
        vm.prank(owner);
        voting= new Voting();
        // Owner adds proposals and opens the election
        vm.startPrank(owner);
        voting.addProposal("Alice");
        voting.addProposal("Bob");
        voting.openElection();
        vm.stopPrank();
    }
      
    function test_InitialState() public view {
        assertEq(voting.owner(), owner);
    }

    function test_UserCanVote() public {
        vm.prank(user1);
        voting.vote(0);

        assertTrue(voting.hasVoted(user1));
        assertEq(voting.votedFor(user1),0);

        (,uint256 votes) = voting.getProposal(0);
        assertEq(votes, 1);

    }

    function test_Revert_DoubleVote() public {
        vm.startPrank(user1);
        voting.vote(0);
        vm.expectRevert(Voting.AlreadyVoted.selector);
        voting.vote(0);
        vm.stopPrank();
    }

    function test_Revert_InvalidProposal() public {
        vm.prank(user1);
        vm.expectRevert(Voting.InvalidProposal.selector);
        voting.vote(99);

    }

    function test_CloseEection() public {
        vm.prank(owner);
        voting.closeElection();

        vm.prank(user2);
        vm.expectRevert(Voting.ElectionNotOpen.selector);
        voting.vote(0);

    }

    function test_Winner() public {
        vm.prank(user1);
        voting.vote(0);

        vm.prank(user2);
        voting.vote(0);

        (uint256 winId, uint256 winVotes) = voting.winner();
        assertEq(winId, 0);
        assertEq(winVotes, 2);
    }


}



