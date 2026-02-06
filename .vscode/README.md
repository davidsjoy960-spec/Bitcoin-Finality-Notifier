# ⚡ Bitcoin Finality Notifier

> Track Bitcoin block confirmations and get notified when finality thresholds are reached

## 🎯 Overview

The Bitcoin Finality Notifier is a Clarity smart contract that monitors Bitcoin blocks anchored on the Stacks blockchain and emits events when they reach configurable finality thresholds. Perfect for learning about anchor block polling and confirmation counting.

## ✨ Features

- 📊 Track Bitcoin blocks at specific Stacks heights
- 🔔 Three configurable finality threshold levels (default: 6, 12, 100 confirmations)
- 🎉 Automatic event emission when blocks reach finality
- 📈 Built-in statistics tracking
- 🔐 Owner-controlled monitoring and threshold management
- 🚀 Batch checking for multiple blocks

## 🏗️ Contract Structure

### Core Functions

#### `register-block`
Register a new Bitcoin block for monitoring at a specific Stacks height.

**Parameters:**
- `stacks-height` (uint): The Stacks blockchain height
- `btc-height` (uint): The corresponding Bitcoin block height

**Returns:** `(response bool uint)`

#### `check-and-notify-finality`
Check if a registered block has reached any finality threshold and emit events accordingly.

**Parameters:**
- `stacks-height` (uint): The Stacks height to check

**Returns:** `(response bool uint)`

#### `batch-check-finality`
Check finality status for multiple blocks at once.

**Parameters:**
- `heights` (list 50 uint): List of Stacks heights to check

**Returns:** `(response (list 50 bool) uint)`

### Read-Only Functions

#### `get-finality-threshold`
Get the confirmation count for a specific threshold level (1, 2, or 3).

#### `get-all-thresholds`
Get all three threshold levels at once.

#### `check-finality-status`
Get detailed finality information for a specific block without triggering notifications.

#### `get-tracked-block`
Retrieve tracking data for a specific Stacks height.

#### `get-finality-event`
Get details about a specific finality event by its ID.

#### `get-stats`
View overall contract statistics including total blocks tracked and notifications sent.

### Owner Functions

#### `set-finality-threshold`
Update a finality threshold level (owner only).

**Parameters:**
- `level` (uint): Threshold level (1, 2, or 3)
- `new-threshold` (uint): New confirmation count

#### `toggle-monitoring`
Enable or disable the monitoring system (owner only).

## 🚀 Usage Examples

### Register a Block
```clarity
(contract-call? .wattshare register-block u1000 u850000)
```

### Check Finality
```clarity
(contract-call? .wattshare check-and-notify-finality u1000)
```

### Get Block Status
```clarity
(contract-call? .wattshare check-finality-status u1000)
```

### Update Threshold
```clarity
(contract-call? .wattshare set-finality-threshold u1 u10)
```

### Batch Check Multiple Blocks
```clarity
(contract-call? .wattshare batch-check-finality (list u1000 u1001 u1002))
```

## 📋 Finality Levels

| Level | Default Confirmations | Use Case |
|-------|----------------------|----------|
| 1 | 6 | Standard finality |
| 2 | 12 | Enhanced security |
| 3 | 100 | Deep finality |

## 🔔 Events

The contract emits events for important actions:

### `block-registered`
Emitted when a new block is registered for tracking.

### `finality-reached`
Emitted when a block reaches a finality threshold.

### `threshold-updated`
Emitted when an owner updates a threshold value.

### `monitoring-toggled`
Emitted when monitoring is enabled or disabled.

## 🎓 What You'll Learn

- **Anchor Block Polling**: Understanding how Bitcoin blocks are referenced on Stacks
- **Confirmation Counting**: Calculating Bitcoin confirmations using burnchain height
- **Event Emission**: Triggering notifications based on on-chain conditions
- **State Management**: Tracking multiple blocks and their finality status
- **Data Mapping**: Using Clarity maps for efficient data storage

## 🛠️ Development

### Prerequisites
- Clarinet installed
- Basic understanding of Clarity and Bitcoin

### Setup
```bash
clarinet new bitcoin-finality-notifier
cd bitcoin-finality-notifier/contracts
# Copy wattshare.clar to this directory
```

### Testing
```bash
clarinet check
clarinet test
```

## 📊 Contract Stats

The contract maintains the following statistics:
- Total blocks tracked
- Total finality notifications sent
- Event counter
- Monitoring status

Access them with:
```clarity
(contract-call? .wattshare get-stats)
```

## 🔒 Security Considerations

- Only the contract owner can modify thresholds
- Only the contract owner can toggle monitoring
- Blocks cannot be registered twice at the same height
- All threshold values must be greater than zero

## 📝 License

MIT

## 🤝 Contributing

Contributions are welcome! This is an educational MVP focused on Bitcoin finality tracking.

---

Built with ⚡ for the Stacks ecosystem