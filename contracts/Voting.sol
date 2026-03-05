// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Voting - allowlist + time window + locked governance + atomic setup
/// @notice Designed for one election per contract instance (factory pattern).
contract Voting {
    // ------------------------
    // Errors (cheaper than revert strings)
    // ------------------------
    error NotOwner();
    error ElectionNotOpen();
    error ElectionAlreadyOpen();
    error ElectionAlreadyClosed();
    error InvalidProposal();
    error AlreadyVoted();
    error NoProposals();
    error EmptyProposalName();
    error NotAllowedToVote();
    error InvalidTimeWindow();
    error ElectionStillRunning();
    error AllowlistLocked();
    error AlreadyInitialized();

    // ------------------------
    // Events (for indexing + transparency)
    // ------------------------
    event ProposalAdded(uint256 indexed proposalId, string name);
    event VoterAllowed(address indexed voter);
    event VoterRemoved(address indexed voter);
    event AllowlistLockedEvent();
    event ElectionOpened(uint64 startTime, uint64 endTime);
    event ElectionClosed();
    event Voted(address indexed voter, uint256 indexed proposalId);

    // ------------------------
    // State
    // ------------------------
    address public immutable owner;
    address public immutable factory;

    enum Status {
        Draft,
        Open,
        Closed
    }

    Status public status;

    // Voting window set at open time (immutable afterward)
    uint64 public startTime;
    uint64 public endTime;

    // Governance lock: once open, allowlist cannot be changed
    bool public allowlistLocked;

    // One-time init guard for atomic setup
    bool public initialized;

    struct Proposal {
        string name;
        uint256 voteCount;
    }

    Proposal[] private proposals;

    mapping(address => bool) public allowedVoter;
    mapping(address => bool) public hasVoted;
    mapping(address => uint256) public votedFor;

    // ------------------------
    // Constructor
    // ------------------------
    constructor(address _owner) {
        owner = _owner;
        factory = msg.sender;
        status = Status.Draft;
    }

    // ------------------------
    // Modifiers
    // ------------------------
    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    modifier onlyOwnerOrFactory() {
        if (msg.sender != owner && msg.sender != factory) revert NotOwner();
        _;
    }

    modifier whenOpen() {
        if (status != Status.Open) revert ElectionNotOpen();
        if (block.timestamp < startTime || block.timestamp > endTime) revert ElectionNotOpen();
        _;
    }

    // ------------------------
    // Admin: allowlist management (only before lock)
    // ------------------------
    function allowVoter(address voter) external onlyOwner {
        if (allowlistLocked) revert AllowlistLocked();
        allowedVoter[voter] = true;
        emit VoterAllowed(voter);
    }

    function removeVoter(address voter) external onlyOwner {
        if (allowlistLocked) revert AllowlistLocked();
        allowedVoter[voter] = false;
        emit VoterRemoved(voter);
    }

    // ------------------------
    // Admin: proposals (Draft only)
    // ------------------------
    function addProposal(string calldata name) external onlyOwner {
        if (status != Status.Draft) revert ElectionAlreadyOpen();
        if (bytes(name).length == 0) revert EmptyProposalName();

        proposals.push(Proposal({name: name, voteCount: 0}));
        emit ProposalAdded(proposals.length - 1, name);
    }

    // ------------------------
    // Admin: election lifecycle
    // ------------------------
    /// @notice Open election and lock allowlist; window becomes fixed.
    function openElection(uint64 _startTime, uint64 _endTime) external onlyOwner {
        if (status != Status.Draft) revert ElectionAlreadyOpen();
        if (proposals.length == 0) revert NoProposals();
        if (_endTime <= _startTime) revert InvalidTimeWindow();
        if (_endTime <= block.timestamp) revert InvalidTimeWindow();

        startTime = _startTime;
        endTime = _endTime;

        allowlistLocked = true;
        emit AllowlistLockedEvent();

        status = Status.Open;
        emit ElectionOpened(_startTime, _endTime);
    }

    /// @notice Close election only after endTime (prevents early close manipulation).
    function closeElection() external onlyOwner {
        if (status == Status.Draft) revert ElectionNotOpen();
        if (status == Status.Closed) revert ElectionAlreadyClosed();
        if (block.timestamp <= endTime) revert ElectionStillRunning();

        status = Status.Closed;
        emit ElectionClosed();
    }

    // ------------------------
    // Atomic setup (for Factory deployments)
    // ------------------------
    /// @notice One-call setup for proposals + allowlist + open election (Draft only).
    function setupAndOpen(
        string[] calldata proposalNames,
        address[] calldata voters,
        uint64 _startTime,
        uint64 _endTime
    ) external onlyOwnerOrFactory {
        if (initialized) revert AlreadyInitialized();
        if (status != Status.Draft) revert ElectionAlreadyOpen();
        if (proposalNames.length == 0) revert NoProposals();
        if (_endTime <= _startTime) revert InvalidTimeWindow();
        if (_endTime <= block.timestamp) revert InvalidTimeWindow();

        // Add proposals
        for (uint256 i = 0; i < proposalNames.length; i++) {
            if (bytes(proposalNames[i]).length == 0) revert EmptyProposalName();
            proposals.push(Proposal({name: proposalNames[i], voteCount: 0}));
            emit ProposalAdded(proposals.length - 1, proposalNames[i]);
        }

        // Allowlist voters
        for (uint256 i = 0; i < voters.length; i++) {
            allowedVoter[voters[i]] = true;
            emit VoterAllowed(voters[i]);
        }

        // Lock allowlist and open election window
        startTime = _startTime;
        endTime = _endTime;

        allowlistLocked = true;
        emit AllowlistLockedEvent();

        status = Status.Open;
        emit ElectionOpened(_startTime, _endTime);

        initialized = true;
    }

    // ------------------------
    // Voting
    // ------------------------
    function vote(uint256 proposalId) external whenOpen {
        if (!allowedVoter[msg.sender]) revert NotAllowedToVote();
        if (proposalId >= proposals.length) revert InvalidProposal();
        if (hasVoted[msg.sender]) revert AlreadyVoted();

        hasVoted[msg.sender] = true;
        votedFor[msg.sender] = proposalId;

        unchecked {
            proposals[proposalId].voteCount += 1;
        }

        emit Voted(msg.sender, proposalId);
    }

    // ------------------------
    // Views
    // ------------------------
    function proposalCount() external view returns (uint256) {
        return proposals.length;
    }

    function getProposal(uint256 proposalId)
        external
        view
        returns (string memory name, uint256 voteCount)
    {
        if (proposalId >= proposals.length) revert InvalidProposal();
        Proposal storage p = proposals[proposalId];
        return (p.name, p.voteCount);
    }

    /// @notice Tie rule: lowest proposalId wins (first max).
    function winner() external view returns (uint256 winningId, uint256 winningVotes) {
        uint256 n = proposals.length;
        if (n == 0) revert NoProposals();

        uint256 bestId;
        uint256 bestVotes;

        for (uint256 i = 0; i < n; i++) {
            uint256 v = proposals[i].voteCount;
            if (v > bestVotes) {
                bestVotes = v;
                bestId = i;
            }
        }

        return (bestId, bestVotes);
    }
}