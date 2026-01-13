# RiskVault

A geopolitical risk oracle synthesizing sovereign stability and conflict metrics into tradeable synthetic instruments for hedging regional instability on the Stacks blockchain.

## Overview

RiskVault enables users to hedge against or speculate on geopolitical risk by creating tradeable synthetic instruments backed by real-time regional risk data. The contract combines sovereignty scores, conflict intensity, and economic stability metrics into composite risk scores that drive the value of positions.

## Features

- **Oracle Network**: Authorized data providers submit verified regional risk metrics
- **Synthetic Risk Instruments**: Create long or short positions on regional geopolitical risk
- **Collateralized Positions**: STX-backed positions with automatic settlement based on risk movement
- **Multi-Metric Risk Scoring**: Composite risk calculated from sovereignty, conflict, and economic indicators
- **Fungible Risk Tokens**: Transferable tokens representing position units
- **Real-Time Risk Tracking**: Monitor regional stability across multiple metrics with historical data
- **Critical Risk Alerts**: Automated flagging of regions exceeding risk thresholds

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Token Standard**: SIP-010 compatible fungible token (risk-token)
- **Risk Scoring Scale**: 0-1000 (integers)
- **Collateral**: STX (microSTX precision)
- **Settlement**: Block height-based maturity

### Architecture Components

1. **Oracle System**: Manages authorized data providers and risk submissions
2. **Regional Metrics Store**: Tracks sovereignty, conflict, and economic data per region
3. **Risk Instruments**: Synthetic products with configurable collateral requirements
4. **Position Management**: User positions with locked collateral and profit/loss calculation
5. **Collateral Vault**: Contract-held STX for position backing

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v16+ (for testing)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/riskvault.git
cd riskvault
```

2. Navigate to the contract directory:
```bash
cd RiskVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run the local development console:
```bash
clarinet console
```

## Usage Examples

### Oracle Operations

#### Add an Oracle
Only the contract owner can authorize oracles:
```clarity
(contract-call? .RiskVault add-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Submit Risk Data
Authorized oracles submit regional metrics:
```clarity
(contract-call? .RiskVault submit-risk-data
    "eastern-europe"
    u650   ;; sovereignty-score (0-1000, higher = more stable)
    u720   ;; conflict-intensity (0-1000, higher = more conflict)
    u580)  ;; economic-stability (0-1000, higher = more stable)
```

### Instrument Creation

Create a new risk instrument (owner only):
```clarity
(contract-call? .RiskVault create-instrument
    "eastern-europe"     ;; region
    "long-risk"          ;; instrument-type: "long-risk" or "short-risk"
    u1000000            ;; collateral-required per unit (1 STX in microSTX)
    u1440)              ;; maturity-blocks (~10 days at 10min/block)
```

### Trading Positions

#### 1. Deposit Collateral
```clarity
(contract-call? .RiskVault deposit-collateral u5000000) ;; 5 STX
```

#### 2. Open a Position
```clarity
(contract-call? .RiskVault open-position
    u1     ;; instrument-id
    u3)    ;; units (requires 3 STX collateral if requirement is 1 STX/unit)
