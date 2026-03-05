# Security

## Threat Model
This contract is designed for educational use and simple voting. It assumes:
- owner/admin is trusted to create proposals and manage election timing
- voters are normal EOAs (externally owned accounts)
- no token transfers are involved in v1

---

## Security Goals
- prevent double voting
- prevent invalid proposal votes
- prevent unauthorized admin actions
- prevent voting outside election period
- avoid unbounded loops and gas DoS
- ensure results can be read reliably

---

## Key Risks and Mitigations

### 1) Double Voting
**Risk:** A voter votes more than once.
**Mitigation:** `hasVoted[msg.sender]` mapping checked before recording vote.

Tests:
- voting twice should revert

---

### 2) Voting When Election Is Closed or Not Started
**Risk:** Votes cast outside allowed period.
**Mitigation:** enforce `status == Open` using modifier `whenOpen`.

Tests:
- vote in Draft should revert
- vote after Closed should revert

---

### 3) Invalid Proposal ID
**Risk:** voting for an out-of-range proposal index.
**Mitigation:** `proposalId < proposals.length` check.

Tests:
- invalid proposal should revert

---

### 4) Proposal Tampering After Voting Begins
**Risk:** owner adds/removes proposals after voting starts.
**Mitigation:** only allow `addProposal` in Draft state.

Tests:
- addProposal after Open should revert

---

### 5) Gas Denial of Service (DoS)
**Risk:** results become impossible to compute due to huge arrays.
**Mitigation:**
- do not store arrays of voters
- avoid loops over voters
- only loop over proposals (bounded by admin policy)

Note:
- winner() loops over proposals. If owner adds 50k proposals, that’s on the owner.
- keep proposal count reasonable.

---

### 6) Reentrancy
**Risk:** reentrant calls manipulate state.
**Mitigation:** v1 has no external calls in `vote()`, so reentrancy is not applicable.

If future versions introduce token transfers or external calls:
- use Checks-Effects-Interactions
- consider ReentrancyGuard

---

### 7) Sybil Attacks
**Risk:** one person uses multiple wallets to vote many times.
**Status:** not solved in v1 (this is a core limitation of permissionless voting).
**Future mitigations:**
- allowlist (admin-managed voters)
- token-weighted voting
- proof-of-personhood systems
- NFT membership

---

## Recommended Testing Checklist
- onlyOwner restrictions
- state transitions (Draft -> Open -> Closed)
- vote reverts when not Open
- vote reverts if already voted
- vote reverts if invalid proposal
- winner returns correct proposalId
- events emitted correctly

---

## Audit Notes / Questions to Ask
- Who is allowed to vote (anyone vs allowlist)?
- How many proposals are expected (bounded)?
- Is admin trusted (can admin manipulate start/end)?
- Should voting be time-based to reduce admin control?