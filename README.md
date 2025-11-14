
AlertNet is a decentralized disaster early warning system built on the Stacks blockchain using Clarity smart contracts. The platform enables trusted authorities to publish verified emergency alerts while allowing communities to subscribe to critical disaster notifications in real-time.

## Overview

Natural disasters require rapid, trustworthy information dissemination. AlertNet provides an immutable, transparent system for distributing verified emergency alerts across regions, helping communities prepare for and respond to disasters effectively.

## Core Features

### Alert Management
- Trusted authorities can publish verified disaster alerts with severity levels
- Each alert includes disaster type, affected region, severity, timestamp, and detailed description
- Alerts are stored immutably on-chain for transparency and accountability
- Support for various disaster types: earthquakes, floods, hurricanes, wildfires, tsunamis, and more

### Authority System
- Decentralized governance through multi-signature authorization
- Emergency authorities can be added or removed through consensus
- Reputation tracking for alert accuracy and response times
- Authority status verification to ensure alert authenticity

### Subscription Model
- Users subscribe to specific regions to receive relevant alerts
- Flexible subscription management with regional filtering
- Subscription history tracking for accountability
- Community engagement through response confirmations

### Alert Response Tracking
- Communities can confirm receipt and response to alerts
- Response metrics help authorities assess alert effectiveness
- Historical data for disaster preparedness analysis
- Transparency in emergency communication flow

### Regional Coverage
- Geographic coverage tracking across multiple regions
- Regional alert history for pattern analysis
- Coverage statistics for disaster preparedness planning
- Multi-region alert broadcasting capabilities

## Technical Architecture

The smart contract implements:
- Data structures for alerts, authorities, subscriptions, and responses
- Public functions for alert creation, subscription management, and response tracking
- Read-only functions for querying alert data and statistics
- Error handling for invalid operations and unauthorized access
- Event logging for off-chain monitoring and analytics

## Use Cases

1. **Government Emergency Services** - Rapid dissemination of official disaster warnings
2. **Humanitarian Organizations** - Coordinated relief efforts based on verified alerts
3. **Insurance Companies** - Real-time disaster data for claims processing
4. **News Media** - Verified emergency information for public reporting
5. **Community Groups** - Local disaster preparedness and response coordination

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for contract deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd alert-net

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy locally
clarinet integrate
```

### Contract Deployment

Deploy the disaster-oracle contract to your preferred Stacks network:

```bash
# Deploy to devnet for testing
clarinet deployment generate --devnet

# Apply deployment plan
clarinet deployment apply
```

## Contract Functions

### Public Functions
- `initialize-contract` - Set up contract with initial administrator
- `add-authority` - Register new trusted alert authority
- `remove-authority` - Revoke authority privileges
- `publish-alert` - Create new disaster alert
- `subscribe-to-region` - Enable regional alert notifications
- `unsubscribe-from-region` - Disable regional notifications
- `confirm-alert-response` - Acknowledge alert receipt
- `update-alert-status` - Modify existing alert status
- `update-authority-reputation` - Adjust authority credibility score

### Read-Only Functions
- `get-alert` - Retrieve specific alert details
- `get-authority-info` - Check authority credentials
- `get-subscription-status` - Verify user subscription
- `get-regional-alerts` - List alerts by region
- `get-authority-alert-count` - Track authority activity
- `get-regional-coverage` - Analyze geographic coverage
- `is-authority-active` - Verify authority status
- `get-alert-response-count` - Measure community engagement

## Data Structures

### Alert
- Alert ID (unique identifier)
- Authority (publisher principal)
- Disaster type (category)
- Region code (geographic area)
- Severity level (1-5 scale)
- Timestamp (block height)
- Description (alert details)
- Status (active/resolved)
- Response count (engagement metric)

### Authority
- Principal address
- Registration timestamp
- Active status
- Reputation score
- Total alerts published

### Subscription
- User principal
- Region code
- Subscription timestamp
- Active status

## Security Considerations

- Only registered authorities can publish alerts
- Multi-signature requirements for authority management
- Immutable alert history prevents tampering
- Rate limiting on alert publication to prevent spam
- Reputation system encourages accurate reporting

## Future Enhancements

- Integration with IoT sensors for automated alerts
- Machine learning for alert verification
- Multi-language support for global reach
- Mobile application for instant notifications
- Integration with traditional emergency broadcast systems

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.

---

Built with Clarity on Stacks blockchain for a safer, more prepared world.
