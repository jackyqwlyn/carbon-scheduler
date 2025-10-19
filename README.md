# Carbon Scheduler

A Stacks blockchain smart contract that automates scheduled carbon credit purchases and retirement activities. This contract enables users to create recurring purchase schedules for carbon credits and optionally retire them automatically to offset carbon emissions.

## Overview

Carbon Scheduler provides a decentralized solution for individuals and organizations to consistently invest in carbon credits through automated, scheduled purchases. The contract supports flexible scheduling intervals, automatic retirement options, and comprehensive tracking of all carbon credit activities.

## Features

- **Scheduled Purchases**: Create automated carbon credit purchase schedules with customizable intervals
- **Flexible Intervals**: Set purchase frequencies with minimum 100-block intervals (approximately 10 minutes)
- **Automatic Retirement**: Optional auto-retire feature to immediately retire purchased credits
- **Beneficiary Support**: Assign retirement credits to specific beneficiaries
- **Balance Tracking**: Monitor carbon credit balances for each user
- **Retirement Records**: Comprehensive logging of all retirement transactions with memos
- **Permissionless Execution**: Anyone can execute due schedules, enabling keeper networks
- **Schedule Management**: Update or cancel existing schedules at any time
- **Contract Pause**: Emergency pause functionality for contract owner
- **Global Statistics**: Track total credits purchased and retired across all users

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: carbon-scheduler
- **Version**: 1.0.0

### Key Parameters

- **Minimum Purchase Interval**: 100 blocks (~10 minutes)
- **Maximum Memo Length**: 256 ASCII characters

### Data Structures

**Schedules Map**
- User-specific schedule configurations
- Tracks active status, purchase amounts, intervals, and execution history
- Supports auto-retirement and beneficiary assignment

**Carbon Balances Map**
- Per-user carbon credit balance tracking
- Updated on purchases and retirements

**Retirement Records Map**
- Immutable retirement history
- Includes amount, block height, beneficiary, and memo

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (optional, for additional tooling)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd carbon-scheduler
```

2. Navigate to the contract directory:
```bash
cd carbon-scheduler_contract
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Schedule

Create a new scheduled purchase plan:

```clarity
;; Create a schedule that purchases 1000 credits every 1000 blocks
;; with automatic retirement enabled
(contract-call? .carbon-scheduler create-schedule
    u1000          ;; purchase-amount
    u1000          ;; interval-blocks
    true           ;; auto-retire
    none)          ;; beneficiary (optional)
```

With a beneficiary:

```clarity
(contract-call? .carbon-scheduler create-schedule
    u5000
    u5000
    true
    (some 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7))
```

### Executing a Schedule

Any user can execute a due schedule:

```clarity
;; Execute schedule ID 1 for a specific user
(contract-call? .carbon-scheduler execute-schedule
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; user
    u1)                                           ;; schedule-id
```

### Manually Retiring Credits

Retire carbon credits manually:

```clarity
(contract-call? .carbon-scheduler retire-credits
    u500                              ;; amount
    none                              ;; beneficiary (optional)
    "Offsetting travel emissions")    ;; memo
```

### Updating a Schedule

Modify an existing schedule:

```clarity
(contract-call? .carbon-scheduler update-schedule
    u1      ;; schedule-id
    true    ;; active
    u2000   ;; purchase-amount
    u2000   ;; interval-blocks
    false   ;; auto-retire
    none)   ;; beneficiary
```

### Canceling a Schedule

Deactivate a schedule:

```clarity
(contract-call? .carbon-scheduler cancel-schedule u1)
```

## Contract Functions Documentation

### Public Functions

#### create-schedule
Creates a new scheduled purchase plan.

**Parameters:**
- `purchase-amount` (uint): Amount of credits to purchase per execution
- `interval-blocks` (uint): Number of blocks between purchases (minimum 100)
- `auto-retire` (bool): Whether to automatically retire credits after purchase
- `beneficiary` (optional principal): Optional beneficiary for retirement

**Returns:** `(response uint uint)` - Schedule ID on success

**Errors:**
- `err-paused` (u108): Contract is paused
- `err-invalid-amount` (u107): Purchase amount must be greater than 0
- `err-invalid-schedule` (u103): Interval below minimum threshold

#### execute-schedule
Executes a scheduled purchase if due.

**Parameters:**
- `user` (principal): User who owns the schedule
- `schedule-id` (uint): ID of the schedule to execute

**Returns:** `(response bool uint)` - True on success

**Errors:**
- `err-paused` (u108): Contract is paused
- `err-not-found` (u101): Schedule does not exist
- `err-unauthorized` (u102): Schedule is not active
- `err-schedule-not-due` (u105): Not enough blocks have passed

#### retire-credits
Manually retires carbon credits.

**Parameters:**
- `amount` (uint): Number of credits to retire
- `beneficiary` (optional principal): Optional beneficiary
- `memo` (string-ascii 256): Description of retirement

**Returns:** `(response uint uint)` - Retirement ID on success

**Errors:**
- `err-paused` (u108): Contract is paused
- `err-invalid-amount` (u107): Amount must be greater than 0
- `err-insufficient-balance` (u104): Insufficient credit balance

