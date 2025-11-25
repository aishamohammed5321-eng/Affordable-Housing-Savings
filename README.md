# Affordable Housing Savings

A blockchain-based matched savings program that helps renters accumulate funds toward home down payments with donor matching, built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Affordable Housing Savings system enables low-to-moderate income renters to participate in a structured savings program where their deposits are matched by donors when they reach specific milestones. The platform uses smart contracts to ensure transparency, security, and automated execution of matching funds distribution.

## Problem Statement

Many renters struggle to save for home down payments due to:
- Limited disposable income
- Lack of structured savings incentives
- No access to matching programs
- Difficulty verifying financial readiness for homeownership

## Solution

This system provides:
- **Transparent Savings Tracking**: All deposits and matches recorded on-chain
- **Automated Matching**: Smart contract automatically releases matching funds at milestones
- **Financial Validation**: Verification of income levels and consistent savings behavior
- **Educational Requirements**: Integration with homebuyer education course completion
- **Donor Confidence**: Funds locked in contract until qualification criteria are met

## Smart Contracts

### 1. Savings Matcher Contract
Manages participant savings accounts and donor matching fund pools.

**Key Features:**
- Participant deposit tracking
- Milestone-based matching (e.g., 25%, 50%, 75%, 100% of goal)
- Donor fund pool management
- Automated match distribution
- Withdrawal controls

**Core Functions:**
- Initialize participant account with savings goal
- Accept participant deposits
- Record donor contributions to matching pool
- Calculate and distribute matching funds at milestones
- Handle withdrawals for qualified home purchases

### 2. Financial Validator Contract
Verifies participant eligibility and qualification criteria.

**Key Features:**
- Income level verification
- Deposit consistency tracking
- Education course completion status
- Qualification scoring
- Time-based requirements

**Core Functions:**
- Register participant financial profile
- Update income verification status
- Track deposit frequency and amounts
- Record education course completion
- Calculate eligibility score
- Approve/deny qualification for matching funds

## System Architecture

```
Participant → Deposits → Savings Matcher Contract
                              ↓
                         Milestone Check
                              ↓
                    Financial Validator ← Verifies Eligibility
                              ↓
                      Match Distribution
                              ↓
                    Funds Available for Withdrawal
```

## Key Concepts

**Participants**: Renters saving toward homeownership
**Donors**: Organizations or individuals funding the matching pool
**Milestones**: Percentage-based savings goals (e.g., save 25% → receive 25% match)
**Qualification Criteria**: Income limits, consistent deposits, education completion
**Matching Ratio**: Typically 1:1 or 2:1 match up to a maximum amount

## Usage Flow

1. **Registration**: Participant registers with income and savings goal
2. **Verification**: Financial validator checks eligibility criteria
3. **Deposits**: Participant makes regular deposits to their account
4. **Milestone Achievement**: When 25%, 50%, 75%, or 100% goal reached
5. **Validation**: System confirms deposit consistency and requirements
6. **Matching**: Matching funds automatically distributed from donor pool
7. **Education**: Participant completes homebuyer education course
8. **Withdrawal**: Qualified participant withdraws total funds for home purchase

## Security Features

- Locked funds until qualification met
- Multi-step verification process
- Transparent on-chain record of all transactions
- Time-locked withdrawals to prevent fraud
- Donor fund protection mechanisms

## Benefits

**For Participants:**
- Accelerated savings through matching
- Structured approach to homeownership
- Financial education integration
- Transparent progress tracking

**For Donors:**
- Verifiable impact
- Automated distribution
- Reduced administrative overhead
- Fraud prevention built-in

**For Communities:**
- Increased homeownership rates
- Economic mobility
- Reduced administrative costs
- Scalable program management

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Affordable-Housing-Savings

# Install dependencies
npm install

# Run tests
clarinet test

# Check contracts
clarinet check
```

### Testing

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Interactive console
clarinet console
```

## Development

The project uses Clarinet for Clarity smart contract development and testing.

**Project Structure:**
```
├── contracts/
│   ├── savings-matcher.clar
│   └── financial-validator.clar
├── tests/
│   ├── savings-matcher.test.ts
│   └── financial-validator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
└── Clarinet.toml
```

## Roadmap

- [ ] Core contract development
- [ ] Comprehensive testing suite
- [ ] Integration with financial APIs
- [ ] Web interface for participants
- [ ] Mobile application
- [ ] Multi-donor pool management
- [ ] Advanced reporting and analytics

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and clarinet check
5. Submit a pull request

## License

MIT License - See LICENSE file for details

## Contact

For questions or support, please open an issue in the repository.

## Acknowledgments

This project aims to increase access to homeownership for low-to-moderate income families through innovative use of blockchain technology and traditional matched savings program principles.
