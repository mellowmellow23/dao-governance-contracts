# Smart Contract Security Notes

This document summarizes the main security considerations for the DAO Governance smart contracts.

## Contracts

- `VotingFactory.sol`
- `Voting.sol`

## Overview

The system uses a factory pattern where each election is deployed as an isolated `Voting` contract.

This design improves separation between elections and reduces interference between governance instances.

---

## Security Properties

### 1. One Election Per Contract

Each election is deployed as its own contract instance through `VotingFactory`.

This isolates storage and lifecycle logic between elections.

### 2. Owner-Based Administration

Each election has a fixed owner set at deployment.

Only the owner can:

- add proposals
- manage voter allowlist
- open the election
- close the election

This is enforced through access control checks.

### 3. Voter Allowlist

Voting is restricted to explicitly approved addresses.

Unauthorized wallets cannot vote.

### 4. One Vote Per Wallet

The contract prevents double voting using:

- `hasVoted`
- `votedFor`

Each wallet can only cast one vote.

### 5. Time Window Enforcement

Voting is only allowed between:

- `startTime`
- `endTime`

Votes before the start or after the end revert.

### 6. Immutable Election Ownership

The owner is set in the constructor and cannot be changed.

This reduces administrative ambiguity after deployment.

### 7. Proposal Integrity

Proposals are configured before the election opens.

Once opened, governance setup becomes fixed and cannot be changed arbitrarily.

### 8. Isolated Factory Tracking

The factory tracks:

- total election count
- election by id
- elections created by owner

This improves discoverability without merging election state into one contract.

---

## Risks / Limitations

### 1. No Formal Audit

These contracts have **not** been formally audited.

They should be treated as experimental unless independently reviewed.

### 2. No Quorum Yet

The current voting model determines a winner based on highest vote count.

It does not yet enforce a minimum turnout threshold.

### 3. No Delegation

Voting rights are direct only.

No delegated voting is implemented.

### 4. No Upgradeability

Contracts are deployed as standard immutable contracts.

This keeps behavior predictable but means fixes require redeployment.

---

## Recommended Future Improvements

- quorum enforcement
- turnout tracking
- delegated voting
- role-based election creation
- multi-admin support
- formal security review