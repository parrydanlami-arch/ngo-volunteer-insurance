;; NGO Volunteer Insurance Smart Contract
;; Decentralized policy management for volunteer coverage

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-policy-inactive (err u106))
(define-constant err-coverage-expired (err u107))
(define-constant err-claim-already-processed (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-ngo-inactive (err u110))
(define-constant err-not-enrolled (err u111))
(define-constant err-invalid-duration (err u112))

;; Status constants
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-rejected u2)

;; Data Variables
(define-data-var policy-id-nonce uint u0)
(define-data-var claim-id-nonce uint u0)
(define-data-var treasury-balance uint u0)

;; Data Maps

;; NGO Registry
(define-map ngos
  principal
  {
    name: (string-ascii 100),
    contact: (string-ascii 200),
    registered-at: uint,
    is-active: bool
  }
)

;; Policy Storage
(define-map policies
  uint
  {
    ngo: principal,
    coverage-amount: uint,
    premium-rate: uint,
    duration-blocks: uint,
    max-claims: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Volunteer Enrollments
(define-map enrollments
  { volunteer: principal, policy-id: uint }
  {
    enrolled-at: uint,
    premium-paid: uint,
    coverage-start: uint,
    coverage-end: uint,
    claims-used: uint,
    is-active: bool
  }
)

;; Claims Storage
(define-map claims
  uint
  {
    volunteer: principal,
    policy-id: uint,
    amount: uint,
    submitted-at: uint,
    status: uint,
    processed-at: (optional uint)
  }
)

;; Policy tracking per NGO
(define-map ngo-policy-count
  principal
  uint
)

;; Read-only functions

(define-read-only (get-ngo-details (ngo principal))
  (ok (map-get? ngos ngo))
)

(define-read-only (get-policy-info (policy-id uint))
  (ok (map-get? policies policy-id))
)

(define-read-only (get-volunteer-enrollment (volunteer principal) (policy-id uint))
  (ok (map-get? enrollments { volunteer: volunteer, policy-id: policy-id }))
)

(define-read-only (get-claim-details (claim-id uint))
  (ok (map-get? claims claim-id))
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-policy-nonce)
  (ok (var-get policy-id-nonce))
)

(define-read-only (get-claim-nonce)
  (ok (var-get claim-id-nonce))
)

(define-read-only (get-ngo-policy-count (ngo principal))
  (ok (default-to u0 (map-get? ngo-policy-count ngo)))
)

(define-read-only (check-coverage-active (volunteer principal) (policy-id uint) (current-height uint))
  (let
    (
      (enrollment (map-get? enrollments { volunteer: volunteer, policy-id: policy-id }))
    )
    (match enrollment
      enrollment-data
      (ok (and
        (get is-active enrollment-data)
        (>= current-height (get coverage-start enrollment-data))
        (<= current-height (get coverage-end enrollment-data))
      ))
      (ok false)
    )
  )
)

;; Public functions

;; NGO Registration
(define-public (register-ngo (name (string-ascii 100)) (contact (string-ascii 200)))
  (let
    (
      (ngo tx-sender)
    )
    (asserts! (is-none (map-get? ngos ngo)) err-already-exists)
    (ok (map-set ngos ngo {
      name: name,
      contact: contact,
      registered-at: burn-block-height,
      is-active: true
    }))
  )
)

;; Create Insurance Policy
(define-public (create-policy
  (coverage-amount uint)
  (premium-rate uint)
  (duration-blocks uint)
  (max-claims uint))
  (let
    (
      (ngo tx-sender)
      (ngo-data (unwrap! (map-get? ngos ngo) err-not-found))
      (new-policy-id (+ (var-get policy-id-nonce) u1))
    )
    (asserts! (get is-active ngo-data) err-ngo-inactive)
    (asserts! (> coverage-amount u0) err-invalid-amount)
    (asserts! (> premium-rate u0) err-invalid-amount)
    (asserts! (> duration-blocks u0) err-invalid-duration)
    (asserts! (> max-claims u0) err-invalid-amount)
    
    (map-set policies new-policy-id {
      ngo: ngo,
      coverage-amount: coverage-amount,
      premium-rate: premium-rate,
      duration-blocks: duration-blocks,
      max-claims: max-claims,
      created-at: burn-block-height,
      is-active: true
    })
    
    (map-set ngo-policy-count ngo
      (+ (default-to u0 (map-get? ngo-policy-count ngo)) u1)
    )
    
    (var-set policy-id-nonce new-policy-id)
    (ok new-policy-id)
  )
)

;; Enroll Volunteer
(define-public (enroll-volunteer (policy-id uint) (premium-amount uint))
  (let
    (
      (volunteer tx-sender)
      (policy (unwrap! (map-get? policies policy-id) err-not-found))
      (coverage-start burn-block-height)
      (coverage-end (+ burn-block-height (get duration-blocks policy)))
    )
    (asserts! (get is-active policy) err-policy-inactive)
    (asserts! (>= premium-amount (get premium-rate policy)) err-invalid-amount)
    (asserts! (is-none (map-get? enrollments { volunteer: volunteer, policy-id: policy-id }))
              err-already-exists)
    
    (try! (stx-transfer? premium-amount volunteer (as-contract tx-sender)))
    
    (var-set treasury-balance (+ (var-get treasury-balance) premium-amount))
    
    (ok (map-set enrollments
      { volunteer: volunteer, policy-id: policy-id }
      {
        enrolled-at: burn-block-height,
        premium-paid: premium-amount,
        coverage-start: coverage-start,
        coverage-end: coverage-end,
        claims-used: u0,
        is-active: true
      }
    ))
  )
)

;; Submit Claim
(define-public (submit-claim (policy-id uint) (claim-amount uint))
  (let
    (
      (volunteer tx-sender)
      (policy (unwrap! (map-get? policies policy-id) err-not-found))
      (enrollment (unwrap! (map-get? enrollments { volunteer: volunteer, policy-id: policy-id })
                          err-not-enrolled))
      (new-claim-id (+ (var-get claim-id-nonce) u1))
    )
    (asserts! (get is-active enrollment) err-not-enrolled)
    (asserts! (>= burn-block-height (get coverage-start enrollment)) err-coverage-expired)
    (asserts! (<= burn-block-height (get coverage-end enrollment)) err-coverage-expired)
    (asserts! (< (get claims-used enrollment) (get max-claims policy)) err-unauthorized)
    (asserts! (<= claim-amount (get coverage-amount policy)) err-invalid-amount)
    (asserts! (> claim-amount u0) err-invalid-amount)
    
    (map-set claims new-claim-id {
      volunteer: volunteer,
      policy-id: policy-id,
      amount: claim-amount,
      submitted-at: burn-block-height,
      status: status-pending,
      processed-at: none
    })
    
    (var-set claim-id-nonce new-claim-id)
    (ok new-claim-id)
  )
)

;; Process Claim (Admin Only)
(define-public (process-claim (claim-id uint) (approve bool))
  (let
    (
      (claim (unwrap! (map-get? claims claim-id) err-not-found))
      (volunteer (get volunteer claim))
      (policy-id (get policy-id claim))
      (enrollment (unwrap! (map-get? enrollments { volunteer: volunteer, policy-id: policy-id })
                          err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status claim) status-pending) err-claim-already-processed)
    
    (if approve
      (begin
        (asserts! (>= (var-get treasury-balance) (get amount claim)) err-insufficient-funds)
        (try! (as-contract (stx-transfer? (get amount claim) tx-sender volunteer)))
        (var-set treasury-balance (- (var-get treasury-balance) (get amount claim)))
        
        (map-set enrollments
          { volunteer: volunteer, policy-id: policy-id }
          (merge enrollment { claims-used: (+ (get claims-used enrollment) u1) })
        )
        
        (map-set claims claim-id
          (merge claim {
            status: status-approved,
            processed-at: (some burn-block-height)
          })
        )
        (ok true)
      )
      (begin
        (map-set claims claim-id
          (merge claim {
            status: status-rejected,
            processed-at: (some burn-block-height)
          })
        )
        (ok false)
      )
    )
  )
)

;; Deactivate Policy
(define-public (deactivate-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies policy-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get ngo policy)) err-unauthorized)
    (ok (map-set policies policy-id
      (merge policy { is-active: false })
    ))
  )
)

