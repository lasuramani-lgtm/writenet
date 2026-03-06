
## Overview

WriteNet provides a trustless environment where multiple authors can co-create written works and automatically split royalties based on their contributions. The smart contract handles collaboration proposals, contribution tracking, work publication, and revenue distribution without intermediaries.

## Core Features

### Collaborative Work Management
- Create collaborative writing projects with multiple contributors
- Track individual author contributions and ownership percentages
- Manage work metadata including title, genre, and publication status
- Version control for collaborative edits and updates

### Royalty Distribution System
- Automatic revenue splitting based on contribution percentages
- Transparent payment tracking for all collaborators
- Claim-based withdrawal system for earned royalties
- Support for both STX and custom token payments

### Work Registration & Publishing
- Immutable registration of completed works on-chain
- Publication status management (draft, published, archived)
- Reader access control and payment gates
- Content verification through hash-based integrity checks

### Contributor Management
- Invite system for adding collaborators to projects
- Accept/reject invitation mechanisms
- Contribution percentage allocation
- Collaborator approval workflows for major decisions

## Technical Architecture

The WriteNet smart contract implements:
- Work creation and metadata storage using maps
- Multi-author collaboration structures with ownership tracking
- Royalty calculation and distribution logic
- Payment escrow and claim mechanisms
- Administrative controls for work lifecycle management

## Smart Contract Functions

### Public Functions
- `create-work`: Initialize a new collaborative writing project
- `add-contributor`: Invite writers to join a project
- `accept-collaboration`: Accept invitation to contribute
- `update-contribution`: Modify contributor ownership percentages
- `publish-work`: Mark work as published and available
- `purchase-access`: Buy access to published content
- `distribute-royalties`: Calculate and allocate earnings to contributors
- `claim-royalties`: Withdraw earned royalties
- `register-work-hash`: Store content verification hash
- `transfer-ownership`: Transfer work ownership rights

### Read-Only Functions
- `get-work-details`: Retrieve work information
- `get-contributor-share`: Check individual contribution percentage
- `get-pending-royalties`: View unclaimed earnings
- `get-total-revenue`: Check total earnings for a work
- `is-contributor`: Verify collaborator status
- `get-work-status`: Check publication status

## Use Cases

1. **Co-Authored Books**: Multiple authors collaborate on novels, splitting advances and royalties automatically
2. **Anthology Collections**: Compile short stories from various writers with transparent payment distribution
3. **Serialized Content**: Ongoing series with rotating or multiple contributors sharing earnings per episode
4. **Academic Papers**: Research collaboration with fair attribution and revenue sharing
5. **Scriptwriting Teams**: Television or film scripts with multiple writers tracking contribution levels

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js and npm

### Installation

```bash
cd writenet
npm install
```

### Run Syntax Check

```bash
clarinet check
```

### Run Tests

```bash
clarinet test
```

## Project Structure

```
writenet/
├── contracts/
│   └── writenet.clar          # Main smart contract
├── tests/
│   └── writenet_test.ts       # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-title.txt
│   ├── pr-description.md
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Configuration

The contract can be configured through the `Clarinet.toml` file for different networks (devnet, testnet, mainnet).

## Security Considerations

- All royalty distributions are atomic and verified on-chain
- Contribution percentages must total 100% before publication
- Only designated contributors can claim their allocated royalties
- Work ownership transfers require proper authorization
- Content hashes ensure work integrity and prevent tampering

## License

MIT License

## Support

For issues, questions, or contributions, please refer to the project repository.
