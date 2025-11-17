
## Overview

FixDAO is a blockchain-based building maintenance scheduler that creates verified, immutable job records on the Stacks blockchain. The platform enables property managers, maintenance workers, and building owners to coordinate maintenance tasks with full transparency and accountability.

## Core Features

### Job Management
- Create maintenance jobs with detailed specifications
- Assign jobs to verified maintenance workers
- Track job status from submission through completion
- Store verification records on-chain

### Worker Registration
- Register maintenance workers with credentials
- Track worker performance and completion history
- Maintain worker reputation scores
- Enable worker status management

### Building Registry
- Register buildings with unique identifiers
- Link maintenance jobs to specific buildings
- Track maintenance history per building
- Monitor building compliance status

### Verification System
- Record job completion with verification data
- Enable multi-party verification (owner, worker, inspector)
- Store evidence hashes for off-chain data
- Create immutable audit trails

## Smart Contract Architecture

The FixDAO contract implements:
- Job lifecycle management (created → assigned → in-progress → completed → verified)
- Worker reputation system
- Building maintenance records
- Payment escrow and release mechanism
- Dispute resolution tracking

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone <repository-url>
cd fixdao
npm install
```

### Running Checks

```bash
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Contract Functions

### Public Functions
- `register-worker` - Register as a maintenance worker
- `register-building` - Register a building for maintenance tracking
- `create-maintenance-job` - Create a new maintenance job
- `assign-job-to-worker` - Assign a job to a registered worker
- `start-job` - Worker marks job as in progress
- `complete-job` - Worker marks job as complete
- `verify-job` - Building owner verifies completed job
- `update-worker-status` - Update worker availability status
- `submit-dispute` - Submit a dispute for resolution

### Read-Only Functions
- `get-job-details` - Retrieve job information
- `get-worker-info` - Get worker details and stats
- `get-building-info` - Fetch building information
- `get-worker-jobs` - List jobs for a specific worker
- `get-building-jobs` - List jobs for a specific building
- `calculate-worker-rating` - Calculate worker reputation score

## Data Structures

### Job Record
- Job ID (unique identifier)
- Building ID reference
- Job description and priority
- Assigned worker
- Status tracking
- Payment amount
- Timestamps (created, started, completed, verified)
- Verification data hash

### Worker Profile
- Worker principal
- Registration timestamp
- Total jobs completed
- Active status
- Reputation score
- Specialization tags

### Building Profile
- Building ID
- Owner principal
- Address/location hash
- Registration date
- Total maintenance jobs
- Active job count

## Usage Examples

### Registering a Worker
```clarity
(contract-call? .fixdao-maintenance register-worker)
```

### Creating a Maintenance Job
```clarity
(contract-call? .fixdao-maintenance create-maintenance-job 
    u1 
    "HVAC system annual inspection" 
    u2 
    u50000000)
```

### Verifying Completed Job
```clarity
(contract-call? .fixdao-maintenance verify-job 
    u1 
    0x1234567890abcdef)
```

## Security Considerations

- Only building owners can create jobs for their buildings
- Workers cannot assign jobs to themselves
- Job verification requires owner authorization
- Payment release contingent on verification
- All state changes emit events for transparency

## Development Roadmap

- [x] Core contract implementation
- [x] Job lifecycle management
- [x] Worker registry
- [x] Building registry
- [ ] Multi-signature verification
- [ ] Dispute resolution mechanism
- [ ] Integration with payment systems
- [ ] Mobile application interface
- [ ] Inspector third-party verification

## Contributing

Contributions are welcome. Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License - See LICENSE file for details

## Contact

For questions or support, please open an issue in the repository.
