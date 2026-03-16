## Overview

Planning a wedding involves complex financial coordination between multiple parties. This contract provides a trustless system where:

- Multiple contributors can pledge and deposit funds
- Wedding organizers can record expenses transparently
- All financial activities are recorded on-chain
- Contributors can track how their funds are being utilized
- Budget limits and spending controls are enforced programmatically

## Features

### Contribution Management
- Family members and friends can register as contributors
- Pledges can be made before actual deposits
- Track individual contribution amounts and statuses
- View total contributions received

### Expense Tracking
- Record wedding expenses with descriptions and categories
- Link expenses to specific vendors or services
- Maintain running totals of spending
- Enforce budget limits automatically

### Budget Controls
- Set maximum budget thresholds
- Define spending categories (venue, catering, photography, etc.)
- Track remaining budget in real-time
- Prevent overspending through smart contract logic

### Transparency Features
- All contributions are publicly verifiable
- Expense records are immutable
- Contributor lists are accessible
- Financial summaries available on-demand

## Contract Functions

### Administrative Functions
- Initialize wedding event with details
- Set budget limits and categories
- Manage authorized spenders
- Update event status

### Contribution Functions
- Register as a contributor
- Make pledges
- Deposit contribution funds
- View personal contribution history

### Expense Functions
- Record new expenses
- Categorize spending
- Track vendor payments
- Generate spending reports

### Query Functions
- Get total contributions
- View all expenses
- Check remaining budget
- Retrieve contributor information

## Use Cases

1. **Family Contributions**: Parents from both sides contribute transparently to the wedding fund
2. **Friend Crowdfunding**: Extended network of friends can chip in with any amount
3. **Expense Accountability**: Couple can prove how funds were allocated
4. **Budget Planning**: Real-time visibility into available funds and spending
5. **Post-Wedding Reconciliation**: Complete audit trail of all financial activities

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Utilizes maps for efficient data storage
- Implements access controls for sensitive operations
- Error handling for all edge cases

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation
```bash
npm install
```

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Security Considerations

- Only authorized addresses can record expenses
- Contributors control their own deposits
- Budget limits prevent unauthorized overspending
- All state changes are atomic and validated

## License

MIT License
