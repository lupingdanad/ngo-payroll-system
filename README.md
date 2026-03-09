
## Overview

This smart contract provides NGOs with a decentralized payroll infrastructure that ensures timely, transparent, and auditable payments to employees and volunteers. The system handles role-based compensation, payment scheduling, budget tracking, and comprehensive record-keeping.

## Key Features

### Staff & Volunteer Management
- Register employees and volunteers with unique identifiers
- Assign role-based compensation tiers
- Track employment status and payment history
- Support for both salaried staff and hourly volunteers

### Payment Processing
- Automated salary disbursements on scheduled intervals
- Flexible payment cycles (weekly, bi-weekly, monthly)
- Batch processing for multiple recipients
- Emergency payment capabilities for urgent situations

### Budget Control
- Set organizational budget limits
- Track total disbursements vs. available funds
- Prevent overspending through built-in checks
- Real-time budget utilization monitoring

### Accountability & Transparency
- Complete audit trail of all transactions
- Payment verification for each disbursement
- Public visibility into fund allocation
- Historical payment records for compliance

## Contract Architecture

### Data Structures

**Staff Records**
- Principal address
- Full name
- Role designation
- Monthly salary amount
- Join date
- Active status
- Total compensation received

**Payment Records**
- Payment identifier
- Recipient principal
- Amount disbursed
- Payment timestamp
- Payment category (salary/bonus/reimbursement)
- Authorized by

**Organization Settings**
- Admin principals
- Total budget allocation
- Current balance
- Payment cycles
- Minimum balance threshold

## Core Functions

### Administrative Operations
- `initialize-organization` - Set up NGO with initial parameters
- `add-admin` - Grant administrative privileges
- `set-budget` - Allocate organizational budget
- `update-payment-cycle` - Modify payment frequency

### Staff Management
- `register-staff-member` - Onboard new employee
- `register-volunteer` - Add volunteer to system
- `update-compensation` - Modify salary/rate
- `deactivate-member` - Remove from active payroll

### Payment Operations
- `process-salary-payment` - Execute individual payment
- `process-batch-payments` - Handle multiple payments
- `issue-bonus` - Distribute additional compensation
- `reimburse-expense` - Process expense reimbursements

### Query Functions
- `get-staff-details` - Retrieve member information
- `get-payment-history` - View past transactions
- `get-budget-status` - Check available funds
- `calculate-total-payroll` - Sum all obligations

## Security Features

- Multi-signature admin controls
- Role-based access restrictions
- Payment authorization requirements
- Budget overflow protection
- Immutable payment records

## Usage Workflow

1. **Setup**: Organization admin initializes contract with budget
2. **Onboarding**: Register all staff members and volunteers with compensation details
3. **Scheduling**: Configure payment cycles based on organizational needs
4. **Processing**: Execute payments according to schedule or on-demand
5. **Monitoring**: Track budget utilization and payment history
6. **Reporting**: Generate accountability reports from blockchain records

## Deployment Requirements

- Clarinet CLI installed
- Sufficient STX balance for contract deployment
- Admin wallet configured
- Initial budget allocation prepared

## Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## Benefits for NGOs

- **Transparency**: All stakeholders can verify fund allocation
- **Efficiency**: Reduces administrative overhead for payroll
- **Accountability**: Immutable records for donor reporting
- **Trust**: Cryptographic guarantees of payment execution
- **Compliance**: Automatic audit trail for regulatory requirements

## Technical Specifications

- Language: Clarity
- Blockchain: Stacks
- Contract Type: Payroll Management
- Access Control: Role-based
- State Management: On-chain data structures

## License

MIT License

## Support

For questions or issues, please refer to the project documentation or contact the development team.
