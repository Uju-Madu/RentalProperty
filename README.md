
# Decentralized Rental Property Platform

A blockchain-based property rental system with **smart contracts for lease management, payments, maintenance requests, and dispute resolution**. This platform removes intermediaries, ensures transparent agreements, and secures transactions between landlords and tenants.

---

## Key Features

### Profile Management

* **Landlord Profiles**: Store name, contact info, property count, income, ratings, and verification status.
* **Tenant Profiles**: Store name, employment status, income, credit score, rental history, ratings, and verification status.

### Property Listings

* Landlords can **list properties** with address, description, property type, amenities, size, rent, and deposit requirements.
* Properties are marked as **available** or **occupied**.

### Lease Management

* Create **smart lease agreements** between landlord and tenant.
* Tracks rent amount, deposit, lease duration, status, and last payment.
* Automatically marks properties as occupied when a lease is active.

### Rent Payments

* Tenants can pay rent on-chain.
* Records payment details, confirmation status, and late fees.
* Landlord income is updated automatically.

### Maintenance Requests

* Tenants can submit **maintenance requests** with issue type, description, and priority.
* Landlords can **complete requests** with actual costs logged.
* Ensures transparency and accountability in property upkeep.

### Review System

* Tenants and landlords can leave **reviews** with ratings and text.
* Supports reputation building for both property owners and tenants.

---

## Data Structures

* **Properties**: Metadata for rental units (address, type, rent, deposit, availability).
* **Leases**: Active rental agreements between landlords and tenants.
* **Profiles**: Separate maps for landlords and tenants with identity and reputation details.
* **Rent Payments**: Tracks month-by-month payments.
* **Maintenance Requests**: Manages repair issues and status updates.
* **Property Reviews**: Stores reviews and ratings from both sides.

---

## Core Functions

### Profile Functions

* `create-landlord-profile (name contact-info)`
* `create-tenant-profile (name contact-info employment-status monthly-income credit-score)`

### Property Functions

* `list-property (address description property-type bedrooms bathrooms square-feet monthly-rent security-deposit amenities)`
* `get-property (property-id)`

### Lease Functions

* `create-lease (property-id tenant lease-duration-blocks)`
* `get-lease (lease-id)`

### Payment Functions

* `pay-rent (lease-id payment-month amount)`
* `get-rent-payment (lease-id payment-month)`

### Maintenance Functions

* `submit-maintenance-request (property-id issue-type description priority)`
* `complete-maintenance (maintenance-id actual-cost)`
* `get-maintenance-request (maintenance-id)`

### Review Functions

* `leave-property-review (property-id rating review-text review-type)`
* `get-property-review (property-id reviewer)`

### Profile Queries

* `get-landlord-profile (landlord)`
* `get-tenant-profile (tenant)`

---

## Error Codes

* `u800` – Unauthorized access
* `u801` – Property not found
* `u802` – Lease not found
* `u803` – Insufficient deposit or payment
* `u804` – Property already occupied
* `u805` – Lease already active
* `u806` – Invalid input
* `u807` – Payment overdue

---

## Usage Flow

1. **Landlord** creates a profile and lists a property.
2. **Tenant** creates a profile and applies for a lease.
3. **Landlord** creates a lease with the tenant.
4. **Tenant** pays rent on-chain.
5. **Maintenance requests** can be submitted and resolved during the lease.
6. Both **tenants and landlords leave reviews** after the lease ends.

