## Overview

This PR implements two smart contracts that document the lifecycle of forgotten leftovers, from placement to disposal. The system tracks fridge placement patterns and quantifies the emotional cost of food waste.

## Contracts Implemented

### fridge-placement-visibility-correlation.clar

**Purpose**: Tracks correlation between fridge placement zones and forgetting probability

**Key Features**:
- Place items in three zones (front, middle, back) with different visibility scores
- Track days since last viewed with automatic forgotten status after 7 days
- Calculate rediscovery probability based on location and time
- Comprehensive statistics per zone, user, and system-wide
- Danger zone detection for items likely to be forgotten

**Public Functions**:
- `place-item`: Register new leftover with zone placement
- `view-item`: Reset forgetting timer when item is viewed
- `update-days-unviewed`: Simulate time passage and update forgotten status
- `remove-item`: Remove item from tracking (consumed or disposed)
- `calculate-rediscovery-probability`: Calculate likelihood of finding item again

**Data Structures**:
- Item tracking with owner, placement zone, visibility score, age tracking
- Zone statistics showing placement and forgetting patterns
- User statistics for personal habit tracking

### tupperware-disposal-guilt-calculator.clar

**Purpose**: Quantifies shame and environmental impact of disposal decisions

**Key Features**:
- Track containers with purchase value and emotional attachment
- Monitor food freshness deterioration over time
- Calculate comprehensive guilt scores based on multiple factors
- Preview guilt before disposal to aid decision-making
- Categorize guilt severity (minimal to crushing)
- Track environmental impact separately

**Public Functions**:
- `create-container`: Register new container with initial values
- `update-container-status`: Age container and reduce freshness
- `dispose-container`: Record disposal with guilt calculation
- `preview-disposal-guilt`: Calculate guilt without committing disposal

**Guilt Calculation Factors**:
- Base guilt for any disposal (100 points)
- Food waste penalty (up to 5000 points based on freshness)
- Container value penalty (25x purchase value)
- Emotional attachment penalty (5x attachment score)
- Age-related guilt (10 points per day)
- Environmental impact (up to 7500 points)
- Condition reduction (better condition = more guilt)

**Data Structures**:
- Container records with comprehensive tracking fields
- Disposal history with detailed reasoning and outcomes
- User guilt statistics including worst offenses and salvage rate

## Technical Details

**Language**: Clarity smart contract language
**Line Count**: 
- fridge-placement-visibility-correlation.clar: 292 lines
- tupperware-disposal-guilt-calculator.clar: 375 lines
- Total: 667 lines

**Design Principles**:
- No cross-contract calls (standalone contracts)
- No trait usage (self-contained logic)
- Clean error handling with descriptive error codes
- Efficient data structures using maps for scalability
- Read-only functions for gas-free queries
- Private helper functions for code organization

## Testing

Contracts pass `clarinet check` with only standard warnings for unchecked input (expected in Clarity).

## Use Cases

1. **Personal Tracking**: Users monitor their fridge habits and disposal patterns
2. **Guilt Awareness**: Quantified feedback on wastefulness to encourage better habits
3. **Statistical Analysis**: Aggregate data on common forgetting patterns
4. **Environmental Accountability**: Track cumulative waste impact
5. **Decision Support**: Preview guilt scores before disposal to consider alternatives

## Notes

Both contracts use `stacks-block-height` for timestamping, ensuring compatibility with the Stacks blockchain. The guilt calculation algorithm is intentionally comprehensive to provide meaningful feedback while maintaining deterministic on-chain computation.

The humor embedded in the concept serves a serious purpose: making users more conscious of food waste through gamification and guilt quantification.
