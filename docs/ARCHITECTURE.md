# Architecture

## Purpose
This document explains how the Voting smart contract is structured, what each part does, and why the design choices were made.

The goal is:
- simple core logic
- predictable state transitions
- scalable storage patterns
- minimal attack surface

---

## Contract Components

### 1) Roles
**Owner/Admin**
- Creates proposals
- Opens and closes the election

This is implemented using a simple `owner` variable and an `onlyOwner` modifier.

---

### 2) Election Lifecycle
The election moves through states:

- **Draft**: proposals can be added
- **Open**: voting is allowed
- **Closed**: voting ends, results are final

This is implemented using an `enum Status { Draft, Open, Closed }` and checked with modifiers.

Why this matters:
- prevents voting too early/late
- prevents proposal changes after voting begins
- keeps logic easier to audit

---

### 3) Proposal Storage
A proposal is stored as:

- `name` (string)
- `voteCount` (uint256)

Proposals are stored in an array: `Proposal[] proposals`

Why array:
- fast indexing (proposalId)
- simple enumeration for winner calculation
- predictable storage layout

---

### 4) Voter State
Voting uses mappings for scalability:

- `mapping(address => bool) hasVoted`
- `mapping(address => uint256) votedFor` (optional, helps UX)

Why mapping:
- O(1) lookup
- avoids storing voter arrays (which would grow unbounded)
- avoids gas DoS in reads

---

## Key Functions and Responsibilities

### addProposal(name)
- onlyOwner
- only in Draft
- pushes a new proposal

### openElection()
- onlyOwner
- Draft -> Open
- requires at least 1 proposal

### vote(proposalId)
- only when Open
- checks proposalId validity
- checks voter hasn’t voted
- increments vote count
- records vote status

### closeElection()
- onlyOwner
- Open -> Closed

### winner()
- view function
- loops over proposals only (bounded by admin)
- finds the max voteCount

---

## Design Constraints (Scalability Rules)
- Never loop over voters (unbounded)
- Only loop over proposals (admin-bounded)
- Record minimal per-voter state
- Emit events for off-chain indexing

---

## Upgrade Path (Future Extensions)
This architecture supports later improvements such as:
- multiple elections (factory or electionId mapping)
- token-weighted voting (ERC20 snapshot)
- delegation
- time-based start/end
- role-based admin (multisig)

These are intentionally not included in v1 to keep the core auditable.