# Green Oracle

A decentralized oracle smart contract for carbon credit price feeds and market data on the Stacks blockchain. Green Oracle provides reliable, timestamped pricing information for various carbon credit standards, enabling transparent and trustworthy carbon credit trading platforms.

## Overview

Green Oracle is designed to serve as a trusted source of price data for carbon credit trading platforms. It supports multiple carbon credit types (VCS, GS, CAR, ACR, etc.), maintains price history, and implements an oracle management system to ensure data integrity and reliability.

## Features

- **Multi-Standard Support**: Track prices for multiple carbon credit standards (VCS, GS, CAR, ACR, and more)
- **Oracle Management**: Robust system for authorizing, activating, and managing oracle providers
- **Price History**: Maintains the last 10 price updates for each carbon credit type
- **Freshness Validation**: Built-in price staleness checks (24-hour maximum age)
- **Volume Tracking**: Records 24-hour trading volume alongside price data
- **Emergency Controls**: Contract pause/resume functionality for security incidents
- **Oracle Statistics**: Tracks total updates and activity metrics for each oracle
- **Micro-USD Precision**: All prices stored in micro-USD (1 USD = 1,000,000 micro-USD) for high precision

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Price Precision**: Micro-USD (6 decimal places)
- **Price Staleness Threshold**: 144 blocks (approximately 24 hours)
- **Price History Depth**: Last 10 updates per carbon credit type
- **Carbon Type Identifier**: ASCII string (max 20 characters)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v16 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd green-oracle
```

2. Install dependencies:
```bash
cd green-oracle_contract
npm install
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Reading Price Data

#### Get Current Price

```clarity
;; Get the current price for VCS carbon credits
(contract-call? .green-oracle get-price "VCS")

;; Response format:
;; (ok (some {
;;   price: u15500000,           ;; $15.50 in micro-USD
;;   last-update: u12345,        ;; Block height
;;   oracle: ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM,
;;   volume-24h: u1000000000000  ;; 24h volume in micro-USD
;; }))
```

#### Get Fresh Price (with staleness check)

```clarity
;; Get price only if it's been updated within the last 24 hours
(contract-call? .green-oracle get-fresh-price "VCS")

;; Returns ERR_STALE_PRICE (u105) if price is too old
```

#### Query Price History

```clarity
;; Get a specific price history entry
(contract-call? .green-oracle get-price-history "VCS" u0)

;; Get current history index
(contract-call? .green-oracle get-history-index "VCS")

;; Get last 5 price entries for averaging
(contract-call? .green-oracle get-price-data-for-average "VCS" u5)
```

### Oracle Management (Owner Only)

#### Add an Oracle

```clarity
;; Add a new authorized oracle
(contract-call? .green-oracle add-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Update Oracle Status

```clarity
;; Deactivate an oracle
(contract-call? .green-oracle update-oracle-status 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM false)

