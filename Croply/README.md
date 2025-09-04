# Croply Smart Contract

A Clarity smart contract for managing seasonal farming cycles with crop yields on the Stacks blockchain. This contract allows farmers to participate in seasonal growing cycles by planting seeds, tracking harvests, and managing farm operations in a decentralized manner.

## Overview

Croply implements a seasonal farming system where:
- A farm owner manages growing seasons with defined durations
- Farmers can plant seeds during active growing seasons
- Crop yields are tracked per farmer and season
- Historical data is preserved for all farming activities

## Features

### Core Functionality
- **Seasonal Management**: Start and end growing seasons with customizable durations
- **Seed Planting**: Plant seeds during active growing seasons
- **Crop Management**: Uproot crops before harvest if needed
- **Yield Tracking**: Track individual and total yields per season
- **Batch Operations**: Plant multiple seed types efficiently

### Data Tracking
- Season statistics (planting height, harvest height, total yield)
- Individual farmer participation and harvest totals
- Growing period customization
- Real-time season status monitoring

## Contract Structure

### Constants

#### Error Codes
- `ERR-NOT-FARMER` (100): Unauthorized access (not farm owner)
- `ERR-INVALID-SEASON` (101): Season doesn't exist
- `ERR-SEASON-NOT-GROWING` (102): Season is not currently active
- `ERR-INSUFFICIENT-SEEDS` (103): Invalid seed amount
- `ERR-CROP-NOT-FOUND` (104): No crop found for farmer
- `ERR-INVALID-YIELD` (105): Invalid yield amount
- `ERR-SEASON-ALREADY-PLANTED` (106): Season already exists
- `ERR-INVALID-GROWING-TIME` (107): Invalid growing period

#### Farm Owner
- `FARM-OWNER`: The principal who deployed the contract (has admin privileges)

### Data Variables
- `current-season`: Tracks the active season number
- `growing-period`: Default growing duration (144 blocks ≈ 24 hours)

### Data Maps

#### Seasons Map
```clarity
seasons: uint -> {
  planting-height: uint,    // Block when planting started
  harvest-height: uint,     // Block when harvest ends
  total-yield: uint,        // Total seeds planted in season
  is-growing: bool,         // Whether season is active
  farmers-count: uint       // Number of participating farmers
}
```

#### Farmer Crops Map
```clarity
farmer-crops: {season: uint, farmer: principal} -> {
  seed-amount: uint,        // Amount of seeds planted
  planted-at: uint,         // Block height when planted
  is-growing: bool          // Whether crop is still growing
}
```

#### Farmer Harvest Totals Map
```clarity
farmer-season-harvests: {season: uint, farmer: principal} -> uint
```

## Public Functions

### Administrative Functions (Farm Owner Only)

#### `start-season`
```clarity
(start-season (season uint) (duration uint)) -> (response uint uint)
```
Starts a new growing season with specified duration.

**Parameters:**
- `season`: Unique season identifier
- `duration`: Growing period in blocks

**Returns:** Season number on success

#### `end-season`
```clarity
(end-season) -> (response uint uint)
```
Ends the current growing season.

**Returns:** Current season number on success

#### `set-growing-period`
```clarity
(set-growing-period (new-period uint)) -> (response uint uint)
```
Updates the default growing period.

**Parameters:**
- `new-period`: New default duration in blocks

#### `initialize-farm`
```clarity
(initialize-farm) -> (response uint uint)
```
Initializes the farm with the first season. Can only be called once.

### Farmer Functions

#### `plant-seeds`
```clarity
(plant-seeds (seed-amount uint)) -> (response uint uint)
```
Plants seeds in the current growing season.

**Parameters:**
- `seed-amount`: Number of seeds to plant (must be > 0)

**Returns:** Amount of seeds planted on success

#### `uproot-crops`
```clarity
(uproot-crops) -> (response uint uint)
```
Removes planted crops from the current season.

**Returns:** Amount of seeds uprooted on success

#### `batch-plant-seeds`
```clarity
(batch-plant-seeds (seed-amounts (list 100 uint))) -> (response uint uint)
```
Plants multiple seed types in a single transaction.

**Parameters:**
- `seed-amounts`: List of seed amounts to plant

**Returns:** Total seeds planted on success

## Read-Only Functions

### Season Information

#### `get-current-season`
```clarity
(get-current-season) -> uint
```
Returns the current active season number.

#### `get-season-info`
```clarity
(get-season-info (season uint)) -> (optional {...})
```
Returns detailed information about a specific season.

#### `get-season-stats`
```clarity
(get-season-stats (season uint)) -> (response {...} uint)
```
Returns comprehensive statistics for a season including blocks until harvest.

#### `is-season-growing`
```clarity
(is-season-growing (season uint)) -> bool
```
Checks if a season is currently in its growing period.

### Farmer Information

#### `get-farmer-crop`
```clarity
(get-farmer-crop (season uint) (farmer principal)) -> (optional {...})
```
Returns crop information for a specific farmer in a season.

#### `get-farmer-harvest-total`
```clarity
(get-farmer-harvest-total (season uint) (farmer principal)) -> uint
```
Returns total harvest amount for a farmer in a season.

#### `has-farmer-planted`
```clarity
(has-farmer-planted (season uint) (farmer principal)) -> bool
```
Checks if a farmer has participated in a specific season.

### Configuration

#### `get-growing-period`
```clarity
(get-growing-period) -> uint
```
Returns the current default growing period in blocks.

## Usage Examples

### Starting a Farm
```clarity
;; Initialize the farm (farm owner only)
(contract-call? .cryptoharvest initialize-farm)

;; Start a new season with custom duration
(contract-call? .cryptoharvest start-season u2 u288) ;; 2-day season
```

### Farming Operations
```clarity
;; Plant seeds in current season
(contract-call? .cryptoharvest plant-seeds u100)

;; Batch plant different seed types
(contract-call? .cryptoharvest batch-plant-seeds (list u50 u30 u20))

;; Uproot crops if needed
(contract-call? .cryptoharvest uproot-crops)
```

### Checking Information
```clarity
;; Get current season
(contract-call? .cryptoharvest get-current-season)

;; Check season statistics
(contract-call? .cryptoharvest get-season-stats u1)

;; Check your crops
(contract-call? .cryptoharvest get-farmer-crop u1 tx-sender)
```

## Block Time Considerations

- Stacks blocks are generated approximately every 10 minutes
- Default growing period: 144 blocks ≈ 24 hours
- Plan season durations accordingly for your farming cycles

## Security Features

1. **Owner Privileges**: Only the farm owner can start/end seasons and modify settings
2. **Input Validation**: All functions validate inputs and season states
3. **State Consistency**: Prevents invalid operations like planting in inactive seasons
4. **Data Integrity**: Maintains accurate yield tracking and farmer participation counts

## Deployment

Deploy this contract to the Stacks blockchain using Clarinet or your preferred deployment tool. The deploying address becomes the farm owner with administrative privileges.

## License

This smart contract is provided as-is for educational and development purposes. Please review and test thoroughly before any production use.

## Contributing

Feel free to submit issues and feature requests. This contract can be extended with additional features like:
- Token rewards for farmers
- NFT certificates for participation
- Weather conditions affecting yields
- Trading mechanisms for harvested crops