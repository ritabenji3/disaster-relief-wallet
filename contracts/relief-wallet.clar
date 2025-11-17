;; Community Disaster Relief Wallet Smart Contract
;; Enables rapid crypto disbursement during emergencies with verified identity checks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-inactive-disaster (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-disaster-already-active (err u108))
(define-constant err-invalid-id (err u109))
(define-constant err-claim-limit-reached (err u110))
(define-constant err-not-verified (err u111))
(define-constant err-disaster-not-closed (err u112))

;; Data Variables
(define-data-var next-disaster-id uint u1)
(define-data-var next-beneficiary-id uint u1)
(define-data-var next-verifier-id uint u1)
(define-data-var emergency-fund-balance uint u0)
(define-data-var total-disbursed uint u0)
(define-data-var total-beneficiaries-helped uint u0)

;; Data Maps
(define-map disasters
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    location: (string-ascii 200),
    active: bool,
    created-at: uint,
    closed-at: (optional uint),
    max-claim-per-person: uint,
    total-allocated: uint,
    total-claimed: uint,
    beneficiary-count: uint
  }
)

(define-map beneficiaries
  uint
  {
    wallet-address: principal,
    national-id-hash: (buff 32),
    full-name: (string-ascii 100),
    location: (string-ascii 200),
    verified: bool,
    verified-by: (optional principal),
    verified-at: (optional uint),
    registered-at: uint,
    active: bool
  }
)

(define-map beneficiary-by-address
  principal
  uint
)

(define-map beneficiary-by-id-hash
  (buff 32)
  uint
)

(define-map claims
  { disaster-id: uint, beneficiary-id: uint }
  {
    amount: uint,
    claimed-at: uint,
    approved-by: principal,
    transaction-hash: (buff 32),
    status: (string-ascii 20)
  }
)

(define-map disaster-claims-count
  { disaster-id: uint, beneficiary-id: uint }
  uint
)

(define-map verifiers
  principal
  {
    verifier-id: uint,
    name: (string-ascii 100),
    organization: (string-ascii 100),
    active: bool,
    verified-count: uint,
    added-at: uint
  }
)

(define-map fund-contributions
  { contributor: principal, disaster-id: uint }
  uint
)

(define-map disaster-fund-balance
  uint
  uint
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Public Functions - Admin
(define-public (add-verifier (verifier principal) (name (string-ascii 100)) (organization (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? verifiers verifier)) err-already-exists)
    (let
      (
        (verifier-id (var-get next-verifier-id))
      )
      (map-set verifiers verifier {
        verifier-id: verifier-id,
        name: name,
        organization: organization,
        active: true,
        verified-count: u0,
        added-at: burn-block-height
      })
      (var-set next-verifier-id (+ verifier-id u1))
      (ok verifier-id)
    )
  )
)

(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (let
      (
        (verifier-data (unwrap! (map-get? verifiers verifier) err-not-found))
      )
      (map-set verifiers verifier (merge verifier-data { active: false }))
      (ok true)
    )
  )
)

(define-public (create-disaster 
    (name (string-ascii 100))
    (description (string-ascii 500))
    (location (string-ascii 200))
    (max-claim-per-person uint)
    (initial-allocation uint)
  )
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> max-claim-per-person u0) err-invalid-amount)
    (let
      (
        (disaster-id (var-get next-disaster-id))
      )
      (map-set disasters disaster-id {
        name: name,
        description: description,
        location: location,
        active: true,
        created-at: burn-block-height,
        closed-at: none,
        max-claim-per-person: max-claim-per-person,
        total-allocated: initial-allocation,
        total-claimed: u0,
        beneficiary-count: u0
      })
      (map-set disaster-fund-balance disaster-id initial-allocation)
      (var-set next-disaster-id (+ disaster-id u1))
      (ok disaster-id)
    )
  )
)

(define-public (close-disaster (disaster-id uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (let
      (
        (disaster-data (unwrap! (map-get? disasters disaster-id) err-not-found))
      )
      (asserts! (get active disaster-data) err-inactive-disaster)
      (map-set disasters disaster-id (merge disaster-data {
        active: false,
        closed-at: (some burn-block-height)
      }))
      (ok true)
    )
  )
)

;; Public Functions - Beneficiary Management
(define-public (register-beneficiary
    (national-id-hash (buff 32))
    (full-name (string-ascii 100))
    (location (string-ascii 200))
  )
  (begin
    (asserts! (is-none (map-get? beneficiary-by-address tx-sender)) err-already-exists)
    (asserts! (is-none (map-get? beneficiary-by-id-hash national-id-hash)) err-already-exists)
    (asserts! (> (len national-id-hash) u0) err-invalid-id)
    (let
      (
        (beneficiary-id (var-get next-beneficiary-id))
      )
      (map-set beneficiaries beneficiary-id {
        wallet-address: tx-sender,
        national-id-hash: national-id-hash,
        full-name: full-name,
        location: location,
        verified: false,
        verified-by: none,
        verified-at: none,
        registered-at: burn-block-height,
        active: true
      })
      (map-set beneficiary-by-address tx-sender beneficiary-id)
      (map-set beneficiary-by-id-hash national-id-hash beneficiary-id)
      (var-set next-beneficiary-id (+ beneficiary-id u1))
      (ok beneficiary-id)
    )
  )
)

(define-public (verify-beneficiary (beneficiary-id uint))
  (let
    (
      (verifier-data (unwrap! (map-get? verifiers tx-sender) err-unauthorized))
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary-id) err-not-found))
    )
    (asserts! (get active verifier-data) err-unauthorized)
    (asserts! (not (get verified beneficiary-data)) err-already-exists)
    (map-set beneficiaries beneficiary-id (merge beneficiary-data {
      verified: true,
      verified-by: (some tx-sender),
      verified-at: (some burn-block-height)
    }))
    (map-set verifiers tx-sender (merge verifier-data {
      verified-count: (+ (get verified-count verifier-data) u1)
    }))
    (ok true)
  )
)

