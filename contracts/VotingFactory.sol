// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Voting.sol";

/// @title VotingFactory - deploys isolated Voting elections (1 contract = 1 election)
/// @notice Scalable pattern: each election has its own storage and lifecycle.
contract VotingFactory {
    event ElectionCreated(address indexed owner, address indexed election, uint256 indexed electionId);

    address[] private electionsById;
    mapping(address => address[]) private electionsByOwner;

    /// @notice Deploy an empty Draft election owned by msg.sender (manual setup later).
    function createElection() external returns (address election) {
        election = address(new Voting(msg.sender));

        electionsById.push(election);
        electionsByOwner[msg.sender].push(election);

        emit ElectionCreated(msg.sender, election, electionsById.length - 1);
    }

    /// @notice Deploy and atomically initialize + open an election in one transaction.
    /// @param proposalNames list of proposal names (must be non-empty)
    /// @param voters allowlisted voters (can be empty, but then nobody can vote)
    /// @param startTime unix timestamp (seconds)
    /// @param endTime unix timestamp (seconds), must be > startTime and in the future
    function createElectionWithConfig(
        string[] calldata proposalNames,
        address[] calldata voters,
        uint64 startTime,
        uint64 endTime
    ) external returns (address election) {
        election = address(new Voting(msg.sender));

        // Initialize + open
        Voting(election).setupAndOpen(proposalNames, voters, startTime, endTime);

        electionsById.push(election);
        electionsByOwner[msg.sender].push(election);

        emit ElectionCreated(msg.sender, election, electionsById.length - 1);
    }

    // ------------------------
    // Views
    // ------------------------

    function electionCount() external view returns (uint256) {
        return electionsById.length;
    }

    function electionById(uint256 id) external view returns (address) {
        return electionsById[id];
    }

    function electionsOf(address owner) external view returns (address[] memory) {
        return electionsByOwner[owner];
    }
}