# OrganizationVote

OrganizationVote is an institutional governance platform for internal policy adoption and strategic planning built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract enables organizations to implement decentralized governance through a structured voting system. Members can create proposals, vote on organizational decisions, and execute approved measures, providing transparency and democratic decision-making for institutional governance.

## Features

- **Member Management**: Contract owner can add and remove voting members
- **Proposal Creation**: Members can create proposals with titles, descriptions, and types
- **Secure Voting**: Members vote on proposals with anti-double-voting protection
- **Automated Execution**: Proposals can be executed after voting period ends
- **Quorum Requirements**: Minimum vote threshold ensures meaningful participation
- **Multiple Proposal Types**: Support for policy, strategic, and operational proposals
- **Voting Period Control**: Fixed voting duration with clear start and end blocks
- **Results Tracking**: Comprehensive proposal results and voting status queries

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Voting Duration**: 1,008 blocks (~1 week at 10 minutes per block)
- **Minimum Quorum**: 3 votes required for proposal execution
- **Proposal Types**: "policy", "strategic", "operational"

## Contract Architecture

### Data Structures

#### Maps
- `organization-members`: Tracks voting members (principal → bool)
- `proposals`: Stores proposal data with comprehensive metadata
- `votes`: Prevents double voting (proposal-id + voter → bool)

#### Variables
- `next-proposal-id`: Auto-incrementing proposal counter
- `organization-name`: Organization identifier

### Error Codes
- `ERR_UNAUTHORIZED (u100)`: Insufficient permissions
- `ERR_PROPOSAL_NOT_FOUND (u101)`: Invalid proposal ID
- `ERR_VOTING_CLOSED (u102)`: Voting period ended
- `ERR_ALREADY_VOTED (u103)`: Member already voted
- `ERR_INVALID_MEMBER (u104)`: Non-member attempting action
- `ERR_PROPOSAL_ACTIVE (u105)`: Proposal already executed
- `ERR_INSUFFICIENT_VOTES (u106)`: Below quorum threshold

## Installation

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet/installation) installed
- Node.js 16+ for testing
- Stacks wallet for deployment

### Setup
```bash
# Clone the repository
git clone <repository-url>
cd OrganizationVote

# Navigate to contract directory
cd OrganizationVote_contract

# Install dependencies
npm install

# Run tests
npm test

# Generate test coverage report
npm run test:report
```

## Usage Examples

### Initialize Organization
```clarity
;; Initialize the organization (contract owner only)
(contract-call? .OrganizationVote initialize-organization "Tech Company DAO")
```

### Member Management
```clarity
;; Add a new voting member
(contract-call? .OrganizationVote add-member 'SP1ABC123DEF456...)

;; Remove a voting member
(contract-call? .OrganizationVote remove-member 'SP1ABC123DEF456...)

;; Check membership status
(contract-call? .OrganizationVote is-member 'SP1ABC123DEF456...)
```

### Proposal Workflow
```clarity
;; Create a new proposal
(contract-call? .OrganizationVote create-proposal
  "Remote Work Policy Update"
  "Proposal to allow 100% remote work for all engineering positions"
  "policy"
)

;; Vote on proposal (true for yes, false for no)
(contract-call? .OrganizationVote vote u1 true)

;; Execute proposal after voting period
(contract-call? .OrganizationVote execute-proposal u1)
```

### Query Functions
```clarity
;; Get proposal details
(contract-call? .OrganizationVote get-proposal u1)

;; Check voting status
(contract-call? .OrganizationVote is-voting-active u1)

;; Get proposal results
(contract-call? .OrganizationVote get-proposal-results u1)

;; Check if member has voted
(contract-call? .OrganizationVote has-voted u1 'SP1ABC123DEF456...)
```

## Contract Functions Documentation

### Public Functions

#### `initialize-organization`
**Purpose**: Initialize the organization with a name (one-time setup)
**Parameters**: `name` (string-ascii 100)
**Access**: Contract owner only
**Returns**: `(ok true)` on success

#### `add-member`
**Purpose**: Add a new voting member to the organization
**Parameters**: `member` (principal)
**Access**: Contract owner only
**Returns**: `(ok true)` on success

