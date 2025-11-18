
A blockchain-based system that rewards farmers with cryptocurrency tokens for verified soil health improvements and sustainable farming practices.

## Overview

This smart contract manages a carbon farming incentive program where farmers can:
- Register their farmland with location and size details
- Submit soil health improvement reports
- Receive token rewards based on verified carbon sequestration metrics
- Track their farming activities and accumulated rewards
- Withdraw earned tokens

## Core Features

### Farmer Registration
Farmers register their land parcels with geographic coordinates, farm size in hectares, and initial soil health baseline measurements.

### Soil Health Reporting
Farmers submit regular reports containing:
- Organic carbon percentage improvements
- Carbon sequestration estimates (in metric tons)
- Farming practice changes
- Supporting documentation references

### Verification System
Authorized verifiers review farmer submissions and approve or reject reports based on evidence quality and measurement accuracy.

### Token Rewards
The system calculates rewards based on:
- Carbon sequestration amount (tons CO2 equivalent)
- Farm size multipliers
- Consecutive reporting bonuses
- Quality of improvement metrics

### Reward Distribution
Farmers can withdraw accumulated rewards once verified reports are approved. The contract maintains transparent tracking of all reward distributions.

## Contract Data Structures

- **Farmers Map**: Stores farmer registration data, farm details, baseline metrics, and reward balances
- **Reports Map**: Tracks all submitted soil health reports with verification status
- **Verifiers Map**: Maintains list of authorized verifiers and their activity
- **Global Stats**: Aggregates total carbon sequestered, rewards distributed, and active participants

## Token Economics

Rewards are calculated using a base rate multiplied by carbon sequestration amounts, with bonuses for consistent participation and significant improvements.

## Security

- Only registered farmers can submit reports
- Only authorized verifiers can approve reports
- Contract owner controls verifier authorization
- Withdrawal limits prevent fund drainage attacks

## Usage

Farmers begin by registering, then submit regular soil health reports. Verifiers review submissions and approve valid improvements. Farmers accumulate rewards and withdraw tokens as needed.
