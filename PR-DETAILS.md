## Overview

This PR introduces two comprehensive smart contracts to the Tab-Hoarder-Sanity-Checker system, implementing blockchain-based tracking for digital information hoarding behaviors.

## Changes

### New Contracts

#### 1. `focus-fragmentation-metric.clar` (284 lines)

A Clarity smart contract that quantifies cognitive damage caused by excessive browser tab usage.

**Core Features:**
- User registration with initial tab count tracking
- Real-time tab count updates with historical session logging
- Fragmentation score calculation using tiered multipliers
- Global statistics aggregation across all users
- Severity level classification (normal, moderate, high, critical, extreme)
- Peak tab tracking and running averages

**Key Functions:**
- `register-tabs`: Initialize user tracking with first tab count
- `update-tab-count`: Record new tab counts and update metrics
- `get-fragmentation-score`: Retrieve user's current cognitive load score
- `get-global-stats`: View platform-wide tab hoarding statistics
- `get-severity-level`: Determine fragmentation severity category

**Data Structures:**
- `user-data`: Comprehensive user profile with session tracking
- `tab-history`: Historical record of all tab count updates
- `daily-stats`: Time-based aggregations for trend analysis
- `score-leaderboard`: Competitive ranking system

#### 2. `read-later-blackhole.clar` (441 lines)

A Clarity smart contract that tracks the lifecycle of articles saved for later reading, exposing procrastination patterns.

**Core Features:**
- Article bookmark creation with metadata
- Read status tracking and completion timestamps
- Decay level calculation based on time unread
- User achievement system (reader, hoarder, procrastinator)
- Read rate percentage calculation
- Article deletion and cleanup

**Key Functions:**
- `save-article`: Bookmark an article with URL and title
- `mark-as-read`: Complete an article and track time-to-read
- `delete-article`: Remove saved articles
- `update-decay-status`: Refresh staleness calculations
- `get-read-rate`: View user's completion percentage
- `get-achievements`: Check earned badges

**Data Structures:**
- `articles`: Full article metadata with read tracking
- `user-stats`: Reading habit analytics per user
- `article-decay`: Staleness tracking with decay scores
- `achievements`: Gamification badges for user behaviors

### Technical Details

**Architecture:**
- Pure Clarity implementation with no external dependencies
- No trait usage or cross-contract calls
- Optimized for gas efficiency
- Comprehensive error handling with descriptive codes

**Constants:**
- Fragmentation thresholds: 10, 25, 50, 100 tabs
- Decay periods: 1 day, 7 days, 30 days, 90 days (in blocks)
- Achievement thresholds: 10 reads, 50 saves, 30 unread

**Security:**
- Owner verification on article operations
- Input validation on all public functions
- Safe arithmetic with overflow protection
- Principal-based access control

## Testing

Both contracts pass `clarinet check` with 5 warnings (all related to standard input handling patterns).

## Impact

This implementation provides:
- Transparent tracking of digital hoarding behaviors
- Quantifiable metrics for cognitive load research
- Foundation for browser extension integration
- Gamification elements for behavior modification

## Files Changed

```
contracts/focus-fragmentation-metric.clar (new, 284 lines)
contracts/read-later-blackhole.clar (new, 441 lines)
tests/focus-fragmentation-metric.test.ts (new, scaffolded)
tests/read-later-blackhole.test.ts (new, scaffolded)
Clarinet.toml (modified, contract registrations)
```

## Future Enhancements

- Browser extension for automatic tab tracking
- Dashboard visualization for metrics
- Social features and leaderboards
- Export functionality for personal data
- Integration with productivity tools

## Notes

The contracts are intentionally self-contained to maintain simplicity and gas efficiency. All data is stored on-chain for full transparency and auditability.

---

*Built for those who believe 143 tabs is just getting started.*
