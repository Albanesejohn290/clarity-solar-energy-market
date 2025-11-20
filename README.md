# Clarity Solar Energy Market

## Overview

A peer-to-peer renewable energy marketplace built on the Stacks blockchain that enables households to subscribe to micro-solar farms. This decentralized platform creates a direct connection between solar energy producers and consumers, promoting sustainable energy adoption while ensuring transparent energy credit distribution.

**Award Recognition**: Sustainability Innovation Award Winner

## Project Description

The Clarity Solar Energy Market revolutionizes how households access renewable energy by:

- **Democratizing Solar Energy**: Households without rooftop space can subscribe to community micro-solar farms
- **Transparent Credit System**: Blockchain-based tracking ensures accurate energy credit distribution
- **Supply Guarantees**: Smart contract slashing mechanisms hold producers accountable for energy commitments
- **Automated Billing**: Trustless subscription management with automatic payment processing

## System Architecture

### Core Components

1. **Energy Credit Manager Contract**
   - Tracks energy generation from solar farms
   - Distributes energy credits to subscribers
   - Manages subscriber billing cycles
   - Enforces supply guarantees through slashing mechanisms
   - Handles producer deposits and penalties

## Smart Contract Features

### Energy Generation Tracking
- Real-time recording of solar farm energy output
- Immutable generation history on-chain
- Time-stamped energy production records

### Subscriber Management
- Flexible subscription tiers
- Automated credit allocation based on subscription level
- Transparent billing periods
- Easy subscription upgrades/downgrades

### Supply Guarantee System
- Producers stake deposits when onboarding
- Automated slashing for missed generation targets
- Penalty distribution to affected subscribers
- Reputation scoring for reliability

### Billing & Payments
- Smart contract-enforced payment schedules
- Automatic credit-to-subscription reconciliation
- Transparent pricing mechanisms

## Technical Stack

- **Blockchain**: Stacks (Bitcoin L2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet unit tests with TypeScript

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js (for testing)
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/Albanesejohn290/clarity-solar-energy-market.git

# Navigate to project directory
cd clarity-solar-energy-market

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

## Contract Deployment

```bash
# Check contracts
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Use Cases

### For Subscribers
- Subscribe to nearby micro-solar farms
- Receive energy credits automatically
- Track energy consumption and credits in real-time
- Support local renewable energy production

### For Solar Farm Operators
- Monetize excess solar capacity
- Build subscriber base through transparent platform
- Earn reputation through reliable supply
- Access automated billing and payments

## Security Considerations

- All critical operations are validated through smart contract logic
- Subscriber funds are protected through escrow mechanisms
- Producer deposits ensure accountability
- Slashing mechanisms prevent supply manipulation

## Sustainability Impact

This marketplace accelerates renewable energy adoption by:
- Removing barriers to solar energy access
- Creating economic incentives for micro-solar installations
- Providing transparent sustainability metrics
- Enabling community-driven clean energy networks

## License

MIT License

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting PRs.

## Contact

For questions and support, please open an issue on GitHub.

---

*Building a sustainable energy future, one block at a time.*