;; Update NGO Status (Admin Only)
(define-public (update-ngo-status (ngo principal) (active bool))
  (let
    (
      (ngo-data (unwrap! (map-get? ngos ngo) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set ngos ngo
      (merge ngo-data { is-active: active })
    ))
  )
)

;; Renew Coverage
(define-public (renew-coverage (policy-id uint) (premium-amount uint))
  (let
    (
      (volunteer tx-sender)
      (policy (unwrap! (map-get? policies policy-id) err-not-found))
      (enrollment (unwrap! (map-get? enrollments { volunteer: volunteer, policy-id: policy-id })
                          err-not-enrolled))
      (new-coverage-end (+ burn-block-height (get duration-blocks policy)))
    )
    (asserts! (get is-active policy) err-policy-inactive)
    (asserts! (>= premium-amount (get premium-rate policy)) err-invalid-amount)
    
    (try! (stx-transfer? premium-amount volunteer (as-contract tx-sender)))
    
    (var-set treasury-balance (+ (var-get treasury-balance) premium-amount))
    
    (ok (map-set enrollments
      { volunteer: volunteer, policy-id: policy-id }
      (merge enrollment {
        coverage-start: burn-block-height,
        coverage-end: new-coverage-end,
        premium-paid: (+ (get premium-paid enrollment) premium-amount),
        claims-used: u0,
        is-active: true
      })
    ))
  )
)

;; Withdraw from Treasury (Admin Only)
(define-public (withdraw-treasury (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Deactivate Enrollment
(define-public (deactivate-enrollment (policy-id uint))
  (let
    (
      (volunteer tx-sender)
      (enrollment (unwrap! (map-get? enrollments { volunteer: volunteer, policy-id: policy-id })
                          err-not-enrolled))
    )
    (ok (map-set enrollments
      { volunteer: volunteer, policy-id: policy-id }
      (merge enrollment { is-active: false })
    ))
  )
)

;; title: volunteer-insurance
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