```

#### 3. Close Position and Settle
```clarity
(contract-call? .RiskVault close-position u1) ;; position-id
;; Returns payout based on risk movement
```

#### 4. Withdraw Available Collateral
```clarity
(contract-call? .RiskVault withdraw-collateral u2000000) ;; 2 STX
```

### Query Functions

#### Get Regional Risk Metrics
```clarity
(contract-call? .RiskVault get-regional-metrics "eastern-europe")
;; Returns:
;; {
;;   sovereignty-score: uint,
;;   conflict-intensity: uint,
;;   economic-stability: uint,
;;   composite-risk: uint,
;;   last-updated: uint,
;;   update-count: uint
;; }
```

#### Check Collateral Balance
```clarity
(contract-call? .RiskVault get-collateral-balance tx-sender)
```

#### View Position Details
```clarity
(contract-call? .RiskVault get-position u1) ;; position-id
```

#### Check if Region is Critical
```clarity
(contract-call? .RiskVault is-critical-risk "eastern-europe")
;; Returns true if composite-risk >= 800
```

#### Get Contract Statistics
```clarity
(contract-call? .RiskVault get-contract-stats)
;; Returns: {oracle-count, instrument-count, position-count, total-collateral}
```

## Contract Functions Documentation

### Public Functions

#### Oracle Management

**add-oracle** `(principal) -> (response bool uint)`
- Authorizes a new oracle data provider
- Access: Contract owner only
- Parameters: Oracle principal address

**remove-oracle** `(principal) -> (response bool uint)`
- Removes oracle authorization
- Access: Contract owner only
- Parameters: Oracle principal address

**submit-risk-data** `(string-ascii string-ascii uint uint uint) -> (response uint uint)`
- Submits regional risk metrics
- Access: Authorized oracles only
- Parameters: region, sovereignty-score, conflict-intensity, economic-stability
- Returns: Calculated composite risk score
- Validation: All scores must be 0-1000

#### Instrument Management

**create-instrument** `(string-ascii uint uint) -> (response uint uint)`
- Creates a new tradeable risk instrument
- Access: Contract owner only
- Parameters: region, instrument-type, collateral-required, maturity-blocks
- Returns: New instrument ID
- Note: Region must have existing risk data

**deactivate-instrument** `(uint) -> (response bool uint)`
- Deactivates an instrument (prevents new positions)
- Access: Contract owner only
- Parameters: instrument-id

#### Position Management

**deposit-collateral** `(uint) -> (response uint uint)`
- Deposits STX collateral into the contract
- Access: Any user
- Parameters: amount (in microSTX)
- Returns: New collateral balance

**withdraw-collateral** `(uint) -> (response uint uint)`
- Withdraws available STX collateral
- Access: Any user
- Parameters: amount (in microSTX)
- Returns: Remaining collateral balance
- Validation: Sufficient unlocked collateral

**open-position** `(uint uint) -> (response uint uint)`
- Opens a position in a risk instrument
- Access: Any user with sufficient collateral
- Parameters: instrument-id, units
- Returns: New position ID
- Effects: Locks collateral, mints risk tokens

**close-position** `(uint) -> (response uint uint)`
- Closes a position and settles profit/loss
- Access: Position holder only
- Parameters: position-id
- Returns: Final payout amount (collateral ± profit/loss)
- Effects: Burns risk tokens, releases collateral with P&L

### Read-Only Functions

**get-oracle** `(principal) -> (response (optional {active: bool, submissions: uint, last-update: uint}) uint)`
- Returns oracle information and statistics

**get-regional-metrics** `(string-ascii) -> (response (optional {...}) uint)`
- Returns all risk metrics for a region

**get-instrument** `(uint) -> (response (optional {...}) uint)`
- Returns instrument details including strike risk and maturity

**get-position** `(uint) -> (response (optional {...}) uint)`
- Returns position details including collateral locked and entry risk

**get-user-position** `(principal uint) -> (response (optional {...}) uint)`
- Finds user's position for a specific instrument

**get-collateral-balance** `(principal) -> (response uint uint)`
- Returns user's available (unlocked) collateral balance

**get-risk-token-balance** `(principal) -> (response uint uint)`
- Returns user's risk token balance

**get-contract-stats** `(response {...} uint)`
- Returns aggregate contract statistics

**is-critical-risk** `(string-ascii) -> (response bool uint)`
- Checks if region's composite risk exceeds critical threshold (800)

## Risk Calculation Methodology

### Composite Risk Formula

The composite risk score combines three metrics with weighted contributions:

```
composite_risk = (30% × sovereignty_risk) +
                 (40% × conflict_intensity) +
                 (30% × economic_risk)

Where:
- sovereignty_risk = 1000 - sovereignty_score
- economic_risk = 1000 - economic_stability
- conflict_intensity = raw conflict value
```

### Payout Calculation

**Long Risk Positions** (profit when risk increases):
```
payout = collateral + (collateral × (current_risk - entry_risk) / 1000)
```

**Short Risk Positions** (profit when risk decreases):
```
payout = collateral + (collateral × (entry_risk - current_risk) / 1000)
```

**Examples**:
- Entry risk: 600, Current risk: 800, Collateral: 1000 STX
  - Long position: 1000 + (1000 × 200 / 1000) = 1200 STX (+20%)
  - Short position: 1000 - (1000 × 200 / 1000) = 800 STX (-20%)

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
deployment_fee_rate = 10
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/testnet.yaml
```

3. Or deploy using Stacks CLI:
```bash
stacks deploy RiskVault.clar --testnet
```

### Mainnet Deployment

1. Audit the contract thoroughly
2. Configure mainnet settings in `settings/Mainnet.toml`
3. Deploy with proper key management:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/mainnet.yaml
```

4. Verify contract on explorer:
   - Visit: `https://explorer.stacks.co/txid/[DEPLOYMENT_TX]?chain=mainnet`

### Post-Deployment Setup

1. Add initial oracles:
```clarity
(contract-call? .RiskVault add-oracle 'ORACLE_PRINCIPAL_1)
(contract-call? .RiskVault add-oracle 'ORACLE_PRINCIPAL_2)
```

