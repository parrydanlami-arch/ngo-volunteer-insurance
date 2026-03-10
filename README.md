
## Overview

The NGO Volunteer Insurance smart contract manages the entire lifecycle of volunteer insurance policies on the Stacks blockchain. It provides a comprehensive solution for NGOs to protect their volunteers through decentralized policy management, premium collection, and claim processing.

## Core Features

### NGO Management
- Registration system for verified NGOs
- Unique NGO profiles with metadata storage
- Administrative controls for policy creation
- Status tracking (active/inactive)

### Policy Administration
- Flexible policy creation with customizable parameters
- Coverage amount configuration
- Premium rate settings
- Duration-based policies
- Maximum claim limits per policy
- Active/inactive policy status management

### Volunteer Enrollment
- Volunteer registration under specific policies
- Premium payment processing
- Enrollment period tracking
- Coverage activation and expiration management
- Multi-volunteer support per policy

### Claims Processing
- Claim submission by enrolled volunteers
- Status tracking (pending, approved, rejected)
- Automated eligibility verification
- Claim payout processing
- Historical claim records

### Treasury Management
- Centralized premium collection
- Reserve fund maintenance
- Claim payout distribution
- Balance tracking and reporting

## Technical Specifications

### Data Structures

**NGO Registry**
- NGO identifier (principal)
- Organization name
- Contact information
- Registration timestamp
- Active status

**Policy Records**
- Unique policy ID
- Associated NGO
- Coverage amount
- Premium rate
- Policy duration
- Maximum claims allowed
- Creation timestamp
- Active status

**Volunteer Enrollments**
- Volunteer identifier (principal)
- Policy ID
- Enrollment date
- Premium payment amount
- Coverage start date
- Coverage end date
- Active coverage status

**Claims**
- Unique claim ID
- Volunteer identifier
- Policy ID
- Claim amount
- Submission timestamp
- Processing status
- Approval/rejection timestamp

## Smart Contract Functions

### Administrative Functions
- `register-ngo`: Register a new NGO organization
- `create-policy`: Create new insurance policy (NGO only)
- `deactivate-policy`: Suspend an active policy
- `update-ngo-status`: Enable/disable NGO operations

### Volunteer Functions
- `enroll-volunteer`: Join a policy with premium payment
- `submit-claim`: File insurance claim for covered incident
- `renew-coverage`: Extend existing policy coverage

### Query Functions
- `get-ngo-details`: Retrieve NGO information
- `get-policy-info`: Fetch policy specifications
- `get-volunteer-enrollment`: Check enrollment status
- `get-claim-details`: View claim information
- `check-coverage-active`: Verify active coverage
- `get-treasury-balance`: View available funds

### Administrative Controls
- `process-claim`: Approve or reject submitted claims (contract owner)
- `withdraw-treasury`: Manage reserve funds (contract owner)

## Security Features

- Owner-only administrative functions
- NGO authorization checks
- Coverage period validation
- Premium payment verification
- Claim eligibility validation
- Double-claim prevention
- Treasury balance protection

## Usage Workflow

1. **NGO Registration**: Organizations register with their details
2. **Policy Creation**: NGOs define coverage terms, premiums, and limits
3. **Volunteer Enrollment**: Volunteers pay premiums and join policies
4. **Coverage Period**: Volunteers are covered for specified duration
5. **Claim Submission**: Volunteers file claims for covered incidents
6. **Claim Processing**: Contract owner reviews and processes claims
7. **Payout Distribution**: Approved claims receive automatic payouts

## Development

This project is built using Clarinet for Clarity smart contract development on the Stacks blockchain.

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Commands
```bash
# Check contract syntax
clarinet check

# Run tests
npm install
npm test

# Deploy to devnet
clarinet integrate
```

## Configuration Files

- `Clarinet.toml`: Project configuration and contract definitions
- `package.json`: Node.js dependencies and scripts
- `settings/`: Network-specific configurations (Devnet, Testnet, Mainnet)

## License

MIT License - Open source volunteer insurance infrastructure for NGOs worldwide.