#### `remove-member`
**Purpose**: Remove a voting member from the organization
**Parameters**: `member` (principal)
**Access**: Contract owner only
**Returns**: `(ok true)` on success

#### `create-proposal`
**Purpose**: Create a new proposal for voting
**Parameters**:
- `title` (string-ascii 100)
- `description` (string-ascii 500)
- `proposal-type` (string-ascii 50)
**Access**: Organization members only
**Returns**: `(ok proposal-id)` on success

#### `vote`
**Purpose**: Cast a vote on an active proposal
**Parameters**:
- `proposal-id` (uint)
- `vote-for` (bool) - true for yes, false for no
**Access**: Organization members only
**Returns**: `(ok true)` on success

#### `execute-proposal`
**Purpose**: Execute a proposal after voting period ends
**Parameters**: `proposal-id` (uint)
**Access**: Organization members only
**Returns**: `(ok execution-results)` with voting summary

### Read-Only Functions

#### `get-proposal`
**Purpose**: Retrieve complete proposal information
**Parameters**: `proposal-id` (uint)
**Returns**: Proposal data map or none

#### `is-member`
**Purpose**: Check if a principal is an organization member
**Parameters**: `user` (principal)
**Returns**: bool

#### `has-voted`
**Purpose**: Check if a member has voted on a proposal
**Parameters**: `proposal-id` (uint), `voter` (principal)
**Returns**: bool

#### `get-proposal-count`
**Purpose**: Get total number of proposals created
**Returns**: uint

#### `get-organization-name`
**Purpose**: Get the organization name
**Returns**: string-ascii 100

#### `is-voting-active`
**Purpose**: Check if voting is currently active for a proposal
**Parameters**: `proposal-id` (uint)
**Returns**: bool

#### `get-proposal-results`
**Purpose**: Get comprehensive voting results for a proposal
**Parameters**: `proposal-id` (uint)
**Returns**: Results map with vote counts and status

## Deployment Guide

### Testnet Deployment
```bash
# Deploy to testnet
clarinet deployments apply --network testnet

# Verify deployment
clarinet console --network testnet
```

### Mainnet Deployment
```bash
# Deploy to mainnet (ensure proper testing first)
clarinet deployments apply --network mainnet
```

### Post-Deployment Setup
1. Initialize the organization with `initialize-organization`
2. Add initial voting members with `add-member`
3. Create first proposal to test the system
4. Verify all functions work as expected

## Testing

The contract includes comprehensive test suites covering:
- Member management functionality
- Proposal creation and validation
- Voting mechanisms and restrictions
- Execution logic and quorum requirements
- Error handling and edge cases

Run tests with:
```bash
npm test
```

Generate coverage report:
```bash
npm run test:report
```

## Security Considerations

### Access Control
- Only contract owner can manage membership
- Only members can create proposals and vote
- Anti-double-voting protection implemented
- Proposal execution restricted to post-voting period

### Validation Checks
- Member validation on all member-restricted functions
- Proposal existence verification
- Voting period enforcement
- Quorum requirements for execution
- Prevention of re-execution of proposals

### Best Practices
- Use multi-signature wallets for contract owner operations
- Regularly audit member list for accuracy
- Monitor proposal execution for proper governance
- Implement additional access controls as needed for your organization

### Known Limitations
- Fixed voting duration (requires contract upgrade to change)
- Simple majority voting (no weighted votes)
- No proposal amendment mechanism
- Limited proposal metadata storage

## Configuration

### Network Settings
The contract supports deployment on:
- **Devnet**: Local development and testing
- **Testnet**: Public testing environment
- **Mainnet**: Production deployment

### Customizable Parameters
- `VOTING_DURATION`: Currently set to 1,008 blocks (~1 week)
- `MIN_VOTES_FOR_QUORUM`: Currently set to 3 votes minimum
- Organization name and member list are configurable

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

ISC License - see package.json for details

## Support

For technical support and questions:
- Review the contract documentation above
- Check the test files for usage examples
- Refer to Clarity language documentation
- Open issues for bugs or feature requests