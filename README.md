# 🔄 ROSCA DAO - Rotating Savings & Credit Association

> 💰 A decentralized group savings smart contract where members contribute funds and take turns receiving payouts

## 🌟 What is ROSCA?

A **Rotating Savings and Credit Association (ROSCA)** is a traditional financial cooperative where:
- 👥 Group members contribute a fixed amount regularly  
- 🎯 Each round, one member receives the total pot
- 🔄 The process rotates until everyone has received their turn
- 🤝 Built on trust and community participation

## ⚡ Features

- 🏗️ **Initialize ROSCA groups** with custom parameters
- 👋 **Join existing groups** by contributing STX
- 💸 **Automatic payout rotation** based on blockchain timing
- 🛡️ **Fair turn management** - everyone gets their payout
- 🔒 **Emergency controls** for contract owner
- 📊 **Transparent tracking** of all contributions and payouts

## 🚀 Quick Start

### Deploy the Contract
```bash
clarinet deploy
```

### Initialize a ROSCA Group
```clarity
(contract-call? .rosca-dao initialize-rosca u1000000 u10 u144)
```
*Creates a group requiring 1 STX contribution, max 10 members, 144 blocks per round*

### Join the ROSCA
```clarity
(contract-call? .rosca-dao join-rosca)
```
*Automatically contributes the required STX and assigns you a position*

### Contribute Each Round
```clarity
(contract-call? .rosca-dao contribute-round)
```
*Make your regular contribution for the current round*

### Claim Your Payout
```clarity
(contract-call? .rosca-dao claim-payout)
```
*Claim the full pot when it's your turn!*

## 📋 Contract Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `initialize-rosca` | 🎬 Start a new ROSCA group | `contribution`, `max-members`, `round-duration` |
| `join-rosca` | 🎯 Join an active ROSCA | None |
| `contribute-round` | 💰 Make your round contribution | None |
| `claim-payout` | 🎉 Claim when it's your turn | None |
| `advance-round` | ⏰ Progress to next round | None |
| `get-rosca-info` | 📊 View ROSCA status | None |
| `get-member-info` | 👤 View member details | `member-principal` |

## 🔧 Configuration

- **Contribution Amount**: Fixed STX amount each member contributes
- **Max Members**: Maximum participants in the group  
- **Round Duration**: Blocks between payout rounds (default: 144 ≈ 24 hours)

## 🎮 Example Workflow

1. **👑 Owner** initializes ROSCA for 5 STX, 4 members max
2. **🏃‍♀️ Alice** joins (contributes 5 STX, gets position #1)
3. **🏃‍♂️ Bob** joins (contributes 5 STX, gets position #2)  
4. **👩‍💼 Carol** joins (contributes 5 STX, gets position #3)
5. **🧑‍💻 Dave** joins (contributes 5 STX, gets position #4)
6. **Round 1**: Alice claims 20 STX payout 🎊
7. **Round 2**: Everyone contributes again, Bob claims 20 STX
8. **...continues until everyone has received their turn**

## ⚠️ Important Notes

- 🔐 Only contract owner can initialize and emergency withdraw
- 🎲 Payout order is determined by join sequence
- ⏰ Rounds advance automatically based on block height
- 💎 Members can only receive payout once per cycle
- 🚫 Cannot join if group is full or inactive

## 🏗️ Development

Built with [Clarinet](https://github.com/hirosystems/clarinet) for the Stacks blockchain.

### Run Tests
```bash
clarinet test
```

### Check Contract
```bash
clarinet check
```

## 📜 License

MIT License - Build amazing financial cooperatives! 🚀

---
*Made with ❤️ for decentralized finance and community empowerment*
