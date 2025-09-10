# StratoChain - Decentralized Aerial Trading Fleet Protocol

## Overview

StratoChain is a sophisticated smart contract system built on the Stacks blockchain that manages succession protocols and resource allocation for decentralized aerial trading fleets. The protocol enables secure fleet management, heir designation, and automated succession execution in a trustless environment.

## Features

### Core Functionality
- **Fleet Management**: Launch and manage aerial trading fleets with designated co-pilots
- **Succession Protocol**: Automated inheritance system with configurable parameters
- **Resource Allocation**: Track and manage cargo freight with type validation
- **Route Monitoring**: Landing reports and trade route duration tracking
- **Access Control**: Role-based permissions for pilots and co-pilots

### Security Features
- Comprehensive input validation and sanitization
- Prevention of self-assignment attacks
- Time-based succession triggers
- Cargo type and freight ratio validation
- Protocol state management

## Smart Contract Architecture

### Data Structures

#### Fleet Registry (`stratochain-fleets`)
```clarity
{
    flying: bool,              // Fleet operational status
    co-pilot: principal,       // Designated co-pilot address
    last-protocol-update: uint, // Last update block height
    protocol-launched: bool,   // Succession protocol status
    total-freight: uint        // Total allocated freight
}
```

#### Heir Registry (`stratochain-heirs`)
```clarity
{
    cargo-freight: uint,           // Allocated freight amount
    cargo-type: string-ascii,      // Type of cargo assigned
    flight-log: optional string   // Optional flight log entry
}
```

