# Leftovers Tupperware Science Experiment

Documents the lifecycle from 'I'll eat this tomorrow' to biohazard.

## Overview

This smart contract system tracks and analyzes the complex lifecycle of forgotten leftovers in your refrigerator. Using blockchain technology, we provide immutable proof of your good intentions and the inevitable decay that follows.

## Architecture

The system consists of two interconnected smart contracts:

### 1. Fridge Placement Visibility Correlation

Proves back shelf items enter witness protection. This contract tracks the correlation between where items are placed in the fridge and their likelihood of being forgotten forever.

**Key Features:**
- Records placement zones (front, middle, back shelf)
- Tracks visibility scores based on location
- Monitors days since last viewed
- Calculates probability of rediscovery
- Maintains historical placement data

### 2. Tupperware Disposal Guilt Calculator

Measures shame of throwing away container with food. This contract quantifies the emotional and environmental cost of disposing of both the food and its container.

**Key Features:**
- Tracks container value and emotional attachment
- Measures food freshness deterioration
- Calculates guilt metrics based on waste
- Records disposal decisions and their consequences
- Provides guilt score analytics

## Smart Contract Design

Both contracts are built using Clarity, Stacks' native smart contract language. The implementation focuses on:

- **Data Integrity**: Immutable records of fridge placements and disposal decisions
- **Transparency**: All actions are recorded on-chain for accountability
- **Simplicity**: Clean, maintainable code without unnecessary complexity
- **Efficiency**: Gas-optimized operations for cost-effective usage

## Technical Stack

- **Language**: Clarity
- **Development Tool**: Clarinet
- **Blockchain**: Stacks
- **Testing Framework**: Clarinet Testing Suite

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- A sense of humor about your fridge habits

### Installation

```bash
git clone <repository-url>
cd Leftovers-Tupperware-Science-Experiment
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Contract Deployment

```bash
clarinet deploy
```

## Usage Examples

### Recording a Leftover Placement

Track when you place that "definitely going to eat this" container on the back shelf.

### Calculating Disposal Guilt

Before throwing away that month-old pasta, calculate exactly how guilty you should feel.

## Development Branches

- **main**: Production-ready code with documentation
- **development**: Active development of contracts and features

## Contributing

Contributions are welcome! Please follow the standard fork-and-pull-request workflow.

## License

MIT License - Feel free to track your own fridge mysteries

## Acknowledgments

Special thanks to all the forgotten leftovers that inspired this project. You will be remembered (unlike the actual food).

---

*Note: This project is both a functional smart contract system and a humorous take on universal kitchen experiences. May your leftovers find their way to your stomach rather than the trash.*
