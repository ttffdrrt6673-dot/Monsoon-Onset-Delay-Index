# Monsoon-Onset-Delay-Index

## Overview

Monsoon-Onset-Delay-Index is a parametric agriculture cover smart contract system for delayed monsoon onset using rainfall and Outgoing Longwave Radiation (OLR) data. This blockchain-based solution provides automated crop insurance payouts when monsoon onset dates exceed climatological norms, helping farmers manage climate-related risks.

## Description

Parametric agriculture cover for delayed monsoon onset using rainfall and OLR.

## System Architecture

The system consists of three core smart contracts:

### 1. onset-oracle
**Purpose**: Pentad rainfall, OLR minima, low-level jet diagnostics

Monitors and records meteorological data critical for monsoon onset detection:
- Pentad (5-day) rainfall accumulation measurements
- Outgoing Longwave Radiation (OLR) minima tracking
- Low-level jet stream diagnostics and wind pattern analysis
- Historical climatological baseline comparisons

### 2. crop-calendar-overlay
**Purpose**: Sowing windows and moisture stress weighting

Manages agricultural calendar integration:
- Region-specific sowing window definitions
- Crop-specific moisture requirement profiles
- Stress weighting algorithms for delayed onset impacts
- Calendar synchronization with oracle data

### 3. delay-payouts
**Purpose**: Payout when onset date exceeds climatology by N days

Handles insurance logic and payouts:
- Automated payout trigger conditions
- Configurable delay threshold (N days)
- Premium collection and pool management
- Claims processing and fund distribution

## Features

- **Decentralized Oracle System**: Real-time meteorological data integration
- **Parametric Insurance**: Automatic payouts based on objective weather criteria
- **Transparent Logic**: All payout conditions encoded in smart contracts
- **No Middlemen**: Direct farmer-to-contract interaction
- **Immutable Records**: Blockchain-based weather and payout history

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Framework**: Clarinet
- **Testing**: Vitest

## Project Structure

```
Monsoon-Onset-Delay-Index/
├── contracts/
│   ├── onset-oracle.clar
│   ├── crop-calendar-overlay.clar
│   └── delay-payouts.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/ttffdrrt6673-dot/Monsoon-Onset-Delay-Index.git

# Navigate to project directory
cd Monsoon-Onset-Delay-Index

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local Clarinet console
clarinet console
```

## Contract Interactions

### onset-oracle
- **Data Submission**: Authorized oracles submit pentad rainfall and OLR readings
- **Query Functions**: Retrieve historical onset dates and current season status
- **Threshold Detection**: Automated monsoon onset identification

### crop-calendar-overlay
- **Register Crop**: Define crop types with specific sowing windows
- **Weight Calculation**: Compute stress factors based on delay duration
- **Calendar Queries**: Access crop-specific planting schedules

### delay-payouts
- **Premium Payment**: Farmers register and pay premiums
- **Coverage Parameters**: Set coverage amounts and delay thresholds
- **Automatic Claims**: System triggers payouts when conditions are met
- **Fund Management**: Pool balancing and reserve tracking

## Use Cases

1. **Smallholder Farmer Protection**: Affordable parametric insurance for marginal farmers
2. **Cooperative Risk Pooling**: Community-based insurance schemes
3. **Government Subsidy Programs**: Transparent disaster relief distribution
4. **Agricultural Finance**: Collateral-free crop loans backed by weather insurance

## Security Considerations

- Oracle data validation and multi-source verification
- Time-locked payout functions to prevent premature claims
- Role-based access control for administrative functions
- Overflow protection in arithmetic operations

## Roadmap

- [ ] Multi-region support with customizable climatology
- [ ] Integration with satellite data APIs
- [ ] Mobile dApp for farmer onboarding
- [ ] Reinsurance pool integration
- [ ] Machine learning-based onset prediction

## Contributing

Contributions are welcome! Please submit pull requests with:
- Clear description of changes
- Updated tests
- Documentation updates

## License

MIT License

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contracts to bring transparent, accessible crop insurance to farming communities.
