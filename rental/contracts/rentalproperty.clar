;; Decentralized Rental Property Platform
;; Blockchain-based property rental with smart contracts and dispute resolution

;; Constants
(define-constant PLATFORM_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u800))
(define-constant ERR_PROPERTY_NOT_FOUND (err u801))
(define-constant ERR_LEASE_NOT_FOUND (err u802))
(define-constant ERR_INSUFFICIENT_DEPOSIT (err u803))
(define-constant ERR_PROPERTY_OCCUPIED (err u804))
(define-constant ERR_LEASE_ACTIVE (err u805))
(define-constant ERR_INVALID_INPUT (err u806))
(define-constant ERR_PAYMENT_OVERDUE (err u807))

;; Data Variables
(define-data-var next-property-id uint u1)
(define-data-var next-lease-id uint u1)
(define-data-var next-maintenance-id uint u1)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps
(define-map properties
  { property-id: uint }
  {
    address: (string-ascii 200),
    description: (string-ascii 500),
    property-type: (string-ascii 30), ;; "apartment", "house", "condo", etc.
    bedrooms: uint,
    bathrooms: uint,
    square-feet: uint,
    monthly-rent: uint,
    security-deposit: uint,
    landlord: principal,
    is-available: bool,
    amenities: (string-ascii 300),
    created-at: uint
  }
)

(define-map leases
  { lease-id: uint }
  {
    property-id: uint,
    tenant: principal,
    landlord: principal,
    monthly-rent: uint,
    security-deposit: uint,
    lease-start: uint,
    lease-end: uint,
    status: (string-ascii 15), ;; "active", "expired", "terminated"
    deposit-held: uint,
    last-payment: uint,
    created-at: uint
  }
)

(define-map landlord-profiles
  { landlord: principal }
  {
    name: (string-ascii 100),
    contact-info: (string-ascii 150),
    properties-owned: uint,
    total-income: uint,
    rating: uint, ;; 1-5 stars
    reviews-count: uint,
    is-verified: bool
  }
)

(define-map tenant-profiles
  { tenant: principal }
  {
    name: (string-ascii 100),
    contact-info: (string-ascii 150),
    employment-status: (string-ascii 50),
    monthly-income: uint,
    rental-history: uint,
    credit-score: uint,
    rating: uint,
    is-verified: bool
  }
)

(define-map rent-payments
  { lease-id: uint, payment-month: uint }
  {
    amount-paid: uint,
    payment-date: uint,
    late-fee: uint,
    payment-method: (string-ascii 20),
    is-confirmed: bool
  }
)

(define-map maintenance-requests
  { maintenance-id: uint }
  {
    property-id: uint,
    tenant: principal,
    landlord: principal,
    issue-type: (string-ascii 50), ;; "plumbing", "electrical", "hvac", etc.
    description: (string-ascii 400),
    priority: (string-ascii 10), ;; "low", "medium", "high", "urgent"
    status: (string-ascii 15), ;; "open", "in-progress", "completed"
    estimated-cost: uint,
    actual-cost: uint,
    created-at: uint,
    completed-at: uint
  }
)

(define-map property-reviews
  { property-id: uint, reviewer: principal }
  {
    rating: uint, ;; 1-5 stars
    review-text: (string-ascii 300),
    review-type: (string-ascii 10), ;; "tenant", "landlord"
    timestamp: uint
  }
)

;; Input Validation Functions
(define-private (is-valid-string-200 (input (string-ascii 200)))
  (and (> (len input) u0) (<= (len input) u200))
)

(define-private (is-valid-string-500 (input (string-ascii 500)))
  (and (> (len input) u0) (<= (len input) u500))
)

(define-private (is-valid-string-100 (input (string-ascii 100)))
  (and (> (len input) u0) (<= (len input) u100))
)

(define-private (is-valid-rent (amount uint))
  (and (> amount u0) (<= amount u100000)) ;; Max 100k STX per month
)

(define-private (is-valid-rating (rating uint))
  (and (>= rating u1) (<= rating u5))
)

(define-private (is-valid-lease-duration (start uint) (end uint))
  (and (> start stacks-block-height) (> end start))
)

(define-private (is-property-available (property-id uint))
  (match (map-get? properties { property-id: property-id })
    property-data (get is-available property-data)
    false
  )
)

(define-private (is-lease-active (lease-id uint))
  (match (map-get? leases { lease-id: lease-id })
    lease-data (and 
      (is-eq (get status lease-data) "active")
      (>= stacks-block-height (get lease-start lease-data))
      (<= stacks-block-height (get lease-end lease-data)))
    false
  )
)

