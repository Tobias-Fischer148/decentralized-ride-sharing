## Transport Coordination System

### Overview
This PR introduces a peer-to-peer ride-sharing smart contract that eliminates platform fees and connects drivers with passengers directly through blockchain technology.

### Key Features

**User Management**
- Driver and passenger registration with verification requirements
- Background check tracking for enhanced safety
- Emergency contact system for all users
- Vehicle registration and insurance tracking for drivers

**Ride Coordination**
- Ride request creation with pickup/dropoff locations and distance
- Driver acceptance system with eligibility verification
- Multi-stage ride lifecycle (requested → accepted → in-progress → completed)
- Ride cancellation with automatic refunds

**Payment Processing**
- Escrow-based payment system protecting both parties
- Zero platform fees - drivers receive 100% of ride earnings
- Automatic payment release upon ride completion
- Transparent pricing based on distance

**Safety & Ratings**
- Comprehensive background checks for drivers
- Identity verification for all platform participants
- Rating system for drivers based on passenger feedback
- Emergency contact storage for quick access

**Environmental Impact**
- Carbon offset calculation for each ride
- Tracking of environmental impact metrics

### Contract Functions

**Public Functions:**
- `register-user` - Register as driver or passenger
- `verify-user` - Admin verification of user identity
- `complete-background-check` - Admin background check completion
- `register-vehicle` - Driver vehicle registration
- `set-emergency-contact` - Emergency contact setup
- `request-ride` - Passenger ride request with escrow
- `accept-ride` - Driver accepts available ride
- `start-ride` - Begin ride journey
- `complete-ride` - Finish ride and release payment
- `cancel-ride` - Cancel ride with refund
- `rate-ride` - Submit rating after completed ride

**Read-Only Functions:**
- `get-user` - Retrieve user profile
- `get-ride` - Get ride details
- `get-driver-vehicle` - Fetch driver vehicle info
- `get-ride-payment` - Check payment status
- `get-user-rating` - Calculate user average rating
- `get-emergency-contact` - Retrieve emergency contact
- `is-driver-eligible` - Check driver eligibility status

### Technical Details
- **Contract Length:** 411 lines
- **Data Maps:** 6 (users, driver-vehicles, rides, ride-payments, emergency-contacts, ride-ratings)
- **Payment Model:** Escrow-based with STX transfers
- **Security:** Multi-level verification and authorization checks
- **Rating System:** Numerical scale (10-50, representing 1.0-5.0 stars)

### Testing
Run `clarinet check` to verify contract syntax and functionality.

### Benefits
- **For Drivers:** Keep 100% of earnings, flexible scheduling, community reputation
- **For Passengers:** Lower costs, transparent pricing, enhanced safety
- **For Everyone:** Community-governed, decentralized, carbon-conscious transportation