
## Overview

This smart contract enables authors to register their literary works, tokenize publishing rights, and license them to publishers or investors through a decentralized marketplace. All transactions are transparent, immutable, and enforced by smart contract logic.

## Core Features

### Work Registration
- Authors register their books with metadata (title, ISBN, genre, publication year)
- Each work receives a unique identifier
- Authors maintain ownership records on-chain

### Rights Tokenization
- Authors can mint publishing rights tokens for their works
- Rights can be split into multiple tokens (e.g., regional rights, format rights)
- Each token represents a specific set of publishing permissions
- Token supply is controlled by the original author

### Licensing System
- Publishers can purchase or lease publishing rights tokens
- License terms include duration, territory, and format specifications
- Automatic royalty distribution on license activation
- Licenses have expiration dates enforced by block height

### Marketplace Operations
- List publishing rights for sale at fixed prices
- Transfer rights between parties
- Track license history and current rights holders
- Query available rights by work or owner

### Revenue Management
- Authors receive payments directly when rights are sold
- Platform fee collection mechanism
- Transparent pricing and transaction history

## Technical Architecture

### Data Structures
- **Works Registry**: Maps work IDs to author principals and metadata
- **Rights Tokens**: NFT-like tokens representing specific publishing rights
- **Licenses**: Active licenses with terms and expiration data
- **Listings**: Marketplace listings with pricing information

### Access Control
- Only work authors can mint new rights tokens
- Rights holders can create licenses
- License holders have time-limited permissions
- Admin functions for platform management

## Usage Workflow

1. **Author Registration**: Author calls `register-work` with book details
2. **Rights Creation**: Author mints rights tokens via `mint-publishing-right`
3. **Listing**: Rights holder lists token for sale using `list-right-for-sale`
4. **Purchase**: Buyer purchases right through `purchase-right`
5. **Licensing**: New owner creates license with `create-license`
6. **Verification**: Anyone can verify active licenses and ownership

## Security Features

- Ownership verification before all privileged operations
- License expiration enforcement
- Prevent double-spending of rights
- Immutable work registration
- Protected metadata updates

## Smart Contract Functions

See contract source code for complete function specifications including:
- Work registration and metadata management
- Rights minting and transfer
- Marketplace listing and purchasing
- License creation and verification
- Royalty and fee handling

## Development

Built with Clarinet for the Stacks blockchain using Clarity smart contract language.

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity and Stacks blockchain

### Testing
```bash
clarinet check
clarinet test
```

## License

MIT License - See LICENSE file for details
