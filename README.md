MeterFi is a blockchain-based utility consumption tracking system that tokenizes smart meter readings. The platform enables transparent, immutable recording of energy, water, and gas consumption data while allowing utilities and consumers to interact through a decentralized infrastructure.

## Core Features

### Meter Registration & Management
- Register smart meters with unique identifiers and location data
- Associate meters with consumer addresses and utility providers
- Track meter status (active, inactive, maintenance)
- Update meter metadata and ownership

### Consumption Recording
- Record timestamped utility consumption readings
- Support multiple utility types (electricity, water, gas)
- Store consumption data with tamper-proof blockchain verification
- Calculate consumption deltas between readings

### Tokenized Consumption Credits
- Mint consumption tokens representing utility usage
- Enable peer-to-peer trading of consumption credits
- Support consumption credit transfers between addresses
- Burn tokens when utility bills are settled

### Billing & Settlement
- Generate verifiable consumption bills based on meter readings
- Track payment status for consumption periods
- Enable multi-signature approvals for large settlements
- Maintain billing history on-chain

### Data Analytics & Reporting
- Query consumption patterns by time period
- Aggregate consumption data across multiple meters
- Generate consumption reports for regulatory compliance
- Calculate average consumption rates

## Technical Architecture

### Data Structures

**Meters**: Unique meter registrations with metadata
- Meter ID, type, location, owner, utility provider
- Registration timestamp and status

**Readings**: Timestamped consumption measurements
- Meter ID, reading value, timestamp, validator
- Previous reading reference for delta calculation

**Tokens**: Consumption credit balances
- Address-based token balances
- Total supply tracking

**Bills**: Payment records for consumption periods
- Meter ID, amount due, payment status, period

## Smart Contract Functions

### Administrative Functions
- Register new meters
- Update meter status
- Designate authorized validators
- Set utility rates

### Consumer Functions
- Submit meter readings (authorized validators only)
- View consumption history
- Transfer consumption tokens
- Pay utility bills

### Query Functions
- Get meter details
- Retrieve consumption data
- Check token balances
- View billing history

## Security Model

- Only authorized validators can submit readings
- Meter owners have exclusive update rights
- Consumption tokens are non-inflationary
- All transactions are cryptographically verified

## Use Cases

1. **Residential Utility Tracking**: Homeowners monitor real-time consumption
2. **Commercial Energy Management**: Businesses optimize usage patterns
3. **Peer-to-Peer Energy Trading**: Consumers trade excess renewable credits
4. **Regulatory Compliance**: Utilities provide auditable consumption data
5. **Smart Grid Integration**: Automated billing based on blockchain data

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain testnet access

### Installation
```bash
clarinet new meterfi
cd meterfi
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Project Structure
```
meterfi/
├── contracts/
│   └── meter-tokenization.clar
├── tests/
│   └── meter-tokenization_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT License - Open source utility tokenization infrastructure

## Contributing

Contributions welcome. Submit pull requests with comprehensive test coverage.

## Contact

For inquiries about MeterFi integration, reach out through the project repository.
