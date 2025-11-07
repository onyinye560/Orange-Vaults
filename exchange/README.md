#  Orange Vaults

> Bitcoin-native options and derivatives protocol built on Stacks

Orange Vaults is a decentralized options platform that brings sophisticated financial instruments to Bitcoin through the Stacks blockchain. Write, buy, and exercise options contracts with Bitcoin finality and Clarity smart contract security.

##  Features

- **Create Options**: Write call or put options with customizable parameters
- **Trade Options**: Buy options by paying premiums to option writers
- **Exercise Rights**: Option holders can exercise before expiry
- **Collateral Management**: Automated collateral locking and reclamation
- **Protocol Fees**: Built-in fee mechanism (default 0.3%)
- **Bitcoin Security**: Leverages Stacks' Bitcoin finality

##  Architecture

### Smart Contract Components

**Core Functions:**
- `create-option` - Write a new option contract
- `buy-option` - Purchase an existing option
- `exercise-option` - Exercise your option rights
- `reclaim-collateral` - Reclaim collateral after expiry

**Option Parameters:**
- Type: CALL (true) or PUT (false)
- Strike Price: Exercise price in microSTX
- Premium: Cost to purchase the option
- Collateral: Amount locked by writer
- Expiry Block: Block height when option expires
- Asset: Underlying asset identifier

### Data Structures

```clarity
options: {
  writer: principal,
  holder: optional principal,
  option-type: bool,
  strike-price: uint,
  premium: uint,
  collateral: uint,
  expiry-block: uint,
  exercised: bool,
  asset: string
}
```

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testnet/mainnet deployment
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/onyinye560/Orange-Vaults.git
cd orange-vaults

# Install dependencies
clarinet integrate

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

### Local Development

```bash
# Start local devnet
clarinet devnet start

# Deploy to devnet
clarinet deploy --devnet

# Interactive console
clarinet console
```

##  Usage Examples

### Creating an Option

```clarity
;; Create a CALL option
(contract-call? .orange-vaults create-option
  true              ;; CALL option
  u1000000000       ;; Strike: 1000 STX
  u50000000         ;; Premium: 50 STX
  u1000000000       ;; Collateral: 1000 STX
  u5000             ;; Expires at block 5000
  "sBTC"            ;; Asset
)
```

### Buying an Option

```clarity
;; Buy option with ID 1
(contract-call? .orange-vaults buy-option u1)
```

### Exercising an Option

```clarity
;; Exercise option before expiry
(contract-call? .orange-vaults exercise-option u1)
```

### Reclaiming Collateral

```clarity
;; Reclaim if expired and not exercised
(contract-call? .orange-vaults reclaim-collateral u1)
```

##  Security Considerations

- **Collateral Requirements**: Writers must lock sufficient collateral
- **Expiry Checks**: Options cannot be exercised after expiry
- **Authorization**: Only holders can exercise, only writers can reclaim
- **Fee Protection**: Protocol fees capped at 10% maximum
- **Reentrancy**: Clarity's design prevents reentrancy attacks

##  Protocol Economics

- **Default Fee**: 0.3% (30 basis points)
- **Fee Distribution**: Collected by protocol treasury
- **Collateralization**: 100%+ of strike price required
- **Settlement**: Immediate on-chain settlement

##  Roadmap

- [ ] **Phase 1**: Core options functionality (CURRENT)
- [ ] **Phase 2**: sBTC integration for Bitcoin-settled options
- [ ] **Phase 3**: Order book and matching engine
- [ ] **Phase 4**: Advanced strategies (spreads, straddles)
- [ ] **Phase 5**: Automated market maker for options
- [ ] **Phase 6**: Oracle integration for real-time pricing