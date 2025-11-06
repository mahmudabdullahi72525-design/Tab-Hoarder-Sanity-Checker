# Tab-Hoarder-Sanity-Checker

> Estimates when 143 open tabs become a lifestyle choice.

## Overview

Tab-Hoarder-Sanity-Checker is a blockchain-based system built on the Stacks network using Clarity smart contracts. This project aims to quantify and track the cognitive burden of excessive browser tab usage through two core metrics: focus fragmentation and read-later article accumulation.

## Problem Statement

Modern knowledge workers suffer from information overload manifested through excessive browser tabs. This system provides transparency and accountability by:

- **Quantifying cognitive damage** per additional tab through measurable metrics
- **Tracking articles** perpetually saved for "later" that never get read
- **Creating transparency** around digital hoarding behaviors

## Smart Contracts

### 1. focus-fragmentation-metric

This contract quantifies the cognitive impact of tab proliferation by:

- Recording tab counts per user over time
- Calculating fragmentation scores based on open tabs
- Tracking historical data for trend analysis
- Providing metrics for attention span degradation

**Key Features:**
- User tab count registration and updates
- Fragmentation score calculation algorithms
- Historical tracking with timestamps
- Statistical aggregation across users

### 2. read-later-blackhole

This contract tracks the lifecycle of articles saved for later reading by:

- Logging articles marked as "read later"
- Monitoring actual read completion rates
- Calculating decay rates for saved content
- Identifying perpetual procrastination patterns

**Key Features:**
- Article bookmark registration with metadata
- Read status tracking and verification
- Time-based decay calculations
- User reading habit analytics

## Technical Architecture

**Blockchain:** Stacks  
**Smart Contract Language:** Clarity  
**Development Tool:** Clarinet  

The contracts are designed to be:
- **Self-contained:** No cross-contract dependencies or trait usage
- **Transparent:** All data stored on-chain for full auditability
- **Simple:** Clean implementation focused on core functionality
- **Efficient:** Optimized for gas costs and storage

## Use Cases

1. **Personal Awareness**: Individual users track their tab management habits
2. **Productivity Research**: Aggregate anonymous data for cognitive load studies
3. **Browser Extension Integration**: Third-party tools can read contract data
4. **Gamification**: Create challenges and achievements around tab management

## Getting Started

### Prerequisites

- Clarinet installed ([installation guide](https://docs.hiro.so/clarinet))
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd Tab-Hoarder-Sanity-Checker
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Project Structure

```
Tab-Hoarder-Sanity-Checker/
├── contracts/
│   ├── focus-fragmentation-metric.clar
│   └── read-later-blackhole.clar
├── tests/
│   ├── focus-fragmentation-metric_test.ts
│   └── read-later-blackhole_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Interactions

### focus-fragmentation-metric

```clarity
;; Register tab count
(register-tabs (tab-count uint))

;; Get user's fragmentation score
(get-fragmentation-score (user principal))

;; Update tab count
(update-tab-count (new-count uint))
```

### read-later-blackhole

```clarity
;; Save article for later
(save-article (url (string-ascii 256)) (title (string-utf8 100)))

;; Mark article as read
(mark-as-read (article-id uint))

;; Get read rate statistics
(get-read-rate (user principal))
```

## Contributing

This is an experimental project exploring the intersection of behavioral psychology and blockchain technology. Contributions welcome!

## License

MIT

## Acknowledgments

Built for those who believe 143 tabs is merely a warm-up.

---

*"The first step to recovery is admitting you have a problem. The second step is putting it on a blockchain."*