#### update-schedule
Updates an existing schedule.

**Parameters:**
- `schedule-id` (uint): Schedule to update
- `active` (bool): Active status
- `purchase-amount` (uint): New purchase amount
- `interval-blocks` (uint): New interval
- `auto-retire` (bool): Auto-retirement setting
- `beneficiary` (optional principal): New beneficiary

**Returns:** `(response bool uint)` - True on success

**Errors:**
- `err-not-found` (u101): Schedule does not exist
- `err-invalid-amount` (u107): Invalid purchase amount
- `err-invalid-schedule` (u103): Invalid interval

#### cancel-schedule
Deactivates a schedule.

**Parameters:**
- `schedule-id` (uint): Schedule to cancel

**Returns:** `(response bool uint)` - True on success

**Errors:**
- `err-not-found` (u101): Schedule does not exist

#### set-contract-paused
Admin function to pause/unpause the contract.

**Parameters:**
- `paused` (bool): Pause status

**Returns:** `(response bool uint)` - True on success

**Errors:**
- `err-owner-only` (u100): Only contract owner can call

### Read-Only Functions

#### get-schedule
Retrieves schedule details.

**Parameters:**
- `user` (principal): Schedule owner
- `schedule-id` (uint): Schedule ID

**Returns:** `(optional {...})` - Schedule data or none

#### is-schedule-due
Checks if a schedule is ready for execution.

**Parameters:**
- `user` (principal): Schedule owner
- `schedule-id` (uint): Schedule ID

**Returns:** `(response bool uint)` - True if due and active

#### get-carbon-balance
Gets a user's carbon credit balance.

**Parameters:**
- `user` (principal): User address

**Returns:** `{balance: uint}` - Balance information

#### get-retirement-record
Retrieves a specific retirement record.

**Parameters:**
- `user` (principal): User address
- `retirement-id` (uint): Retirement ID

**Returns:** `(optional {...})` - Retirement details or none

#### get-retirement-count
Gets total retirement count for a user.

**Parameters:**
- `user` (principal): User address

**Returns:** `{count: uint}` - Retirement count

#### get-contract-stats
Returns global contract statistics.

**Returns:** `(response {...} uint)` - Statistics including total purchases, retirements, and schedule count

#### is-contract-paused
Checks if the contract is paused.

**Returns:** `bool` - Pause status

## Deployment Guide

### Using Clarinet

1. **Configure deployment settings** in `Clarinet.toml`:
```toml
[contracts.carbon-scheduler]
path = 'contracts/carbon-scheduler.clar'
clarity_version = 3
epoch = 'latest'
```

2. **Test in console**:
```bash
clarinet console
```

3. **Deploy to testnet**:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

4. **Deploy to mainnet**:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Manual Deployment

Use the Stacks CLI or Hiro Platform:

```bash
stx deploy_contract carbon-scheduler ./contracts/carbon-scheduler.clar --testnet
```

### Post-Deployment

1. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)
2. Test basic functions (create schedule, check balance)
3. Document the contract principal for user reference
4. Consider setting up keeper bots to execute due schedules

## Security Notes

### Architecture Considerations

- **Permissionless Execution**: The `execute-schedule` function can be called by anyone, enabling keeper networks but requiring users to trust the scheduling logic
- **No Token Integration**: Current implementation simulates credit purchases without actual token transfers - production deployment requires integration with a carbon credit token contract
- **Balance Management**: Credits are tracked internally - ensure proper integration with external token standards for production use

### Best Practices

1. **Test Thoroughly**: Always test schedules on testnet before mainnet deployment
2. **Monitor Schedules**: Regularly check schedule execution and balance updates
3. **Validate Intervals**: Ensure interval-blocks align with desired purchase frequency
4. **Secure Beneficiaries**: Verify beneficiary addresses before setting them
5. **Pause Mechanism**: Contract owner should monitor for anomalies and pause if needed

### Known Limitations

- Credits are currently simulated, not actual token transfers
- No built-in price oracle - purchase amounts are static
- No schedule expiration or maximum purchase limits
- Retirement records are immutable and cannot be modified
- Contract pause affects all users globally

### Audit Recommendations

Before production use:
- Conduct formal security audit
- Integrate with verified carbon credit token contracts
- Implement price oracle for dynamic credit pricing
- Add comprehensive test coverage
- Consider multi-sig for owner functions
- Implement schedule caps and user limits

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-found | Schedule or record not found |
| u102 | err-unauthorized | Schedule is not active or unauthorized access |
| u103 | err-invalid-schedule | Invalid schedule parameters |
| u104 | err-insufficient-balance | Insufficient carbon credit balance |
| u105 | err-schedule-not-due | Schedule interval has not elapsed |
| u106 | err-already-exists | Resource already exists |
| u107 | err-invalid-amount | Amount must be greater than zero |
| u108 | err-paused | Contract is currently paused |

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All functions include comprehensive comments
- Tests are added for new features
- Documentation is updated accordingly

## License

Please refer to the LICENSE file in the repository.

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

**Disclaimer**: This smart contract is provided as-is. Users should conduct their own security reviews and testing before using in production environments. The current implementation simulates carbon credit purchases and should be integrated with verified token contracts for real-world usage.
