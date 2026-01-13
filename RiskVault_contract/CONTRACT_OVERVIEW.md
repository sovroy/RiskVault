# RiskVault Smart Contract Overview

## Project Description
RiskVault is a geopolitical risk oracle that synthesizes sovereign stability and conflict metrics into tradeable synthetic instruments for hedging regional instability.

## Contract Features

### 1. **Oracle System**
- Authorized oracles can submit regional risk data
- Three key metrics tracked per region:
  - **Sovereignty Score** (0-1000): Higher = more stable government
  - **Conflict Intensity** (0-1000): Higher = more active conflict
  - **Economic Stability** (0-1000): Higher = more stable economy
- Composite risk score calculated with weighted formula: 30% sovereignty, 40% conflict, 30% economy

### 2. **Risk Instruments**
- Two types of synthetic instruments:
  - **Long Risk**: Profits when regional risk increases
  - **Short Risk**: Profits when regional risk decreases
- Each instrument is tied to a specific region
- Requires collateral (in STX) to open positions
- Has a maturity block height for settlement

### 3. **Position Management**
- Users deposit STX as collateral
- Open positions by locking collateral against risk instruments
- Positions mint fungible risk tokens representing exposure
- Close positions to settle based on risk movement
- Payout calculated based on difference between entry risk and current risk

### 4. **Risk Scoring**
- All scores on 0-1000 scale
- Composite risk above 800 considered "critical"
- Historical tracking of all risk updates per region

## Key Functions

### Oracle Functions
- `add-oracle`: Owner adds authorized data providers
- `remove-oracle`: Owner removes oracle authorization
- `submit-risk-data`: Oracles submit regional metrics

### Instrument Functions
- `create-instrument`: Owner creates new tradeable instruments
- `deactivate-instrument`: Owner deactivates instruments

### User Functions
- `deposit-collateral`: Deposit STX collateral
- `withdraw-collateral`: Withdraw available collateral
- `open-position`: Enter a position in an instrument
- `close-position`: Exit position and settle payout

### Read-Only Functions
- `get-oracle`: Check oracle status
- `get-regional-metrics`: View region's risk data
- `get-instrument`: View instrument details
- `get-position`: View position details
- `get-user-position`: Find user's position for an instrument
- `get-collateral-balance`: Check available collateral
- `get-risk-token-balance`: Check risk token holdings
- `get-contract-stats`: View overall contract statistics
- `is-critical-risk`: Check if region is at critical risk level

## Payout Mechanism

### Long Risk Positions
- **Profit**: When regional risk increases from entry to exit
- **Loss**: When regional risk decreases from entry to exit
- Formula: `collateral ± (collateral × risk_change / 1000)`

### Short Risk Positions
- **Profit**: When regional risk decreases from entry to exit
- **Loss**: When regional risk increases from entry to exit
- Formula: `collateral ± (collateral × risk_change / 1000)`

## Security Features
- Owner-only functions for oracle and instrument management
- Authorization checks for oracle data submission
- Position ownership verification on closure
- Collateral sufficiency checks before opening positions
- Input validation on all risk scores and amounts

## Use Cases
1. **Hedge Geopolitical Exposure**: Companies with operations in volatile regions can hedge risk
2. **Speculative Trading**: Traders can take positions on regional stability predictions
3. **Risk Assessment**: Track real-time composite risk scores across multiple regions
4. **Portfolio Diversification**: Add geopolitical risk as an asset class

## Contract Status
✅ **Compiled Successfully** with Clarinet
- No compilation errors
- Standard warnings for unchecked data (expected for user inputs)
- Ready for testing and deployment

## Next Steps
1. Write comprehensive unit tests
2. Test oracle submission workflow
3. Test position lifecycle (open -> close)
4. Test edge cases (insufficient collateral, unauthorized access, etc.)
5. Deploy to testnet for integration testing
