# Onchain Options

An on-chain options solution focusing on security, composability, and transparent accounting on the Stacks blockchain.

## Overview

Onchain Options provides a trustless infrastructure for creating, trading, and settling options contracts directly on-chain. The options-verifier contract verifies claims and signatures related to options, ensuring secure and transparent derivatives trading.

## Features

- **Options Contract Creation**: Create call and put options with customizable parameters
- **Signature Verification**: Cryptographic verification of option claims and exercises
- **Automated Settlement**: On-chain settlement of exercised options
- **Collateral Management**: Secure collateral locking and release mechanisms
- **Exercise Tracking**: Complete history of option exercises and settlements
- **Premium Collection**: Automated premium payment handling
- **Expiry Management**: Time-based option expiration logic
- **Position Tracking**: Monitor all open positions and their status

## Smart Contracts

### options-verifier

The core verification contract that handles:
- Option contract creation and validation
- Signature verification for exercises
- Claim validation and processing
- Collateral management
- Settlement execution
- Premium distribution
- Exercise right verification
- Position accounting

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd onchain-options

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Architecture

The options system follows a structured lifecycle:

1. **Option Creation**: Writers create options with strike price, expiry, and collateral
2. **Premium Payment**: Buyers pay premium to purchase options
3. **Holding Period**: Options remain active until expiry or exercise
4. **Exercise**: Holders exercise options with verified signatures
5. **Settlement**: Contract validates and executes settlement
6. **Collateral Release**: Unused collateral returned to writers

## Option Types

### Call Options
- Right to buy underlying asset at strike price
- Writer must provide asset as collateral
- Buyer profits when market price > strike price

### Put Options
- Right to sell underlying asset at strike price
- Writer must provide cash as collateral
- Buyer profits when market price < strike price

## Use Cases

- Price hedging strategies
- Speculative trading positions
- Portfolio risk management
- Yield generation through premium collection
- Volatility trading
- Arbitrage opportunities
- Covered call strategies
- Protective puts

## Key Features

### For Option Writers
- Create custom options contracts
- Collect premiums upfront
- Collateral locked until expiry or exercise
- Multiple option types supported
- Transparent accounting

### For Option Buyers
- Purchase options with premium payment
- Cryptographic exercise rights
- Automated settlement
- Verifiable on-chain positions
- Expiry protection

### For the Platform
- Signature-based verification system
- Automated collateral management
- On-chain settlement execution
- Complete audit trail
- Platform fee collection

## Security Considerations

- All signatures cryptographically verified
- Collateral locked in contract escrow
- Exercise rights validated before settlement
- Time-based expiry prevents indefinite positions
- Double-exercise prevention
- Proper authorization checks for all actions

## Verification System

The contract uses signature verification to ensure:
- Only rightful holders can exercise options
- Claims are authentic and haven't been tampered with
- Exercise attempts are properly authorized
- Settlement amounts are correct

## Testing

The project includes comprehensive test coverage for all contract functions:

```bash
# Run all tests
npm test

# Run specific test file
npm test tests/options-verifier.test.ts
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see LICENSE file for details

## Contact

For questions and support, please open an issue in the repository.
