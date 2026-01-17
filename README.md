# OrgDAO

Institutional governance protocol for organizational policy adoption and strategic planning decisions via stakeholder voting and execution timelocks.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

OrgDAO is a decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain using Clarity. It enables institutional stakeholders to participate in organizational governance through a stake-weighted voting system with built-in security mechanisms including quorum requirements, approval thresholds, and execution timelocks.

The protocol supports various proposal types including policy changes, strategic decisions, parameter modifications, and membership management, making it suitable for organizations requiring transparent and auditable decision-making processes.

## Features

### Stakeholder Management
- **Stake-based participation**: Users join as stakeholders by staking STX tokens
- **Flexible staking**: Add to existing stake or withdraw funds at any time
- **Minimum stake requirement**: 1 STX (1,000,000 microSTX) ensures committed participation
- **Active/inactive status tracking**: Automatic status management based on stake amount

### Proposal System
- **Multiple proposal types**:
  - Policy proposals (TYPE-POLICY)
  - Strategic planning proposals (TYPE-STRATEGIC)
  - Parameter change proposals (TYPE-PARAMETER)
  - Membership management proposals (TYPE-MEMBERSHIP)
- **Configurable voting periods**: Default ~1 day (144 blocks)
- **Comprehensive proposal tracking**: Title, description, vote counts, and status

### Voting Mechanism
- **Stake-weighted voting**: Voting power proportional to staked amount
- **One vote per proposal**: Prevents double voting
- **Vote delegation**: Stakeholders can delegate their voting power
- **Real-time vote tracking**: For and against votes recorded separately

### Security Features
- **Quorum requirements**: Default 20% of total staked tokens must participate
- **Approval threshold**: Default 51% approval required for passage
- **Execution timelock**: ~12 hour delay (72 blocks) between passage and execution
- **Admin controls**: Configurable parameters with authorization checks

### Proposal Lifecycle
1. **Active**: Proposal created and accepting votes
2. **Passed**: Voting ended with quorum met and approval threshold reached
3. **Rejected**: Voting ended without meeting requirements
4. **Executed**: Passed proposal executed after timelock
5. **Expired**: Proposal no longer valid

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Bitcoin Layer 2 |
| Language | Clarity | Smart contract language |
| Version | 1.0.0 | Contract version |
| Minimum Stake | 1,000,000 microSTX | 1 STX minimum to participate |
| Default Voting Period | 144 blocks | Approximately 1 day |
| Default Timelock | 72 blocks | Approximately 12 hours |
| Default Quorum | 20% | Of total staked amount |
| Default Approval Threshold | 51% | Of votes cast |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal is not in active status |
| u104 | ERR-ALREADY-VOTED | Caller has already voted on this proposal |
| u105 | ERR-INSUFFICIENT-STAKE | Stake amount below minimum requirement |
| u106 | ERR-TIMELOCK-NOT-ELAPSED | Execution timelock period not complete |
| u107 | ERR-PROPOSAL-NOT-PASSED | Proposal did not pass voting |
| u108 | ERR-ALREADY-EXECUTED | Proposal has already been executed |
| u109 | ERR-INVALID-PARAMETER | Invalid parameter value provided |
| u110 | ERR-QUORUM-NOT-REACHED | Quorum threshold not met |
| u111 | ERR-NOT-STAKEHOLDER | Caller is not a registered stakeholder |
| u112 | ERR-PROPOSAL-STILL-ACTIVE | Voting period has not ended |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v16 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/OrgDAO.git
cd OrgDAO
```

2. Install dependencies:
```bash
cd OrgDAO_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

### Running Tests

Execute the test suite using Vitest:
```bash
npm test
```

Or run tests with Clarinet:
```bash
clarinet test
```

## Usage

### Becoming a Stakeholder

To participate in governance, first join as a stakeholder by staking STX:

```clarity
;; Stake 10 STX to become a stakeholder
(contract-call? .OrgDAO join-as-stakeholder u10000000)
```

### Creating a Proposal

Stakeholders can create proposals for organizational decisions:

```clarity
;; Create a policy proposal
(contract-call? .OrgDAO create-proposal
    "Update Membership Requirements"
    "Proposal to increase minimum stake from 1 STX to 5 STX for new members"
    u1) ;; TYPE-POLICY
```

Proposal types:
- `u1` - Policy
- `u2` - Strategic
- `u3` - Parameter
- `u4` - Membership

### Voting on Proposals

Cast your vote on active proposals:

```clarity
;; Vote in favor of proposal #1
(contract-call? .OrgDAO vote u1 true)

;; Vote against proposal #1
(contract-call? .OrgDAO vote u1 false)
```

