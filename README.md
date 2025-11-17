
A blockchain-based emergency aid distribution system that enables rapid cryptocurrency disbursement to verified beneficiaries during natural disasters and humanitarian crises.

## Overview

This smart contract platform streamlines disaster relief by removing bureaucratic delays and intermediaries. When catastrophe strikes, victims can register through their wallet addresses, undergo verification via authorized humanitarian organizations, and receive instant crypto assistance directly to their accounts.

## Core Capabilities

### Identity Verification System
- Beneficiaries register with hashed national ID credentials to prevent duplicate claims
- Authorized relief organizations verify identity documents off-chain
- Verification status stored permanently on-chain for transparency
- Privacy-preserving design using cryptographic hashing

### Disaster Event Management
- Relief administrators create disaster events with specific parameters
- Each event tracks location, fund allocation, and maximum disbursement per person
- Events can be activated or closed based on relief operation status
- Transparent tracking of total funds allocated and claimed

### Direct Fund Distribution
- Verified beneficiaries claim relief funds directly to their wallets
- One claim per person per disaster to prevent fraud
- Automatic validation of eligibility and available funds
- Transaction receipts generated using cryptographic hashing

### Community Funding
- Anyone can contribute cryptocurrency to specific disaster relief efforts
- All contributions tracked transparently by donor and disaster
- Unused funds recoverable by administrators after event closure
- Real-time balance monitoring for each disaster fund

## Technical Architecture

### Data Structures

**Disasters**: Stores event metadata including name, location, active status, timestamps, fund allocations, and beneficiary counts.

**Beneficiaries**: Records wallet addresses, hashed identity documents, full names, locations, verification status, and registration timestamps.

**Verifiers**: Maintains authorized organization credentials including names, organizations, verification counts, and active status.

**Claims**: Tracks disbursement records with amounts, timestamps, approval data, transaction hashes, and status.

**Fund Balances**: Monitors available funds per disaster and contribution amounts per donor.

### Key Functions

**Admin Operations**:
- `create-disaster`: Launch new relief campaigns with parameters
- `close-disaster`: Terminate active relief operations
- `add-verifier`: Authorize humanitarian organizations
- `remove-verifier`: Revoke verifier privileges
- `withdraw-unused-funds`: Recover remaining funds from closed disasters

**Beneficiary Operations**:
- `register-beneficiary`: Self-registration with identity credentials
- `claim-relief`: Submit claim for disaster assistance

**Verifier Operations**:
- `verify-beneficiary`: Confirm identity of registered beneficiaries

**Funding Operations**:
- `contribute-to-disaster`: Donate cryptocurrency to specific disasters

**Query Functions**:
- `get-disaster`: Retrieve disaster details
- `get-beneficiary`: Fetch beneficiary information
- `get-beneficiary-by-address`: Look up beneficiary by wallet
- `get-claim`: Check specific claim records
- `get-verifier`: View verifier details
- `get-disaster-balance`: Check available funds
- `has-claimed`: Verify if beneficiary already received aid
- `is-beneficiary-verified`: Check verification status
- `get-total-disbursed`: View cumulative aid distributed
- `get-total-beneficiaries-helped`: Count total recipients

## Security Features

- Owner-only administrative controls
- Duplicate registration prevention via address and ID hashing
- Single claim per disaster enforcement
- Verification requirement before fund disbursement
- Insufficient balance protection
- Active disaster validation
- Authorization checks for all sensitive operations

## Use Cases

### Natural Disasters
Earthquakes, floods, hurricanes, and other natural catastrophes requiring immediate financial assistance to affected populations.

### Humanitarian Crises
Conflict zones, refugee situations, and displacement scenarios where traditional banking infrastructure is unavailable.

### Public Health Emergencies
Pandemic response, medical emergency support, and health crisis aid distribution.

### Community Emergencies
Local disasters, infrastructure failures, and community-level crises requiring rapid resource mobilization.

## Deployment Requirements

- Clarity smart contract runtime environment
- STX tokens for gas fees and fund contributions
- Authorized verifier organizations with off-chain identity verification capability
- Administrator wallet for contract deployment and management

## Development Setup

```bash
# Install Clarinet
curl -L https://github.com/hirosystems/clarinet/releases/download/v2.0.0/clarinet-linux-x64.tar.gz | tar xz

# Clone and navigate
cd disaster-relief-wallet

# Check contract validity
clarinet check

# Run tests
npm install
npm test
```

## Integration Considerations

Organizations integrating this system should establish:
- Secure identity verification protocols
- Off-chain document validation procedures  
- Disaster event creation workflows
- Fund allocation strategies
- Beneficiary communication channels
- Post-distribution monitoring systems

## License

MIT License - Open source for humanitarian use