2. Submit initial regional data through authorized oracles

3. Create initial instruments for key regions:
```clarity
(contract-call? .RiskVault create-instrument "region-name" "long-risk" u1000000 u4320)
```

## Security Considerations

### Access Control
- **Owner Functions**: Oracle management, instrument creation/deactivation
- **Oracle Functions**: Risk data submission (requires authorization)
- **User Functions**: Position management (requires collateral)
- **Position Closure**: Only position holder can close their own positions

### Risk Factors

1. **Oracle Trust**: System depends on honest oracle data submission
   - Mitigation: Use multiple trusted oracles, implement oracle reputation tracking

2. **Collateral Sufficiency**: Extreme risk movements could exceed collateral
   - Mitigation: Set appropriate collateral requirements per instrument

3. **Settlement Timing**: Positions settled at user discretion, not at maturity
   - Note: Users control when to realize profits/losses

4. **Front-Running**: Oracle data visible before position changes
   - Mitigation: Consider delayed settlement or commit-reveal schemes

5. **Integer Overflow**: Clarity's built-in overflow protection active
   - Safe: All arithmetic operations checked by Clarity runtime

### Best Practices

- **For Contract Owners**:
  - Carefully vet oracle providers before authorization
  - Set reasonable collateral requirements (typically 100-200% of max expected payout)
  - Monitor total collateral vs. total positions
  - Deactivate instruments if oracle data becomes stale

- **For Oracles**:
  - Submit timely, accurate data from verified sources
  - Maintain consistent update frequency
  - Document data sources and methodology

- **For Users**:
  - Understand risk calculation methodology
  - Monitor positions regularly
  - Ensure sufficient collateral before opening positions
  - Be aware that unrealized P&L depends on latest oracle data

### Audit Status

This contract has not been professionally audited. Users should:
- Review the code thoroughly before deployment
- Start with small position sizes
- Consider a bug bounty program
- Engage professional auditors before mainnet launch

## Testing

### Run Unit Tests
```bash
clarinet test
```

### Interactive Testing
```bash
clarinet console
```

Example test sequence:
```clarity
;; Setup
(contract-call? .RiskVault add-oracle tx-sender)
(contract-call? .RiskVault submit-risk-data "test-region" u500 u600 u550)

;; Create instrument
(contract-call? .RiskVault create-instrument "test-region" "long-risk" u1000000 u100)

;; User flow
(contract-call? .RiskVault deposit-collateral u5000000)
(contract-call? .RiskVault open-position u1 u2)
(contract-call? .RiskVault get-position u1)

;; Update risk
(contract-call? .RiskVault submit-risk-data "test-region" u400 u700 u450)

;; Close position
(contract-call? .RiskVault close-position u1)
```

## Use Cases

### 1. Corporate Risk Hedging
Companies with operations in volatile regions can hedge geopolitical exposure:
- Manufacturing company in Eastern Europe buys long-risk positions
- If conflict escalates, risk increases, position profits offset operational losses

### 2. Speculative Trading
Traders analyze geopolitical developments and take positions:
- Buy long-risk before anticipated elections in unstable regions
- Buy short-risk when peace negotiations progress

### 3. Portfolio Diversification
Institutional investors add geopolitical risk as an asset class:
- Low correlation with traditional assets
- Direct exposure to sovereign risk factors

### 4. Risk Intelligence
Organizations monitor real-time composite risk scores:
- Track multiple regions simultaneously
- Receive alerts when regions reach critical thresholds
- Historical risk data for trend analysis

## Roadmap

- [ ] Multi-oracle aggregation with median calculation
- [ ] Time-weighted average risk scores to prevent manipulation
- [ ] Automated settlement at maturity block height
- [ ] LP pools for instrument liquidity
- [ ] Oracle reputation and stake requirements
- [ ] Integration with external data APIs (off-chain oracles)
- [ ] Risk instrument options (calls/puts on risk levels)
- [ ] Governance token for parameter updates

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet test`)
5. Submit a pull request with detailed description

## License

MIT License - see LICENSE file for details

## Disclaimer

This smart contract is provided as-is for educational and experimental purposes. The contract has not been audited and should not be used in production without proper security review. Users assume all risks including loss of funds. Geopolitical risk instruments are speculative and highly volatile. Past regional stability does not predict future risk.

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/overview)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/getting-started)
- [SIP-010 Fungible Token Standard](https://github.com/stacksgov/sips/blob/main/sips/sip-010/sip-010-fungible-token-standard.md)

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Join the Stacks Discord community
- Review the contract code in `RiskVault_contract/contracts/RiskVault.clar`

---

Built on Stacks blockchain with Clarity smart contracts.