### Finalizing and Executing Proposals

After the voting period ends:

```clarity
;; Finalize voting and determine outcome
(contract-call? .OrgDAO finalize-proposal u1)

;; Execute a passed proposal after timelock
(contract-call? .OrgDAO execute-proposal u1)
```

### Delegating Votes

Delegate your voting power to another stakeholder:

```clarity
;; Delegate to another stakeholder
(contract-call? .OrgDAO delegate-vote 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Remove delegation
(contract-call? .OrgDAO remove-delegation)
```

### Withdrawing Stake

Withdraw your staked tokens:

```clarity
;; Withdraw 5 STX from stake
(contract-call? .OrgDAO withdraw-stake u5000000)
```

## Contract Functions

### Public Functions

#### Stakeholder Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `join-as-stakeholder` | `amount: uint` | Stake STX to become a stakeholder |
| `withdraw-stake` | `amount: uint` | Withdraw staked STX |
| `delegate-vote` | `delegate-to: principal` | Delegate voting power |
| `remove-delegation` | - | Remove vote delegation |

#### Proposal Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii 100`, `description: string-ascii 500`, `proposal-type: uint` | Create a new proposal |
| `vote` | `proposal-id: uint`, `vote-for: bool` | Vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize voting after period ends |
| `execute-proposal` | `proposal-id: uint` | Execute a passed proposal |

#### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `set-voting-period` | `new-period: uint` | Update voting period length |
| `set-timelock-period` | `new-period: uint` | Update timelock duration |
| `set-quorum-percentage` | `new-quorum: uint` | Update quorum requirement |
| `set-approval-threshold` | `new-threshold: uint` | Update approval threshold |
| `transfer-admin` | `new-admin: principal` | Transfer admin rights |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `proposal-id: uint` | Proposal details or none |
| `get-stakeholder` | `account: principal` | Stakeholder info or none |
| `get-vote` | `proposal-id: uint`, `voter: principal` | Vote details or none |
| `get-proposal-count` | - | Total number of proposals |
| `get-total-staked` | - | Total STX staked in contract |
| `get-governance-params` | - | Current governance parameters |
| `get-admin` | - | Current admin principal |
| `check-is-stakeholder` | `account: principal` | Boolean stakeholder status |
| `get-delegation` | `account: principal` | Delegatee principal or none |
| `would-proposal-pass` | `proposal-id: uint` | Boolean pass prediction |

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
cd OrgDAO_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or create a testnet configuration.

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet before mainnet deployment.

2. Configure mainnet settings:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully, then apply:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Configuration

After deployment, the deploying wallet becomes the contract admin. Consider:

1. Setting appropriate governance parameters for your organization
2. Documenting the contract address for stakeholders
3. Optionally transferring admin rights to a multisig or the DAO itself

## Security Notes

### Timelock Protection

All passed proposals must wait through a timelock period before execution. This provides:
- Time for stakeholders to review passed proposals
- Opportunity to identify and respond to malicious proposals
- Protection against flash loan attacks on governance

### Quorum Requirements

The quorum mechanism ensures that proposals cannot pass without sufficient participation, preventing low-turnout attacks where a small minority could make decisions for the organization.

### Stake Requirements

The minimum stake requirement ensures that only committed participants can:
- Create proposals
- Vote on proposals
- Delegate voting power

### Admin Considerations

The admin role has significant power including:
- Modifying governance parameters
- Transferring admin rights

For production deployments, consider:
- Transferring admin to a multisig wallet
- Implementing parameter changes through proposals only
- Eventually renouncing admin rights if appropriate

### Best Practices

1. **Audit**: Have the contract audited before mainnet deployment
2. **Gradual rollout**: Start with conservative parameters and adjust based on usage
3. **Documentation**: Ensure all stakeholders understand the governance process
4. **Monitoring**: Set up monitoring for proposal creation and execution events
5. **Emergency procedures**: Document procedures for handling security incidents

### Known Limitations

- Vote delegation does not currently aggregate delegated voting power
- Proposals execute a status change only; actual parameter changes require extending the contract
- No mechanism for proposal cancellation by the proposer

## Project Structure

```
OrgDAO/
├── README.md
├── .gitignore
└── OrgDAO_contract/
    ├── Clarinet.toml          # Clarinet configuration
    ├── package.json           # Node.js dependencies
    ├── tsconfig.json          # TypeScript configuration
    ├── vitest.config.js       # Test configuration
    ├── contracts/
    │   └── OrgDAO.clar        # Main smart contract
    ├── settings/              # Deployment configurations
    └── tests/                 # Test files
```

## License

This project is open source. Please refer to the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue on the project repository.
