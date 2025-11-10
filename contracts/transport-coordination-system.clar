;; Transport Coordination System Contract
;; Manages driver and passenger verification, route matching, dynamic pricing, and payment distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-ride-in-progress (err u107))
(define-constant err-invalid-rating (err u108))

;; User types
(define-constant user-type-driver u1)
(define-constant user-type-passenger u2)

;; Ride statuses
(define-constant status-requested u1)
(define-constant status-accepted u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Data Variables
(define-data-var next-user-id uint u1)
(define-data-var next-ride-id uint u1)
(define-data-var platform-fee-percentage uint u0) ;; 0% platform fee
(define-data-var minimum-driver-rating uint u30) ;; Minimum rating of 3.0 (stored as 30)

;; Data Maps
(define-map users
  principal
  {
    user-id: uint,
    user-type: uint,
    name: (string-ascii 100),
    verified: bool,
    background-check: bool,
    total-rides: uint,
    rating-sum: uint,
    rating-count: uint,
    active: bool,
    registered-at: uint
  }
)

(define-map driver-vehicles
  principal
  {
    vehicle-model: (string-ascii 50),
    vehicle-year: uint,
    license-plate: (string-ascii 20),
    insurance-verified: bool,
    seats-available: uint
  }
)

(define-map rides
  uint
  {
    ride-id: uint,
    passenger: principal,
    driver: (optional principal),
    pickup-location: (string-ascii 100),
    dropoff-location: (string-ascii 100),
    distance-km: uint,
    estimated-price: uint,
    final-price: uint,
    status: uint,
    requested-at: uint,
    completed-at: uint,
    carbon-offset: uint
  }
)

(define-map ride-payments
  uint
  {
    ride-id: uint,
    amount-escrowed: uint,
    amount-paid: uint,
    payment-released: bool
  }
)

(define-map emergency-contacts
  principal
  {
    contact-name: (string-ascii 100),
    contact-phone: (string-ascii 20),
    relationship: (string-ascii 50)
  }
)

(define-map ride-ratings
  uint
  {
    ride-id: uint,
    passenger-rating: uint,
    driver-rating: uint,
    passenger-comment: (string-ascii 200),
    driver-comment: (string-ascii 200)
  }
)

;; Private Functions
(define-private (calculate-price (distance uint))
  (let
    (
      (base-rate u50) ;; Base rate per km in STX micro-units
      (total (* distance base-rate))
    )
    total
  )
)

(define-private (calculate-carbon-offset (distance uint))
  ;; Simplified carbon calculation: ~0.2 kg CO2 per km
  (* distance u20)
)

(define-private (get-average-rating (rating-sum uint) (rating-count uint))
  (if (> rating-count u0)
    (/ rating-sum rating-count)
    u0
  )
)

;; Public Functions - User Registration
(define-public (register-user (user-type uint) (name (string-ascii 100)))
  (let
    (
      (user-id (var-get next-user-id))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? users caller)) err-already-exists)
    (asserts! (or (is-eq user-type user-type-driver) (is-eq user-type user-type-passenger)) (err u109))
    
    (map-set users caller {
      user-id: user-id,
      user-type: user-type,
      name: name,
      verified: false,
      background-check: false,
      total-rides: u0,
      rating-sum: u0,
      rating-count: u0,
      active: true,
      registered-at: stacks-block-height
    })
    
    (var-set next-user-id (+ user-id u1))
    (ok user-id)
  )
)

