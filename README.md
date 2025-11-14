
A blockchain-based anti-counterfeit solution that links physical goods to immutable on-chain authenticity records. This smart contract enables manufacturers, distributors, and consumers to verify the legitimacy of products throughout the supply chain.

## Overview

The Supply Chain Authenticity System provides a decentralized platform for registering products, tracking their movement through distribution channels, and enabling instant verification of product authenticity. Each physical item receives a unique identifier that corresponds to an on-chain record containing manufacturing details, ownership history, and verification status.

## Key Features

### Product Registration
- Manufacturers register products with unique identifiers
- Capture manufacturing date, batch information, and product specifications
- Establish immutable origin records for each item

### Authentication & Verification
- Consumers and distributors can verify product legitimacy instantly
- Track complete ownership and transfer history
- Identify counterfeit attempts through duplicate or invalid identifiers

### Manufacturer Management
- Authorized manufacturer registration and management
- Reputation tracking based on verified products
- Ability to revoke manufacturer authorization if fraud detected

### Transfer Tracking
- Record product transfers between parties in the supply chain
- Maintain complete audit trail from manufacturer to end consumer
- Timestamp each transfer for temporal verification

### Status Management
- Products can be marked as active, transferred, or flagged as suspicious
- Support for product recalls through status updates
- Automatic validation checks during transfers

## Technical Implementation

Built entirely in Clarity smart contract language for the Stacks blockchain. The system uses:
- Maps for efficient product and manufacturer lookups
- Data variables for system-wide counters and administrator controls
- Public functions for state-changing operations
- Read-only functions for verification queries

## Use Cases

1. **Luxury Goods** - Verify authenticity of high-value items like watches, handbags, and jewelry
2. **Pharmaceuticals** - Ensure medicine integrity and prevent dangerous counterfeits
3. **Electronics** - Validate genuine products and authorized distribution channels
4. **Fashion & Apparel** - Combat counterfeit clothing and accessories
5. **Automotive Parts** - Verify genuine replacement parts and prevent safety risks

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd supply-chain-authenticity
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Contract Functions

### Manufacturer Functions
- `register-manufacturer` - Add authorized manufacturers to the system
- `revoke-manufacturer` - Remove manufacturer authorization
- `get-manufacturer` - Query manufacturer details

### Product Functions
- `register-product` - Create new product authenticity record
- `transfer-product` - Record ownership transfer
- `verify-product` - Check product authenticity and status
- `flag-product-suspicious` - Report potential counterfeit
- `recall-product` - Initiate product recall

### Query Functions
- `get-product-details` - Retrieve complete product information
- `get-transfer-history-count` - Check number of ownership changes
- `is-product-genuine` - Boolean authenticity check
- `get-total-products` - System-wide product count

## Security Considerations

- Only authorized manufacturers can register products
- Contract administrator controls manufacturer authorization
- Product identifiers are unique and cannot be duplicated
- All transfers are recorded with timestamps and cannot be altered
- Suspicious products are flagged for investigation

## License

MIT License - Open source for supply chain transparency

## Contributing

Contributions welcome. Please ensure all code passes `clarinet check` before submitting.
