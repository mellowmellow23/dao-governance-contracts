# On-Chain Governance Election System

A modular smart contract system that enables organizations and DAOs
to conduct transparent and verifiable elections on Ethereum networks.

## Architecture

ElectionFactory → Deploys multiple Election contracts

Each Election contract manages:

• proposal creation  
• voter allowlisting  
• voting windows  
• vote counting  
• winner determination  

## Features

• factory pattern for scalable election deployment  
• time-restricted voting windows  
• allowlisted voters  
• double-vote protection  
• deterministic winner selection  
• extensive test coverage (29 tests)

## Testing

This project uses Foundry for smart contract testing.

Run tests with:

```bash
forge test

## Deployment

Sepolia Factory:
0xa490fC0485813Ed87d18d37cC280d5a49Be5D7Ae

Example Election:
0x2e4690f8748d9d1b01b6092e425ae9f2dfeb7e0b