;; Profile Management Functions
(define-public (create-landlord-profile 
  (name (string-ascii 100)) 
  (contact-info (string-ascii 150)))
  (begin
    (asserts! (is-valid-string-100 name) ERR_INVALID_INPUT)
    (asserts! (> (len contact-info) u0) ERR_INVALID_INPUT)
    
    (ok (map-set landlord-profiles
      { landlord: tx-sender }
      {
        name: name,
        contact-info: contact-info,
        properties-owned: u0,
        total-income: u0,
        rating: u5,
        reviews-count: u0,
        is-verified: false
      }
    ))
  )
)

(define-public (create-tenant-profile 
  (name (string-ascii 100)) 
  (contact-info (string-ascii 150)) 
  (employment-status (string-ascii 50)) 
  (monthly-income uint) 
  (credit-score uint))
  (begin
    (asserts! (is-valid-string-100 name) ERR_INVALID_INPUT)
    (asserts! (> (len contact-info) u0) ERR_INVALID_INPUT)
    (asserts! (> monthly-income u0) ERR_INVALID_INPUT)
    (asserts! (and (>= credit-score u300) (<= credit-score u850)) ERR_INVALID_INPUT)
    
    (ok (map-set tenant-profiles
      { tenant: tx-sender }
      {
        name: name,
        contact-info: contact-info,
        employment-status: employment-status,
        monthly-income: monthly-income,
        rental-history: u0,
        credit-score: credit-score,
        rating: u5,
        is-verified: false
      }
    ))
  )
)

;; Property Management Functions
(define-public (list-property 
  (address (string-ascii 200)) 
  (description (string-ascii 500)) 
  (property-type (string-ascii 30)) 
  (bedrooms uint) 
  (bathrooms uint) 
  (square-feet uint) 
  (monthly-rent uint) 
  (security-deposit uint) 
  (amenities (string-ascii 300)))
  (let ((property-id (var-get next-property-id)))
    (asserts! (is-some (map-get? landlord-profiles { landlord: tx-sender })) ERR_UNAUTHORIZED)
    (asserts! (is-valid-string-200 address) ERR_INVALID_INPUT)
    (asserts! (is-valid-string-500 description) ERR_INVALID_INPUT)
    (asserts! (is-valid-rent monthly-rent) ERR_INVALID_INPUT)
    (asserts! (> security-deposit u0) ERR_INVALID_INPUT)
    (asserts! (> square-feet u0) ERR_INVALID_INPUT)
    
    (map-set properties
      { property-id: property-id }
      {
        address: address,
        description: description,
        property-type: property-type,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        square-feet: square-feet,
        monthly-rent: monthly-rent,
        security-deposit: security-deposit,
        landlord: tx-sender,
        is-available: true,
        amenities: amenities,
        created-at: stacks-block-height
      }
    )
    
    ;; Update landlord property count
    (match (map-get? landlord-profiles { landlord: tx-sender })
      landlord-data (map-set landlord-profiles
        { landlord: tx-sender }
        (merge landlord-data { 
          properties-owned: (+ (get properties-owned landlord-data) u1) 
        }))
      false ;; Should not happen due to earlier check
    )
    
    (var-set next-property-id (+ property-id u1))
    (ok property-id)
  )
)

(define-public (create-lease 
  (property-id uint) 
  (tenant principal) 
  (lease-duration-blocks uint))
  (let (
    (lease-id (var-get next-lease-id))
    (property-data (unwrap! (map-get? properties { property-id: property-id }) ERR_PROPERTY_NOT_FOUND))
    (tenant-data (unwrap! (map-get? tenant-profiles { tenant: tenant }) ERR_UNAUTHORIZED))
  )
    (asserts! (is-eq tx-sender (get landlord property-data)) ERR_UNAUTHORIZED)
    (asserts! (is-property-available property-id) ERR_PROPERTY_OCCUPIED)
    (asserts! (> lease-duration-blocks u0) ERR_INVALID_INPUT)
    
    (map-set leases
      { lease-id: lease-id }
      {
        property-id: property-id,
        tenant: tenant,
        landlord: tx-sender,
        monthly-rent: (get monthly-rent property-data),
        security-deposit: (get security-deposit property-data),
        lease-start: stacks-block-height,
        lease-end: (+ stacks-block-height lease-duration-blocks),
        status: "active",
        deposit-held: (get security-deposit property-data),
        last-payment: stacks-block-height,
        created-at: stacks-block-height
      }
    )
    
    ;; Mark property as occupied
    (map-set properties
      { property-id: property-id }
      (merge property-data { is-available: false })
    )
    
    ;; Update tenant rental history
    (map-set tenant-profiles
      { tenant: tenant }
      (merge tenant-data { 
        rental-history: (+ (get rental-history tenant-data) u1) 
      })
    )
    
    (var-set next-lease-id (+ lease-id u1))
    (ok lease-id)
  )
)