#### Pilot Records (`stratochain-pilot-records`)
```clarity
{
    last-landing-time: uint,  // Block height of last landing
    trade-route: uint         // Route duration in seconds
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-ACCESS-DENIED | Unauthorized access attempt |
| 101 | ERR-FLEET-ALREADY-AIRBORNE | Fleet already exists and operational |
| 102 | ERR-FLEET-NOT-FOUND | Fleet not found in registry |
| 103 | ERR-INVALID-PILOT | Invalid pilot designation |
| 104 | ERR-PROTOCOL-LAUNCHED | Succession protocol already executed |
| 105 | ERR-INSUFFICIENT-CARGO | Insufficient cargo allocation |
| 106 | ERR-INVALID-ROUTE-DURATION | Route duration outside valid range |
| 107 | ERR-ZERO-FREIGHT | Zero freight not allowed |
| 108 | ERR-INVALID-COPILOT | Invalid co-pilot designation |
| 109 | ERR-INVALID-CARGO-TYPE | Cargo type not supported |
| 110 | ERR-INVALID-FLIGHT-LOG | Flight log validation failed |
| 111 | ERR-INVALID-FREIGHT-RATIO | Freight ratio outside valid bounds |

## Supported Cargo Types

- `LUXURY-GOODS`: High-value luxury items
- `NAVIGATION-TOOLS`: Navigation and positioning equipment
- `TRADE-GOODS`: General trading commodities
- `AVIONICS-TECH`: Aviation technology and equipment
- `CARGO-PODS`: Standardized cargo containers
- `ROUTE-CHARTS`: Navigation charts and route data

## Configuration Constants

- **Freight Ratio**: 1-100 (MIN_FREIGHT_RATIO to MAX_FREIGHT_RATIO)
- **Route Duration**: 30-365 days (MIN_ROUTE_DURATION to MAX_ROUTE_DURATION)
- **Flight Log**: Maximum 256 UTF-8 characters

## Public Functions

### Fleet Operations

#### `launch-fleet`
```clarity
(launch-fleet (co-pilot principal))
```
Creates a new aerial trading fleet with designated co-pilot.

**Parameters:**
- `co-pilot`: Principal address of the designated co-pilot

**Returns:** `(response bool uint)`

**Requirements:**
- Co-pilot cannot be the same as pilot
- Fleet must not already exist

---

#### `ground-fleet`
```clarity
(ground-fleet)
```
Grounds an active fleet, setting flying status to false.

**Returns:** `(response bool uint)`

**Requirements:**
- Fleet must exist
- Succession protocol must not be launched

---

#### `update-co-pilot`
```clarity
(update-co-pilot (new-copilot principal))
```
Updates the designated co-pilot for an existing fleet.

**Parameters:**
- `new-copilot`: Principal address of the new co-pilot

**Returns:** `(response bool uint)`

**Requirements:**
- New co-pilot cannot be the pilot
- Succession protocol must not be launched

### Succession Management

#### `assign-heir`
```clarity
(assign-heir (heir principal) (freight uint) (cargo string-ascii) (log optional string-utf8))
```
Assigns an heir with specific cargo allocation and flight log.

**Parameters:**
- `heir`: Principal address of the designated heir
- `freight`: Cargo freight amount (1-100)
- `cargo`: Cargo type (must be from supported list)
- `log`: Optional flight log entry (max 256 characters)

**Returns:** `(response bool uint)`

**Requirements:**
- Heir cannot be the pilot
- Valid cargo type and freight ratio
- Total freight cannot exceed maximum
- Valid flight log format

---

#### `execute-succession-protocol`
```clarity
(execute-succession-protocol (fleet-pilot principal))
```
Executes the succession protocol for a fleet pilot.

**Parameters:**
- `fleet-pilot`: Principal address of the fleet pilot

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the designated co-pilot
- Fleet must be flying
- Protocol must not be already launched
- Sufficient time must have passed since last landing
- Fleet must have assigned heirs

### Monitoring and Reporting

#### `submit-landing-report`
```clarity
(submit-landing-report (optional-route optional uint))
```
Submits a landing report with optional route duration.

**Parameters:**
- `optional-route`: Optional route duration in seconds

**Returns:** `(response bool uint)`

**Requirements:**
- Route duration must be within valid range (30-365 days)

## Read-Only Functions

### Data Access

#### `get-fleet`
```clarity
(get-fleet (pilot principal))
```
Retrieves fleet information for a given pilot.

#### `get-heir`
```clarity
(get-heir (fleet-pilot principal) (heir principal))
```
Retrieves heir information for a specific fleet and heir combination.

#### `get-pilot-records`
```clarity
(get-pilot-records (pilot principal))
```
Retrieves pilot records including landing times and routes.

#### `is-fleet-flying`
```clarity
(is-fleet-flying (pilot principal))
```
Checks if a fleet is currently operational.

#### `get-valid-cargo-types`
```clarity
(get-valid-cargo-types)
```
Returns the list of supported cargo types.

## Usage Examples

### Launching a Fleet
```clarity
;; Launch a new fleet with co-pilot
(contract-call? .stratochain launch-fleet 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Assigning an Heir
```clarity
;; Assign heir with luxury goods cargo
(contract-call? .stratochain assign-heir 
    'SP3X6QWWETNQZURX0HD4PNG4XDXNRQN2Q92QKT1A9
    u50
    "LUXURY-GOODS"
    (some u"Fleet Alpha - Cargo manifest #001"))
```

### Executing Succession
```clarity
;; Execute succession protocol (called by co-pilot)
(contract-call? .stratochain execute-succession-protocol 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Security Considerations

### Input Validation
- All user inputs are validated and sanitized
- Cargo types are restricted to predefined list
- Freight ratios and route durations have enforced bounds
- Flight logs are length-limited and validated

### Access Control
- Role-based access for pilots and co-pilots
- Prevention of self-assignment attacks
- Time-based succession triggers
- State-based operation restrictions

### Protocol Safety
- Immutable succession once launched
- Fleet status tracking prevents double-operations
- Total freight allocation tracking prevents overflow
- Block height-based timing mechanisms

## Development and Testing

### Prerequisites
- Stacks blockchain node
- Clarity development environment
- Clarinet CLI tool

### Local Development
```bash
# Clone the repository
git clone <repository-url>
cd stratochain

# Install dependencies
clarinet requirements

# Run tests
clarinet test

# Deploy locally
clarinet deploy --testnet
```

### Testing Scenarios
1. Fleet lifecycle management
2. Heir assignment and validation
3. Succession protocol execution
4. Edge cases and error conditions
5. Access control verification

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request
5. Follow code review process