;; Public Functions - Relief Claims
(define-public (claim-relief (disaster-id uint) (beneficiary-id uint) (amount uint))
  (let
    (
      (disaster-data (unwrap! (map-get? disasters disaster-id) err-not-found))
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary-id) err-not-found))
      (current-claims (default-to u0 (map-get? disaster-claims-count { disaster-id: disaster-id, beneficiary-id: beneficiary-id })))
      (disaster-balance (default-to u0 (map-get? disaster-fund-balance disaster-id)))
    )
    (asserts! (get active disaster-data) err-inactive-disaster)
    (asserts! (get verified beneficiary-data) err-not-verified)
    (asserts! (is-eq (get wallet-address beneficiary-data) tx-sender) err-unauthorized)
    (asserts! (is-eq current-claims u0) err-already-claimed)
    (asserts! (<= amount (get max-claim-per-person disaster-data)) err-invalid-amount)
    (asserts! (>= disaster-balance amount) err-insufficient-funds)
    
    (let
      (
        (tx-hash (sha256 (concat (unwrap-panic (to-consensus-buff? burn-block-height)) (unwrap-panic (to-consensus-buff? beneficiary-id)))))
      )
      (map-set claims { disaster-id: disaster-id, beneficiary-id: beneficiary-id } {
        amount: amount,
        claimed-at: burn-block-height,
        approved-by: tx-sender,
        transaction-hash: tx-hash,
        status: "approved"
      })
      (map-set disaster-claims-count { disaster-id: disaster-id, beneficiary-id: beneficiary-id } u1)
      (map-set disaster-fund-balance disaster-id (- disaster-balance amount))
      (map-set disasters disaster-id (merge disaster-data {
        total-claimed: (+ (get total-claimed disaster-data) amount),
        beneficiary-count: (+ (get beneficiary-count disaster-data) u1)
      }))
      (var-set total-disbursed (+ (var-get total-disbursed) amount))
      (var-set total-beneficiaries-helped (+ (var-get total-beneficiaries-helped) u1))
      (ok tx-hash)
    )
  )
)

;; Public Functions - Funding
(define-public (contribute-to-disaster (disaster-id uint) (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (let
      (
        (disaster-data (unwrap! (map-get? disasters disaster-id) err-not-found))
        (current-contribution (default-to u0 (map-get? fund-contributions { contributor: tx-sender, disaster-id: disaster-id })))
        (current-balance (default-to u0 (map-get? disaster-fund-balance disaster-id)))
      )
      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
      (map-set fund-contributions { contributor: tx-sender, disaster-id: disaster-id } (+ current-contribution amount))
      (map-set disaster-fund-balance disaster-id (+ current-balance amount))
      (map-set disasters disaster-id (merge disaster-data {
        total-allocated: (+ (get total-allocated disaster-data) amount)
      }))
      (var-set emergency-fund-balance (+ (var-get emergency-fund-balance) amount))
      (ok true)
    )
  )
)

(define-public (withdraw-unused-funds (disaster-id uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (let
      (
        (disaster-data (unwrap! (map-get? disasters disaster-id) err-not-found))
        (remaining-balance (default-to u0 (map-get? disaster-fund-balance disaster-id)))
      )
      (asserts! (not (get active disaster-data)) err-disaster-not-closed)
      (asserts! (> remaining-balance u0) err-insufficient-funds)
      (try! (as-contract (stx-transfer? remaining-balance tx-sender contract-owner)))
      (map-set disaster-fund-balance disaster-id u0)
      (ok remaining-balance)
    )
  )
)

;; Read-only Functions
(define-read-only (get-disaster (disaster-id uint))
  (map-get? disasters disaster-id)
)

(define-read-only (get-beneficiary (beneficiary-id uint))
  (map-get? beneficiaries beneficiary-id)
)

(define-read-only (get-beneficiary-by-address (address principal))
  (match (map-get? beneficiary-by-address address)
    beneficiary-id (map-get? beneficiaries beneficiary-id)
    none
  )
)

(define-read-only (get-claim (disaster-id uint) (beneficiary-id uint))
  (map-get? claims { disaster-id: disaster-id, beneficiary-id: beneficiary-id })
)

(define-read-only (get-verifier (verifier principal))
  (map-get? verifiers verifier)
)

(define-read-only (get-disaster-balance (disaster-id uint))
  (ok (default-to u0 (map-get? disaster-fund-balance disaster-id)))
)

(define-read-only (get-contribution (contributor principal) (disaster-id uint))
  (ok (default-to u0 (map-get? fund-contributions { contributor: contributor, disaster-id: disaster-id })))
)

(define-read-only (get-total-disbursed)
  (ok (var-get total-disbursed))
)

(define-read-only (get-total-beneficiaries-helped)
  (ok (var-get total-beneficiaries-helped))
)

(define-read-only (get-emergency-fund-balance)
  (ok (var-get emergency-fund-balance))
)

(define-read-only (has-claimed (disaster-id uint) (beneficiary-id uint))
  (ok (> (default-to u0 (map-get? disaster-claims-count { disaster-id: disaster-id, beneficiary-id: beneficiary-id })) u0))
)

(define-read-only (is-beneficiary-verified (beneficiary-id uint))
  (match (map-get? beneficiaries beneficiary-id)
    beneficiary (ok (get verified beneficiary))
    (ok false)
  )
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: relief-wallet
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

