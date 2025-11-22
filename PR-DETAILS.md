## Overview
This PR introduces an on-chain options solution focused on security, composability, and transparent accounting for derivatives trading on the Stacks blockchain.

## Changes Made

### options-verifier Contract
A comprehensive verification contract with 376 lines of Clarity code implementing:

**Option Creation**
- Support for call and put option types
- Strike price configuration
- Premium pricing (minimum 0.1 STX)
- Collateral locking mechanism
- Expiry duration settings
- Position tracking for writers

**Option Trading**
- Purchase mechanism with premium payment
- Platform fee collection (1%)
- Writer payment distribution
- Holder position tracking
- Active position management
- Volume tracking

**Exercise System**
- Signature-based exercise verification
- Holder-only exercise rights
- Expiry validation
- Double-exercise prevention
- Exercise history recording
- Timestamp tracking

**Settlement Process**
- Automated collateral distribution
- Strike price settlement
- Remaining collateral return to writer
- Position updates after settlement
- Settlement amount tracking
- Status management

**Collateral Management**
- Secure escrow during option lifecycle
- Writer collateral locking
- Expiry-based reclaim for unexercised options
- Writer-only reclaim rights
- Proper authorization checks

**Claim Verification**
- Signature hash verification
- Claim validation
- Verifier tracking
- Timestamp recording
- On-chain proof storage

## Key Features
- **Call & Put Options**: Full support for both option types
- **Signature Verification**: Cryptographic validation of exercises
- **Automated Settlement**: Contract-based settlement execution
- **Collateral Security**: Funds locked in escrow until resolution
- **Position Tracking**: Complete tracking for writers and holders
- **Premium Collection**: Immediate premium payment to writers
- **Expiry Protection**: Time-based option expiration

## Technical Details
- No cross-contract calls or traits used
- 11 error constants for comprehensive error handling
- Uses `stacks-block-height` for time-based logic
- Proper escrow with `as-contract` for STX transfers
- Nested let bindings for complex settlement logic
- Platform fee system (1% default)
- Separate tracking for writer and holder positions
- Optional holder field until purchase

## Position Management
Writers and holders have separate position tracking including:
- Total options written/purchased
- Active position count
- Total premiums earned/paid
- Automatic updates on state changes

## Testing
Contract passes `clarinet check` with only informational warnings about unchecked data (expected for user inputs like expiry duration and signature hashes).

## Impact
Enables trustless options trading on Stacks with cryptographic verification, opening up derivatives markets for hedging, speculation, and risk management strategies.