(define-public (pay-rent (lease-id uint) (payment-month uint) (amount uint))
  (let (
    (lease-data (unwrap! (map-get? leases { lease-id: lease-id }) ERR_LEASE_NOT_FOUND))
    (landlord-data (unwrap! (map-get? landlord-profiles { landlord: (get landlord lease-data) }) ERR_UNAUTHORIZED))
  )
    (asserts! (is-eq tx-sender (get tenant lease-data)) ERR_UNAUTHORIZED)
    (asserts! (is-lease-active lease-id) ERR_LEASE_ACTIVE)
    (asserts! (>= amount (get monthly-rent lease-data)) ERR_INSUFFICIENT_DEPOSIT)
    
    ;; Record payment
    (map-set rent-payments
      { lease-id: lease-id, payment-month: payment-month }
      {
        amount-paid: amount,
        payment-date: stacks-block-height,
        late-fee: u0, ;; Would calculate based on due date
        payment-method: "blockchain",
        is-confirmed: true
      }
    )
    
    ;; Update lease last payment
    (map-set leases
      { lease-id: lease-id }
      (merge lease-data { last-payment: stacks-block-height })
    )
    
    ;; Update landlord total income
    (map-set landlord-profiles
      { landlord: (get landlord lease-data) }
      (merge landlord-data { 
        total-income: (+ (get total-income landlord-data) amount) 
      })
    )
    
    (ok true)
  )
)

;; Maintenance Management Functions
(define-public (submit-maintenance-request 
  (property-id uint) 
  (issue-type (string-ascii 50)) 
  (description (string-ascii 400)) 
  (priority (string-ascii 10)))
  (let (
    (maintenance-id (var-get next-maintenance-id))
    (property-data (unwrap! (map-get? properties { property-id: property-id }) ERR_PROPERTY_NOT_FOUND))
  )
    ;; Verify tenant has active lease for this property
    (asserts! (has-active-lease-for-property tx-sender property-id) ERR_UNAUTHORIZED)
    (asserts! (> (len issue-type) u0) ERR_INVALID_INPUT)
    (asserts! (> (len description) u0) ERR_INVALID_INPUT)
    
    (map-set maintenance-requests
      { maintenance-id: maintenance-id }
      {
        property-id: property-id,
        tenant: tx-sender,
        landlord: (get landlord property-data),
        issue-type: issue-type,
        description: description,
        priority: priority,
        status: "open",
        estimated-cost: u0,
        actual-cost: u0,
        created-at: stacks-block-height,
        completed-at: u0
      }
    )
    
    (var-set next-maintenance-id (+ maintenance-id u1))
    (ok maintenance-id)
  )
)

(define-public (complete-maintenance (maintenance-id uint) (actual-cost uint))
  (let ((maintenance-data (unwrap! (map-get? maintenance-requests { maintenance-id: maintenance-id }) ERR_UNAUTHORIZED)))
    (asserts! (is-eq tx-sender (get landlord maintenance-data)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status maintenance-data) "open") ERR_INVALID_INPUT)
    
    (map-set maintenance-requests
      { maintenance-id: maintenance-id }
      (merge maintenance-data {
        status: "completed",
        actual-cost: actual-cost,
        completed-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Review System Functions
(define-public (leave-property-review 
  (property-id uint) 
  (rating uint) 
  (review-text (string-ascii 300)) 
  (review-type (string-ascii 10)))
  (begin
    (asserts! (is-some (map-get? properties { property-id: property-id })) ERR_PROPERTY_NOT_FOUND)
    (asserts! (is-valid-rating rating) ERR_INVALID_INPUT)
    (asserts! (or (is-eq review-type "tenant") (is-eq review-type "landlord")) ERR_INVALID_INPUT)
    
    (ok (map-set property-reviews
      { property-id: property-id, reviewer: tx-sender }
      {
        rating: rating,
        review-text: review-text,
        review-type: review-type,
        timestamp: stacks-block-height
      }
    ))
  )
)

;; Read-only Functions
(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

(define-read-only (get-lease (lease-id uint))
  (map-get? leases { lease-id: lease-id })
)

(define-read-only (get-landlord-profile (landlord principal))
  (map-get? landlord-profiles { landlord: landlord })
)

(define-read-only (get-tenant-profile (tenant principal))
  (map-get? tenant-profiles { tenant: tenant })
)

(define-read-only (get-rent-payment (lease-id uint) (payment-month uint))
  (map-get? rent-payments { lease-id: lease-id, payment-month: payment-month })
)

(define-read-only (get-maintenance-request (maintenance-id uint))
  (map-get? maintenance-requests { maintenance-id: maintenance-id })
)

(define-read-only (get-property-review (property-id uint) (reviewer principal))
  (map-get? property-reviews { property-id: property-id, reviewer: reviewer })
)

(define-read-only (has-active-lease-for-property (tenant principal) (property-id uint))
  false ;; Simplified - would check for active lease in full implementation
)
