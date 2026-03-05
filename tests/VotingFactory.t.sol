// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/VotingFactory.sol";
import "../contracts/Voting.sol";

contract VotingFactoryTest is Test {
    VotingFactory factory;

    address alice = address(0xA11CE);
    address bob   = address(0xB0B);
    address voter1 = address(0x1111);
    address voter2 = address(0x2222);

    function setUp() public {
        factory = new VotingFactory();
    }

    // -----------------------
    // createElection (manual setup later)
    // -----------------------
    function test_CreateElection_AssignsCorrectOwnerAndDraftState() public {
        vm.prank(alice);
        address election = factory.createElection();

        Voting v = Voting(election);
        assertEq(v.owner(), alice);
        assertEq(uint256(v.status()), uint256(Voting.Status.Draft));
        assertEq(v.proposalCount(), 0);
    }

    function test_FactoryTracksCountsAndIds() public {
        vm.prank(alice);
        address e1 = factory.createElection();

        vm.prank(bob);
        address e2 = factory.createElection();

        assertEq(factory.electionCount(), 2);
        assertEq(factory.electionById(0), e1);
        assertEq(factory.electionById(1), e2);
    }

    function test_ElectionsOfOwner() public {
        vm.startPrank(alice);
        address e1 = factory.createElection();
        address e2 = factory.createElection();
        vm.stopPrank();

        address[] memory list = factory.electionsOf(alice);
        assertEq(list.length, 2);
        assertEq(list[0], e1);
        assertEq(list[1], e2);
    }

    function test_MultipleElections_AreIsolated() public {
        vm.prank(alice);
        address e1 = factory.createElection();

        vm.prank(bob);
        address e2 = factory.createElection();

        // Alice can manage her election
        vm.prank(alice);
        Voting(e1).addProposal("Alice Proposal");

        // Alice cannot manage Bob's election
        vm.prank(alice);
        vm.expectRevert(Voting.NotOwner.selector);
        Voting(e2).addProposal("Hack Bob Election");
    }

    // -----------------------
    // createElectionWithConfig (atomic setup + open)
    // -----------------------
    function test_CreateElectionWithConfig_InitializesAndOpens() public {
        string[] memory names = new string[](2);
        names[0] = "Yes";
        names[1] = "No";

        address[] memory voters = new address[](2);
        voters[0] = voter1;
        voters[1] = voter2;

        uint64 start = uint64(block.timestamp + 10);
        uint64 end = uint64(block.timestamp + 1000);

        vm.prank(alice);
        address election = factory.createElectionWithConfig(names, voters, start, end);

        Voting v = Voting(election);
        assertEq(v.owner(), alice);
        assertEq(uint256(v.status()), uint256(Voting.Status.Open));
        assertEq(v.proposalCount(), 2);
        assertTrue(v.allowedVoter(voter1));
        assertTrue(v.allowedVoter(voter2));
        assertTrue(v.allowlistLocked());

        // Warp into window and vote
        vm.warp(start + 1);
        vm.prank(voter1);
        v.vote(0);

        (, uint256 votes) = v.getProposal(0);
        assertEq(votes, 1);
    }

    function test_Revert_CreateElectionWithConfig_EmptyProposalName() public {
        string[] memory names = new string[](1);
        names[0] = "";

        address[] memory voters = new address[](1);
        voters[0] = voter1;

        uint64 start = uint64(block.timestamp + 10);
        uint64 end = uint64(block.timestamp + 1000);

        vm.prank(alice);
        vm.expectRevert(Voting.EmptyProposalName.selector);
        factory.createElectionWithConfig(names, voters, start, end);
    }

    function test_Revert_CreateElectionWithConfig_InvalidTimeWindow() public {
        string[] memory names = new string[](1);
        names[0] = "Yes";

        address[] memory voters = new address[](1);
        voters[0] = voter1;

        uint64 start = uint64(block.timestamp + 100);
        uint64 end = uint64(block.timestamp + 50);

        vm.prank(alice);
        vm.expectRevert(Voting.InvalidTimeWindow.selector);
        factory.createElectionWithConfig(names, voters, start, end);
    }
}