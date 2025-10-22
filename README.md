# Marriage License Processing System

A blockchain-based marriage license processing system for county clerks to manage license applications, ceremony scheduling, and certificate issuance with transparent, immutable records.

## Overview

This system provides a comprehensive digital solution for county clerk offices to manage the full lifecycle of marriage licenses, from application submission through certificate issuance. Built on the Stacks blockchain using Clarity smart contracts.

## Real-Life Application

County clerks process thousands of marriage license applications annually. This system digitizes and automates:

- Marriage license applications and processing
- Ceremony scheduling and coordination
- Certificate generation and issuance
- Application fee tracking
- Waiting period management
- Public record maintenance

## Features

### Marriage Processor Contract

The `marriage-processor` contract provides comprehensive marriage license management:

- **Application Management**: Submit and process marriage license applications
- **Ceremony Scheduling**: Coordinate ceremony dates and officiants
- **Certificate Issuance**: Generate marriage certificates upon ceremony completion
- **Waiting Period Enforcement**: Automated waiting period compliance
- **Fee Tracking**: Record application and certificate fees
- **Public Records**: Searchable marriage records for genealogy and legal purposes

## Smart Contracts

### marriage-processor.clar

Core contract for marriage license processing with the following capabilities:

- Submit marriage license applications for couples
- Review and approve/deny applications
- Schedule ceremonies with officiants
- Record ceremony completion
- Issue marriage certificates
- Query marriage records
- Track application status

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)

### Installation

```bash
# Clone the repository
git clone https://github.com/[username]/marriage-license-processing.git

# Navigate to project directory
cd marriage-license-processing

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

## Usage

### Submitting an Application

Couples can submit marriage license applications:

```clarity
(contract-call? .marriage-processor submit-application
  'SP2... ;; partner-1
  'SP3... ;; partner-2
  "John Smith" ;; partner-1-name
  "Jane Doe" ;; partner-2-name
)
```

### Scheduling a Ceremony

Clerk can schedule ceremony:

```clarity
(contract-call? .marriage-processor schedule-ceremony
  u1 ;; application-id
  u144000 ;; ceremony-block-height
  'SP4... ;; officiant
)
```

### Issuing Certificate

After ceremony completion:

```clarity
(contract-call? .marriage-processor issue-certificate u1) ;; application-id
```

## Architecture

The system uses a decentralized architecture where:

1. **Applicants**: Couples submit joint applications
2. **County Clerk**: Reviews and approves applications
3. **Officiants**: Registered officials who can perform ceremonies
4. **Smart Contract**: Manages workflow, enforces waiting periods, issues certificates
5. **Public Access**: Anyone can verify marriage records

## Security

- Both partners must sign application
- Only authorized clerks can approve applications
- Officiant registration and verification
- Immutable marriage records
- Waiting period enforcement
- Certificate uniqueness guaranteed

## Testing

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/marriage-processor_test.ts
```

## Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Commit your changes (`git commit -am 'Add new feature'`)
4. Push to the branch (`git push origin feature/improvement`)
5. Create a Pull Request

## License

MIT License - see LICENSE file for details

## Support

For issues and questions:
- Open an issue on GitHub
- Contact: [support email]

## Acknowledgments

Built for county clerk offices committed to efficient marriage license processing through transparent, automated digital systems.
