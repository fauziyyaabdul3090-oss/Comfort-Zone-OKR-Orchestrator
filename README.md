# Comfort Zone OKR Orchestrator

A blockchain-based OKR (Objectives and Key Results) management system that helps you set ambitious goals while maintaining realistic expectations through intelligent goal transformation and milestone tracking.

## Overview

The Comfort Zone OKR Orchestrator is a decentralized smart contract system built on the Stacks blockchain using Clarity. It provides a unique approach to goal management by allowing users to set stretch goals while automatically tracking progress and redefining key results based on actual performance.

## Core Concepts

### Stretch Goal Shrink Wrapper
This contract reframes ambitious "try new things" goals into more comfortable, achievable targets. It helps users set realistic objectives while maintaining the appearance of ambitious goal-setting. The system tracks goal definitions and allows for flexible interpretation of success criteria.

### Key Result Redefinition Engine
This contract intelligently converts missed targets into valuable "learning milestones." Instead of marking goals as failed, it reframes them as opportunities for growth and discovery. The system maintains a history of target adjustments and provides transparency in how goals evolve over time.

## Features

- **Decentralized Goal Management**: Store and manage OKRs on the blockchain for transparency and immutability
- **Flexible Goal Definitions**: Set stretch goals with customizable parameters
- **Automatic Target Reframing**: Convert missed targets into learning opportunities
- **Progress Tracking**: Monitor goal completion rates and milestone achievements
- **Historical Records**: Maintain complete audit trails of goal evolution
- **User Ownership**: Each user maintains full control over their objectives and key results

## Smart Contracts

### 1. stretch-goal-shrink-wrapper
Manages the creation, tracking, and reframing of stretch goals into more achievable targets.

**Key Functions:**
- Create and manage stretch goals
- Track goal status and progress
- Reframe goals for comfort zone alignment
- Query goal history and metrics

### 2. key-result-redefinition-engine
Handles the transformation of missed targets into positive learning milestones.

**Key Functions:**
- Define key results with measurable targets
- Record actual performance
- Automatically redefine missed targets
- Generate learning milestone reports

## Architecture

The system uses a modular architecture with two independent smart contracts that can function standalone or in combination:

```
Comfort Zone OKR Orchestrator
│
├── stretch-goal-shrink-wrapper.clar
│   └── Manages goal definitions and reframing
│
└── key-result-redefinition-engine.clar
    └── Handles target tracking and redefinition
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
```bash
git clone <repository-url>
cd Comfort-Zone-OKR-Orchestrator
```

2. Check contract syntax
```bash
clarinet check
```

3. Run tests
```bash
clarinet test
```

### Usage Examples

#### Creating a Stretch Goal
```clarity
(contract-call? .stretch-goal-shrink-wrapper create-stretch-goal
  "Learn a new programming language"
  u90
  "Master advanced concepts")
```

#### Reframing a Goal
```clarity
(contract-call? .stretch-goal-shrink-wrapper reframe-goal
  u1
  "Understand basic syntax")
```

#### Defining a Key Result
```clarity
(contract-call? .key-result-redefinition-engine define-key-result
  "Increase productivity"
  u100
  u80)
```

#### Recording Performance
```clarity
(contract-call? .key-result-redefinition-engine record-performance
  u1
  u65)
```

## Data Structures

### Stretch Goals
- Goal ID (unique identifier)
- Owner (principal)
- Original definition
- Current definition
- Target days
- Status (active/reframed/completed)
- Creation timestamp

### Key Results
- Result ID (unique identifier)
- Owner (principal)
- Description
- Original target
- Current target
- Actual performance
- Redefinition count
- Status

## Security Considerations

- Only goal/result owners can modify their entries
- All state changes are recorded on-chain
- Read-only functions provide transparency
- Input validation prevents invalid data entry

## Development

### Project Structure
```
Comfort-Zone-OKR-Orchestrator/
├── contracts/
│   ├── stretch-goal-shrink-wrapper.clar
│   └── key-result-redefinition-engine.clar
├── tests/
│   ├── stretch-goal-shrink-wrapper_test.ts
│   └── key-result-redefinition-engine_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

### Testing
Run the test suite to verify contract functionality:
```bash
clarinet test
```

### Deployment
Configure network settings in the appropriate `settings/*.toml` file before deployment.

## Contributing

Contributions are welcome! Please ensure all tests pass and code follows Clarity best practices.

## License

MIT License - feel free to use this project for learning and development.

## Contact

For questions or suggestions, please open an issue on the project repository.

---

*Built with Clarity on the Stacks blockchain*
