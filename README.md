A decentralized autonomous organization built on Stacks blockchain that enables scientists to pitch research proposals and receive community-backed funding. This system democratizes scientific research funding by allowing token holders to review, vote on, and fund promising research initiatives.

## Overview

The Science Funding DAO provides a transparent, community-driven platform where researchers can submit detailed proposals for their projects. Community members holding governance tokens can vote on these proposals, and approved projects receive funding directly from the DAO treasury. The system tracks proposal lifecycle, voting periods, funding disbursement, and milestone completion.

## Key Features

- **Proposal Submission**: Scientists can submit research proposals with detailed descriptions, funding requirements, and timelines
- **Democratic Voting**: Token-weighted voting system where community members decide which projects receive funding
- **Treasury Management**: Secure fund management with automated disbursement to approved proposals
- **Milestone Tracking**: Projects can define and complete milestones to receive staged funding
- **Governance Token System**: Token holders have voting power proportional to their stake
- **Proposal Lifecycle Management**: Complete tracking from submission through voting, approval, funding, and completion
- **Emergency Controls**: Contract owner can pause operations and manage critical functions
- **Transparency**: All votes, funding decisions, and milestone completions are recorded on-chain

## Smart Contract Features

### Proposal Management
- Create research proposals with funding goals, descriptions, and milestone plans
- Set voting periods and quorum requirements
- Track proposal status through various states (pending, active, approved, rejected, funded, completed)

### Voting System
- Token-weighted voting mechanism
- Configurable voting periods and quorum thresholds
- One vote per proposal per member
- Real-time vote tallying and proposal state updates

### Treasury Operations
- Fund the DAO treasury with STX tokens
- Automatic disbursement to approved proposals
- Milestone-based funding releases
- Track total funds raised and distributed

### Governance
- Token distribution for governance participation
- Minimum token requirements for proposal submission
- Configurable voting parameters
- Owner controls for emergency situations

## Technical Details

### Data Structures

**Proposals**: Store complete proposal information including researcher, title, description, funding amount, vote counts, status, and milestones

**Votes**: Record individual voting decisions and token weights

**Member Balances**: Track governance token holdings

**Treasury**: Manage available funds and disbursement tracking

### Access Control

- **Public Functions**: Proposal submission, voting, treasury funding, milestone completion
- **Owner Functions**: Token distribution, parameter configuration, contract pausing
- **Read-Only Functions**: Comprehensive getters for all contract state

## Usage

### For Researchers

1. Acquire minimum governance tokens
2. Submit a detailed proposal with funding requirements
3. Engage with community during voting period
4. Complete milestones and claim funding upon approval

### For Community Members

1. Acquire governance tokens to participate
2. Review submitted research proposals
3. Cast votes based on proposal merit
4. Track funded project progress

### For Administrators

1. Configure voting parameters and requirements
2. Distribute governance tokens to participants
3. Monitor treasury health
4. Manage emergency situations if needed

## Contract Configuration

- **Minimum Tokens for Proposal**: 100 tokens required to submit
- **Voting Period**: 1440 blocks (~10 days)
- **Quorum Requirement**: 1000 tokens minimum for proposal approval
- **Contract Owner**: Deployer address with administrative privileges

## Security Features

- Input validation on all public functions
- State machine enforcement for proposal lifecycle
- Reentrancy protection through proper state management
- Emergency pause functionality
- Owner-only administrative functions

## Project Structure

```
science-funding-dao/
├── contracts/
│   └── science-funding-dao.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Development

This project uses Clarinet for development and testing.

### Commands

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## License

MIT License