(define-public (verify-user (user principal))
  (let
    (
      (user-data (unwrap! (map-get? users user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set users user (merge user-data { verified: true }))
    (ok true)
  )
)

(define-public (complete-background-check (user principal))
  (let
    (
      (user-data (unwrap! (map-get? users user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set users user (merge user-data { background-check: true }))
    (ok true)
  )
)

(define-public (register-vehicle (model (string-ascii 50)) (year uint) (plate (string-ascii 20)) (seats uint))
  (let
    (
      (caller tx-sender)
      (user-data (unwrap! (map-get? users caller) err-not-found))
    )
    (asserts! (is-eq (get user-type user-data) user-type-driver) err-unauthorized)
    
    (map-set driver-vehicles caller {
      vehicle-model: model,
      vehicle-year: year,
      license-plate: plate,
      insurance-verified: false,
      seats-available: seats
    })
    (ok true)
  )
)

(define-public (set-emergency-contact (contact-name (string-ascii 100)) (phone (string-ascii 20)) (relationship (string-ascii 50)))
  (begin
    (map-set emergency-contacts tx-sender {
      contact-name: contact-name,
      contact-phone: phone,
      relationship: relationship
    })
    (ok true)
  )
)

;; Public Functions - Ride Management
(define-public (request-ride (pickup (string-ascii 100)) (dropoff (string-ascii 100)) (distance uint))
  (let
    (
      (ride-id (var-get next-ride-id))
      (caller tx-sender)
      (user-data (unwrap! (map-get? users caller) err-not-found))
      (estimated-price (calculate-price distance))
      (carbon-offset (calculate-carbon-offset distance))
    )
    (asserts! (get verified user-data) err-not-verified)
    (asserts! (is-eq (get user-type user-data) user-type-passenger) err-unauthorized)
    
    (try! (stx-transfer? estimated-price caller (as-contract tx-sender)))
    
    (map-set rides ride-id {
      ride-id: ride-id,
      passenger: caller,
      driver: none,
      pickup-location: pickup,
      dropoff-location: dropoff,
      distance-km: distance,
      estimated-price: estimated-price,
      final-price: u0,
      status: status-requested,
      requested-at: stacks-block-height,
      completed-at: u0,
      carbon-offset: carbon-offset
    })
    
    (map-set ride-payments ride-id {
      ride-id: ride-id,
      amount-escrowed: estimated-price,
      amount-paid: u0,
      payment-released: false
    })
    
    (var-set next-ride-id (+ ride-id u1))
    (ok ride-id)
  )
)

(define-public (accept-ride (ride-id uint))
  (let
    (
      (caller tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (driver-data (unwrap! (map-get? users caller) err-not-found))
    )
    (asserts! (is-eq (get user-type driver-data) user-type-driver) err-unauthorized)
    (asserts! (get verified driver-data) err-not-verified)
    (asserts! (get background-check driver-data) err-not-verified)
    (asserts! (is-eq (get status ride-data) status-requested) err-invalid-status)
    
    (map-set rides ride-id (merge ride-data {
      driver: (some caller),
      status: status-accepted
    }))
    (ok true)
  )
)

(define-public (start-ride (ride-id uint))
  (let
    (
      (caller tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (driver (unwrap! (get driver ride-data) err-not-found))
    )
    (asserts! (is-eq caller driver) err-unauthorized)
    (asserts! (is-eq (get status ride-data) status-accepted) err-invalid-status)
    
    (map-set rides ride-id (merge ride-data { status: status-in-progress }))
    (ok true)
  )
)

(define-public (complete-ride (ride-id uint))
  (let
    (
      (caller tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (driver (unwrap! (get driver ride-data) err-not-found))
      (payment-data (unwrap! (map-get? ride-payments ride-id) err-not-found))
      (driver-data (unwrap! (map-get? users driver) err-not-found))
    )
    (asserts! (is-eq caller driver) err-unauthorized)
    (asserts! (is-eq (get status ride-data) status-in-progress) err-invalid-status)
    
    (try! (as-contract (stx-transfer? (get amount-escrowed payment-data) tx-sender driver)))
    
    (map-set rides ride-id (merge ride-data {
      status: status-completed,
      completed-at: stacks-block-height,
      final-price: (get amount-escrowed payment-data)
    }))
    
    (map-set ride-payments ride-id (merge payment-data {
      amount-paid: (get amount-escrowed payment-data),
      payment-released: true
    }))
    
    (map-set users driver (merge driver-data {
      total-rides: (+ (get total-rides driver-data) u1)
    }))
    
    (ok true)
  )
)

(define-public (cancel-ride (ride-id uint))
  (let
    (
      (caller tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (payment-data (unwrap! (map-get? ride-payments ride-id) err-not-found))
    )
    (asserts! (is-eq caller (get passenger ride-data)) err-unauthorized)
    (asserts! (is-eq (get status ride-data) status-requested) err-invalid-status)
    
    (try! (as-contract (stx-transfer? (get amount-escrowed payment-data) tx-sender (get passenger ride-data))))
    
    (map-set rides ride-id (merge ride-data { status: status-cancelled }))
    (ok true)
  )
)

;; Public Functions - Ratings
(define-public (rate-ride (ride-id uint) (rating uint) (comment (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (is-passenger (is-eq caller (get passenger ride-data)))
      (driver (unwrap! (get driver ride-data) err-not-found))
      (is-driver (is-eq caller driver))
    )
    (asserts! (is-eq (get status ride-data) status-completed) err-invalid-status)
    (asserts! (or is-passenger is-driver) err-unauthorized)
    (asserts! (and (>= rating u10) (<= rating u50)) err-invalid-rating)
    
    (if is-passenger
      (let
        (
          (driver-data (unwrap! (map-get? users driver) err-not-found))
        )
        (map-set users driver (merge driver-data {
          rating-sum: (+ (get rating-sum driver-data) rating),
          rating-count: (+ (get rating-count driver-data) u1)
        }))
        (ok true)
      )
      (ok true)
    )
  )
)

;; Read-only Functions
(define-read-only (get-user (user principal))
  (map-get? users user)
)

(define-read-only (get-ride (ride-id uint))
  (map-get? rides ride-id)
)

(define-read-only (get-driver-vehicle (driver principal))
  (map-get? driver-vehicles driver)
)

(define-read-only (get-ride-payment (ride-id uint))
  (map-get? ride-payments ride-id)
)

(define-read-only (get-user-rating (user principal))
  (match (map-get? users user)
    user-data (ok (get-average-rating (get rating-sum user-data) (get rating-count user-data)))
    err-not-found
  )
)

(define-read-only (get-emergency-contact (user principal))
  (map-get? emergency-contacts user)
)

(define-read-only (is-driver-eligible (driver principal))
  (match (map-get? users driver)
    user-data
      (ok (and
        (is-eq (get user-type user-data) user-type-driver)
        (get verified user-data)
        (get background-check user-data)
        (get active user-data)
      ))
    (ok false)
  )
)

;; title: transport-coordination-system
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

