# Voting Smart Contract

## Overview

This project implements a simple but scalable on-chain voting system using Solidity. The goal is to explore core smart contract concepts such as state management, access control, event logging, and secure voting logic.

The contract will allow an administrator to create proposals and open a voting period during which participants can vote for their preferred proposal. Each address can vote only once.

The design prioritizes simplicity, security, and scalability so that the system can later be extended with additional features such as token-based voting, multiple elections, or governance mechanisms.

---

## Objectives

1. Understand how voting logic works on-chain.
2. Implement secure one-address-one-vote mechanics.
3. Learn how to structure smart contracts for scalability.
4. Practice writing tests and verifying contract behavior.
5. Study potential attack surfaces in voting systems.

---

## Core Features

### Proposal Creation

The contract owner can create proposals before the voting period begins.

Each proposal contains:

* a proposal ID
* a proposal name
* a vote count

---

### Voting Mechanism

Participants can vote for one proposal during the election period.

Rules:

* each address can vote only once
* voting is only allowed while the election is open
* votes cannot be changed after submission

---

### Election Control

The contract owner manages the election lifecycle.

States of the election:

1. **Draft** – proposals are added
2. **Open** – voting is active
3. **Closed** – voting has ended and results are final

---

### Result Calculation

The contract tracks votes per proposal and can determine the winning proposal based on the highest vote count.

---

## Security Considerations

The system should include protections against:

* double voting
* invalid proposal selection
* unauthorized proposal creation
* voting outside the allowed election period

Gas efficiency and avoidance of unbounded loops are also considered to ensure scalability.

---

## Future Improvements

This basic voting system can later evolve into a more advanced governance system with features such as:

* token-weighted voting
* delegated voting
* multiple elections
* off-chain vote indexing
* snapshot voting

---

## Development Stack

* Solidity
* Foundry
* Ethereum Virtual Machine (EVM)

---

## Learning Goals

This project is primarily educational and is intended to deepen understanding of:

* smart contract architecture
* voting protocol design
* security patterns in Solidity
* testing and verification of contracts
