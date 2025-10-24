# Vacation Fund Timer Smart Contract

A robust Clarity smart contract for the Stacks blockchain that enables users to create and manage vacation savings funds with time-based withdrawal restrictions.

## Overview

The Vacation Fund Timer contract allows users to:
- Create dedicated vacation savings funds with target amounts and vacation dates
- Make multiple contributions to their fund
- Track savings progress and time remaining until vacation
- Withdraw funds only after the specified vacation date arrives
- Maintain a complete contribution history

## Features

✅ **Fund Management** - Create and manage multiple vacation funds with custom targets and dates  
✅ **Contribution Tracking** - Record all contributions with timestamps for complete audit trail  
✅ **Time-Based Withdrawals** - Enforce withdrawal restrictions until vacation date is reached  
✅ **Progress Monitoring** - Calculate savings progress as a percentage of target amount  
✅ **Flexible Updates** - Modify vacation dates as plans change  
✅ **Safe Arithmetic** - Overflow protection and comprehensive validation  
✅ **Error Handling** - Descriptive error codes for all edge cases  

## Contract Functions

### Read-Only Functions

#### `get-fund-details (user: principal)`
Returns complete fund information for a user including balance, target amount, vacation date, and statistics.

**Returns:** `(optional fund-data)` or error

#### `get-time-remaining (user: principal)`
Calculates remaining blocks until vacation date.

**Returns:** `(ok uint)` - blocks remaining, or `(err u404)` if fund not found

#### `get-progress (user: principal)`
Calculates savings progress as a percentage (0-100).

**Returns:** `(ok uint)` - percentage, or error if fund not found

#### `get-contribution-count (user: principal)`
Returns total number of contributions made to the fund.

**Returns:** `(ok uint)` - contribution count

#### `get-contribution (user: principal) (index: uint)`
Retrieves a specific contribution by index.

**Returns:** `(optional contribution-data)` with amount and timestamp

### Public Functions

#### `create-fund (target-amount: uint) (vacation-date: uint)`
Creates a new vacation fund for the caller.

**Parameters:**
- `target-amount` - Target savings amount (minimum 1 microSTX)
- `vacation-date` - Block height when vacation begins

**Returns:** `(ok true)` or error

**Errors:**
- `u405` - Invalid date (must be in future)
- `u400` - Invalid amount (must be ≥ 1)

#### `contribute (amount: uint)`
Adds funds to an existing vacation fund.

**Parameters:**
- `amount` - Contribution amount (minimum 1 microSTX)

**Returns:** `(ok uint)` - new balance, or error

**Errors:**
- `u400` - Invalid amount
- `u404` - Fund not found

#### `withdraw (amount: uint)`
Withdraws specified amount after vacation date.

**Parameters:**
- `amount` - Withdrawal amount (minimum 1 microSTX)

**Returns:** `(ok uint)` - withdrawn amount, or error

**Errors:**
- `u403` - Vacation not ready (date not reached)
- `u402` - Insufficient funds
- `u404` - Fund not found

#### `withdraw-all ()`
Withdraws entire fund balance after vacation date.

**Returns:** `(ok uint)` - total withdrawn amount, or error

**Errors:**
- `u403` - Vacation not ready
- `u402` - No funds available
- `u404` - Fund not found

#### `update-vacation-date (new-date: uint)`
Updates the vacation date for an existing fund.

**Parameters:**
- `new-date` - New block height for vacation (must be in future)

**Returns:** `(ok true)` or error

**Errors:**
- `u405` - Invalid date
- `u404` - Fund not found

#### `delete-fund ()`
Deletes a fund (only allowed when balance is zero).

**Returns:** `(ok true)` or error

**Errors:**
- `u402` - Fund still has balance
- `u404` - Fund not found

## Data Structures

### vacation-funds Map
\`\`\`
{
  user: principal,
  balance: uint,
  target-amount: uint,
  vacation-date: uint,
  created-at: uint,
  last-contribution: uint,
  withdrawal-count: uint
}
\`\`\`

### contribution-history Map
\`\`\`
{
  user: principal,
  index: uint,
  amount: uint,
  timestamp: uint
}
\`\`\`

## Error Codes

| Code | Meaning | Description |
|------|---------|-------------|
| u400 | Invalid Amount | Amount is below minimum or exceeds maximum |
| u401 | Unauthorized | Caller not authorized for operation |
| u402 | Insufficient Funds | Balance too low for withdrawal or fund not empty |
| u403 | Vacation Not Ready | Vacation date not reached yet |
| u404 | Fund Not Found | No fund exists for user |
| u405 | Invalid Date | Date is in past or invalid |

## Usage Example

```clarity
;; Create a vacation fund targeting 1,000,000 microSTX
;; Vacation date set to block 150,000
(contract-call? .vacation-fund-timer create-fund u1000000 u150000)

;; Contribute 100,000 microSTX
(contract-call? .vacation-fund-timer contribute u100000)

;; Check progress
(contract-call? .vacation-fund-timer get-progress tx-sender)

;; Check time remaining
(contract-call? .vacation-fund-timer get-time-remaining tx-sender)

;; After vacation date, withdraw all funds
(contract-call? .vacation-fund-timer withdraw-all)
