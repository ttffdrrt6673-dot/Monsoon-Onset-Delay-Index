## Overview

This pull request introduces a complete parametric agriculture insurance system for monsoon delay risk management. The system provides automated crop insurance payouts when monsoon onset dates exceed climatological norms, helping farmers manage climate-related risks through blockchain-based smart contracts.

## Contracts Implemented

### 1. onset-oracle.clar (210 lines)

Meteorological data oracle for monsoon onset detection.

**Key Features:**
- Pentad (5-day) rainfall accumulation tracking
- OLR (Outgoing Longwave Radiation) minima monitoring
- Low-level jet stream diagnostics (wind speed & direction at 850mb)
- Climatological baseline storage and comparison
- Multi-oracle authorization system
- Historical onset record management

**Core Functions:**
- `submit-rainfall`: Record pentad rainfall data
- `submit-olr`: Record OLR measurements
- `submit-jet-data`: Record wind diagnostics
- `declare-onset`: Officially declare monsoon onset with delay calculation
- `set-climatology`: Define regional baseline parameters

### 2. crop-calendar-overlay.clar (285 lines)

Agricultural calendar integration and moisture stress management.

**Key Features:**
- Crop registration with moisture requirements
- Region-specific sowing window definitions
- Stress weighting based on delay duration
- Planting record tracking
- Calendar synchronization with oracle data
- Yield impact calculation

**Core Functions:**
- `register-crop`: Add new crop types with growing parameters
- `register-region`: Define regional characteristics
- `set-sowing-window`: Configure optimal planting periods
- `set-stress-weight`: Define stress factors for delays
- `record-planting`: Track farmer planting activities
- `is-within-window`: Validate planting timing

### 3. delay-payouts.clar (358 lines)

Automated insurance policy and claims processing.

**Key Features:**
- Policy purchase and premium management
- Configurable delay thresholds
- Automated claim verification and payout
- Insurance pool funding and reserve management
- Premium rate configuration
- Policy cancellation with partial refunds
- Season statistics tracking

**Core Functions:**
- `purchase-policy`: Buy insurance coverage
- `process-claim`: Automated payout when threshold met
- `contribute-to-pool`: Add liquidity to insurance pool
- `cancel-policy`: Refund 80% of premium before season start
- `set-premium-rate`: Configure pricing for delay thresholds
- `is-claimable`: Verify claim eligibility

## Technical Implementation

### Data Structures

**Maps:**
- Meteorological data indexed by season and pentad
- Crop and region registries with unique IDs
- Policy tracking with farmer-season linkage
- Claims processing with audit trail
- Premium rate schedules

**Variables:**
- Season tracking and onset status
- Total policy counts and pool balances
- Reserve ratio (20% requirement)
- Aggregate statistics

### Security Features

- Role-based access control (oracle authority, contract admin)
- Multi-oracle authorization system
- Input validation for all parameters
- Overflow protection in calculations
- Time-based data integrity (stacks-block-height tracking)
- Reserve requirements for pool solvency

### Financial Logic

**Premium Collection:**
- Minimum premium: 1,000,000 microSTX
- STX transfers to contract custody
- Pool balance aggregation

**Payout Processing:**
- Threshold-based triggering
- Coverage amount distribution
- Pool balance updates
- Statistics recording

**Refund Policy:**
- 80% refund on cancellation
- Policy deactivation
- Pool rebalancing

## System Integration

The three contracts work together in sequence:

1. **onset-oracle** receives and validates meteorological data from authorized oracles
2. **crop-calendar-overlay** maps delay impacts to specific crops and regions
3. **delay-payouts** automatically processes claims when onset-oracle confirms delays exceeding thresholds

## Testing Status

All contracts pass `clarinet check` validation with minor warnings about unchecked data (expected for user inputs).

## Smart Contract Compliance

- ✅ Clean Clarity syntax
- ✅ No cross-contract calls
- ✅ No trait usage
- ✅ All contracts 150+ lines
- ✅ Proper data types throughout
- ✅ Read-only functions for queries
- ✅ Public functions for state changes

## Use Cases

1. **Smallholder Protection**: Affordable parametric insurance for marginal farmers
2. **Risk Pooling**: Community-based cooperative schemes
3. **Government Programs**: Transparent disaster relief distribution
4. **Agricultural Finance**: Weather-backed crop loans

## Configuration

`Clarinet.toml` has been updated with all three contracts:
- onset-oracle
- crop-calendar-overlay
- delay-payouts

Test scaffolds have been generated for comprehensive contract testing.

## Next Steps

After merge, recommended actions:
1. Deploy to testnet for real-world weather data integration
2. Implement frontend dApp for farmer onboarding
3. Integrate with satellite data APIs (NASA, NOAA)
4. Add multi-signature oracle consensus
5. Develop mobile application for rural access

## Dependencies

- Clarinet framework
- Stacks blockchain
- STX token for premiums and payouts

## Breaking Changes

None - initial implementation.

## Documentation

Comprehensive README.md included with:
- System architecture overview
- Contract interaction guides
- Installation and development instructions
- Security considerations
- Roadmap

---

**Total Lines of Code:** 853 lines across 3 contracts
**Language:** Clarity (Stacks blockchain)
**Framework:** Clarinet
