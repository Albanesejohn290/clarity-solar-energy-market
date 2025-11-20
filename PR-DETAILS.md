# Solar Energy Credit Marketplace Smart Contracts

## Overview
This PR adds the core smart contracts for a peer-to-peer renewable energy marketplace that enables households to subscribe to micro-solar farms and earn energy credits.

## Contracts Implemented

### 1. Energy Credit Manager (`energy-credit-manager.clar`)
**Lines of Code:** 295+

Complete P2P renewable energy accounting system with the following features:

**Producer Management**
- Registration with deposit staking and configurable slash rates
- Pledge-based generation targets per billing cycle
- Real-time generation tracking with finalization
- Automated slashing for missed targets
- Deposit withdrawal for active producers

**Subscriber Management**
- Flexible tier-based subscriptions
- Dynamic pricing per subscriber
- Subscription upgrades/downgrades
- Credit allocation based on proportional tier ownership

**Billing Cycle System**
- Owner-controlled cycle advancement
- Power snapshot locking per cycle
- Aggregated generation totals
- On-demand credit claiming

**Views & Utilities**
- Producer/subscriber status queries
- Generation and pledge lookups
- Cycle totals and snapshots
- Credit quoting before claiming

### 2. Solar Farm Registry (`solar-farm-registry.clar`)
**Lines of Code:** 70+

Independent registry system for solar farm operators:

**Farm Management**
- Registration with metadata (name, location, capacity)
- Update farm details
- Activate/deactivate farms
- Farm summary views

**Features**
- Support for optional metadata hashes
- Operator-based access control
- Transferable contract ownership

## Technical Details

- **Language:** Clarity (Stacks blockchain)
- **Architecture:** Two independent contracts with no cross-contract calls
- **Safety:** Comprehensive error handling with 13+ error codes
- **Data Structures:** 6 maps in energy-credit-manager, 1 map in solar-farm-registry
- **Testing:** Unit test framework with vitest

## Implementation Highlights

1. **Slashing Mechanism**: Producers who miss generation targets are automatically penalized through deposit slashing
2. **Proportional Distribution**: Credits distributed based on subscriber tier percentage of total subscribed power
3. **Cycle Snapshotting**: Immutable power snapshots ensure fair credit distribution
4. **No External Dependencies**: Contracts are fully self-contained with no trait usage or cross-contract calls

## Security Considerations

- All mutations require proper authorization checks
- Deposits held in contract escrow via `as-contract`
- Finalized cycles cannot be modified
- Subscribers cannot claim credits twice for same cycle
- Producer deposits protected from excessive withdrawal

## Testing

- ✅ `clarinet check` passes with no errors
- ✅ Unit tests passing (4/4)
- ✅ Contracts compile successfully

## Sustainability Impact

This marketplace accelerates renewable energy adoption by:
- Removing barriers to solar energy access for households
- Creating economic incentives for micro-solar installations
- Providing transparent accountability for energy producers
- Enabling community-driven clean energy distribution networks

## Future Enhancements

Potential extensions (not in this PR):
- Token-based energy credits (SIP-010)
- Multi-farm producer support
- Automated payments via STX transfers
- Reputation scoring for producers
- Geographic proximity matching
