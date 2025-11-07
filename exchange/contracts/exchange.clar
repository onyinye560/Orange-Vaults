;; Orange Vaults - Bitcoin Options Protocol
;; A decentralized options platform built on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-expired (err u103))
(define-constant err-not-expired (err u104))
(define-constant err-insufficient-collateral (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-already-exercised (err u107))
(define-constant err-invalid-params (err u108))

;; Data Variables
(define-data-var option-nonce uint u0)
(define-data-var protocol-fee-bps uint u30) ;; 0.3% fee in basis points
(define-data-var fee-recipient principal contract-owner)

;; Option Types: true = CALL, false = PUT
(define-map options
  { option-id: uint }
  {
    writer: principal,
    holder: (optional principal),
    option-type: bool,
    strike-price: uint,
    premium: uint,
    collateral: uint,
    expiry-block: uint,
    exercised: bool,
    asset: (string-ascii 10)
  }
)

;; Track user positions
(define-map user-options
  { user: principal, option-id: uint }
  { is-writer: bool }
)

;; Protocol stats
(define-data-var total-volume uint u0)
(define-data-var total-options-created uint u0)

;; Read-only functions

(define-read-only (get-option (option-id uint))
  (map-get? options { option-id: option-id })
)

(define-read-only (get-protocol-fee)
  (var-get protocol-fee-bps)
)

(define-read-only (get-total-volume)
  (var-get total-volume)
)

(define-read-only (get-total-options)
  (var-get total-options-created)
)

(define-read-only (calculate-fee (amount uint))
  (/ (* amount (var-get protocol-fee-bps)) u10000)
)

(define-read-only (is-option-expired (option-id uint))
  (match (get-option option-id)
    option-data (>= block-height (get expiry-block option-data))
    false
  )
)

;; Private functions

(define-private (increment-nonce)
  (let ((current-nonce (var-get option-nonce)))
    (var-set option-nonce (+ current-nonce u1))
    current-nonce
  )
)

;; Public functions

;; Create a new option contract
(define-public (create-option 
  (option-type bool)
  (strike-price uint)
  (premium uint)
  (collateral uint)
  (expiry-block uint)
  (asset (string-ascii 10))
)
  (let
    (
      (option-id (increment-nonce))
      (fee (calculate-fee premium))
    )
    ;; Validation
    (asserts! (> strike-price u0) err-invalid-params)
    (asserts! (> premium u0) err-invalid-params)
    (asserts! (> collateral u0) err-invalid-params)
    (asserts! (> expiry-block block-height) err-invalid-params)
    (asserts! (>= collateral strike-price) err-insufficient-collateral)
    
    ;; Lock collateral from option writer
    (try! (stx-transfer? collateral tx-sender (as-contract tx-sender)))
    
    ;; Store option data
    (map-set options
      { option-id: option-id }
      {
        writer: tx-sender,
        holder: none,
        option-type: option-type,
        strike-price: strike-price,
        premium: premium,
        collateral: collateral,
        expiry-block: expiry-block,
        exercised: false,
        asset: asset
      }
    )
    
    ;; Track user position
    (map-set user-options
      { user: tx-sender, option-id: option-id }
      { is-writer: true }
    )
    
    ;; Update stats
    (var-set total-options-created (+ (var-get total-options-created) u1))
    
    (ok option-id)
  )
)

;; Buy an option by paying the premium
(define-public (buy-option (option-id uint))
  (let
    (
      (option-data (unwrap! (get-option option-id) err-not-found))
      (premium (get premium option-data))
      (writer (get writer option-data))
      (fee (calculate-fee premium))
      (writer-amount (- premium fee))
    )
    ;; Validation
    (asserts! (is-none (get holder option-data)) err-already-exists)
    (asserts! (not (is-option-expired option-id)) err-expired)
    (asserts! (not (is-eq tx-sender writer)) err-invalid-params)
    
    ;; Transfer premium to writer (minus fee)
    (try! (stx-transfer? writer-amount tx-sender writer))
    
    ;; Transfer fee to protocol
    (try! (stx-transfer? fee tx-sender (var-get fee-recipient)))
    
    ;; Update option holder
    (map-set options
      { option-id: option-id }
      (merge option-data { holder: (some tx-sender) })
    )
    
    ;; Track user position
    (map-set user-options
      { user: tx-sender, option-id: option-id }
      { is-writer: false }
    )
    
    ;; Update volume
    (var-set total-volume (+ (var-get total-volume) premium))
    
    (ok true)
  )
)

;; Exercise an option (only holder can do this before expiry)
(define-public (exercise-option (option-id uint))
  (let
    (
      (option-data (unwrap! (get-option option-id) err-not-found))
      (holder (unwrap! (get holder option-data) err-unauthorized))
      (collateral (get collateral option-data))
      (strike (get strike-price option-data))
    )
    ;; Validation
    (asserts! (is-eq tx-sender holder) err-unauthorized)
    (asserts! (not (get exercised option-data)) err-already-exercised)
    (asserts! (not (is-option-expired option-id)) err-expired)
    
    ;; Transfer strike price from holder to writer
    (try! (stx-transfer? strike tx-sender (get writer option-data)))
    
    ;; Transfer collateral from contract to holder
    (try! (as-contract (stx-transfer? collateral tx-sender holder)))
    
    ;; Mark as exercised
    (map-set options
      { option-id: option-id }
      (merge option-data { exercised: true })
    )
    
    (ok true)
  )
)

;; Reclaim collateral after expiry (if not exercised)
(define-public (reclaim-collateral (option-id uint))
  (let
    (
      (option-data (unwrap! (get-option option-id) err-not-found))
      (writer (get writer option-data))
      (collateral (get collateral option-data))
    )
    ;; Validation
    (asserts! (is-eq tx-sender writer) err-unauthorized)
    (asserts! (not (get exercised option-data)) err-already-exercised)
    (asserts! (is-option-expired option-id) err-not-expired)
    
    ;; Return collateral to writer
    (try! (as-contract (stx-transfer? collateral tx-sender writer)))
    
    (ok true)
  )
)

;; Admin functions

(define-public (set-protocol-fee (new-fee-bps uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-bps u1000) err-invalid-params) ;; Max 10%
    (var-set protocol-fee-bps new-fee-bps)
    (ok true)
  )
)

(define-public (set-fee-recipient (new-recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set fee-recipient new-recipient)
    (ok true)
  )
)