;; Reactivate an oracle
(contract-call? .green-oracle update-oracle-status 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM true)
```

#### Remove an Oracle

```clarity
;; Remove an oracle from the authorized list
(contract-call? .green-oracle remove-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Updating Prices (Oracle Only)

```clarity
;; Update price for VCS carbon credits
;; Only authorized and active oracles can call this function
(contract-call? .green-oracle update-price
    "VCS"           ;; carbon-type
    u15500000       ;; price ($15.50 in micro-USD)
    u1000000000000  ;; 24h volume in micro-USD
)
```

### Emergency Controls (Owner Only)

```clarity
;; Pause the contract (prevents price updates)
(contract-call? .green-oracle pause-contract)

;; Resume the contract
(contract-call? .green-oracle resume-contract)

;; Check pause status
(contract-call? .green-oracle is-paused)
```

### Utility Functions

```clarity
;; Check if an oracle is active
(contract-call? .green-oracle is-oracle-active 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get oracle information and statistics
(contract-call? .green-oracle get-oracle-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get contract owner
(contract-call? .green-oracle get-owner)
```

## Contract Functions Documentation

### Public Functions

#### `add-oracle (oracle principal)`
Adds a new authorized oracle to the system.
- **Access**: Contract owner only
- **Parameters**:
  - `oracle`: Principal address of the oracle to add
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_UNAUTHORIZED (u100)`: Caller is not the contract owner
  - `ERR_ORACLE_EXISTS (u103)`: Oracle already exists

#### `remove-oracle (oracle principal)`
Removes an oracle from the authorized list.
- **Access**: Contract owner only
- **Parameters**:
  - `oracle`: Principal address of the oracle to remove
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_UNAUTHORIZED (u100)`: Caller is not the contract owner
  - `ERR_ORACLE_NOT_FOUND (u104)`: Oracle does not exist

#### `update-oracle-status (oracle principal) (active bool)`
Activates or deactivates an oracle without removing it.
- **Access**: Contract owner only
- **Parameters**:
  - `oracle`: Principal address of the oracle
  - `active`: Boolean status (true = active, false = inactive)
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_UNAUTHORIZED (u100)`: Caller is not the contract owner
  - `ERR_ORACLE_NOT_FOUND (u104)`: Oracle does not exist

#### `update-price (carbon-type (string-ascii 20)) (price uint) (volume-24h uint)`
Updates the price for a specific carbon credit type.
- **Access**: Authorized and active oracles only
- **Parameters**:
  - `carbon-type`: Identifier for the carbon credit standard (e.g., "VCS", "GS")
  - `price`: Price in micro-USD (1 USD = 1,000,000 micro-USD)
  - `volume-24h`: 24-hour trading volume in micro-USD
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_UNAUTHORIZED (u100)`: Caller is not an authorized/active oracle or contract is paused
  - `ERR_INVALID_PRICE (u101)`: Price is zero or negative

#### `pause-contract ()`
Pauses the contract, preventing price updates.
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_UNAUTHORIZED (u100)`: Caller is not the contract owner

#### `resume-contract ()`
Resumes the contract, allowing price updates.
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR_UNAUTHORIZED (u100)`: Caller is not the contract owner

### Read-Only Functions

#### `get-price (carbon-type (string-ascii 20))`
Retrieves the current price data for a carbon credit type.
- **Returns**: `(ok (some {...}))` with price data or `(ok none)` if not found

#### `get-fresh-price (carbon-type (string-ascii 20))`
Retrieves price data only if it's been updated within MAX_PRICE_AGE blocks.
- **Returns**: `(ok {...})` with price data
- **Errors**:
  - `ERR_INVALID_CARBON_TYPE (u106)`: Carbon type not found
  - `ERR_STALE_PRICE (u105)`: Price data is too old

#### `get-oracle-info (oracle principal)`
Retrieves information about an oracle.
- **Returns**: `(ok (some {...}))` with oracle data or `(ok none)` if not found

#### `is-oracle-active (oracle principal)`
Checks if an oracle is authorized and active.
- **Returns**: `(ok true)` or `(ok false)`

#### `get-price-history (carbon-type (string-ascii 20)) (index uint)`
Retrieves a specific price history entry.
- **Parameters**:
  - `carbon-type`: Carbon credit type identifier
  - `index`: History index (0-9)
- **Returns**: `(ok (some {...}))` with historical price data or `(ok none)`

#### `get-history-index (carbon-type (string-ascii 20))`
Gets the current history index for a carbon type.
- **Returns**: `(ok uint)` with the current index

#### `is-paused ()`
Checks if the contract is paused.
- **Returns**: `(ok true)` or `(ok false)`

#### `get-owner ()`
Returns the contract owner address.
- **Returns**: `(ok principal)` with the owner address

#### `get-price-data-for-average (carbon-type (string-ascii 20)) (num-entries uint)`
Retrieves the last N price entries for calculating averages client-side.
- **Parameters**:
  - `carbon-type`: Carbon credit type identifier
  - `num-entries`: Number of entries to retrieve (max 10)
- **Returns**: `(ok {...})` with up to 5 most recent entries

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller is not authorized for this operation |
| u101 | ERR_INVALID_PRICE | Price value is invalid (zero or negative) |
| u102 | ERR_INVALID_ORACLE | Oracle is invalid or inactive |
| u103 | ERR_ORACLE_EXISTS | Oracle already exists in the system |
| u104 | ERR_ORACLE_NOT_FOUND | Oracle not found in the system |
| u105 | ERR_STALE_PRICE | Price data is older than MAX_PRICE_AGE |
| u106 | ERR_INVALID_CARBON_TYPE | Carbon type not found |

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .green-oracle get-owner)
```

3. Add oracles and update prices:
```clarity
;; Add an oracle
(contract-call? .green-oracle add-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Update a price (switch to oracle account first)
(contract-call? .green-oracle update-price "VCS" u15500000 u1000000000000)
```

### Testnet Deployment

1. Configure your testnet settings in `green-oracle_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment:
```bash
clarinet deployments check --network testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `green-oracle_contract/settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy using Clarinet:
```bash
clarinet deployments apply --network mainnet
```

4. Important post-deployment steps:
   - Add authorized oracles immediately after deployment
   - Test all critical functions with small values first
   - Monitor oracle activity and price updates
   - Document the deployed contract address

## Security Notes

### Access Control

- **Contract Owner**: The deployer (`tx-sender` at deployment time) has exclusive rights to:
  - Add and remove oracles
  - Update oracle status
  - Pause and resume the contract

- **Authorized Oracles**: Only active, authorized oracles can update prices

- **Public Read Access**: All price data and oracle information is publicly readable

### Best Practices

1. **Oracle Management**:
   - Only authorize trusted oracle providers
   - Regularly audit oracle activity using `get-oracle-info`
   - Deactivate oracles immediately if suspicious activity is detected
   - Maintain multiple diverse oracle sources for redundancy

2. **Price Validation**:
   - Always use `get-fresh-price` for critical operations requiring current data
   - Implement client-side sanity checks on price values
   - Monitor for unusual price spikes or anomalies
   - Consider using `get-price-data-for-average` for averaging multiple data points

3. **Emergency Response**:
   - Use `pause-contract` immediately if security issues are detected
   - Have a documented process for oracle compromise scenarios
   - Maintain backup oracle contacts for emergency updates

4. **Data Integrity**:
   - Price updates are timestamped with block height
   - Price history is immutable once written
   - Oracle attribution is permanently recorded
   - All state changes are atomic

### Known Limitations

- Price history is limited to the last 10 updates per carbon type
- MAX_PRICE_AGE is hardcoded to 144 blocks (approximately 24 hours)
- Carbon type identifiers are limited to 20 ASCII characters
- Contract owner cannot be changed after deployment
- Pausing only prevents price updates, not read operations

### Audit Status

This contract has not undergone a formal security audit. Use at your own risk in production environments. Consider obtaining a professional audit before handling significant value.

## Carbon Credit Standards

Common carbon credit types this oracle can support:

- **VCS** (Verified Carbon Standard): Voluntary carbon market standard
- **GS** (Gold Standard): Premium voluntary carbon credits
- **CAR** (Climate Action Reserve): North American carbon offset registry
- **ACR** (American Carbon Registry): Voluntary carbon offset program
- **CDM** (Clean Development Mechanism): UN-backed carbon credits
- **VER** (Verified Emission Reduction): Generic verified emissions reductions

## Development and Testing

### Running Tests

```bash
cd green-oracle_contract
npm test
```

### Test Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

## Contributing

Contributions are welcome. Please ensure:

- All tests pass before submitting pull requests
- New features include corresponding test coverage
- Code follows Clarity best practices
- Documentation is updated for any API changes

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the project repository.
