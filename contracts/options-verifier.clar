;; title: options-verifier
;; version: 1.0.0
;; summary: Verifies claims and signatures related to options
;; description: Manages option contracts, verification, exercise, and settlement

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-option-expired (err u104))
(define-constant err-option-not-expired (err u105))
(define-constant err-already-exercised (err u106))
(define-constant err-insufficient-collateral (err u107))
(define-constant err-invalid-signature (err u108))
(define-constant err-invalid-option-type (err u109))
(define-constant err-not-holder (err u110))

(define-constant option-type-call "call")
(define-constant option-type-put "put")
(define-constant min-premium u100000) ;; 0.1 STX minimum
(define-constant platform-fee-percent u1) ;; 1% platform fee

;; data vars
(define-data-var option-nonce uint u0)
(define-data-var total-options uint u0)
(define-data-var total-exercised uint u0)
(define-data-var total-volume uint u0)

;; data maps
(define-map options
  uint
  {
    writer: principal,
    holder: (optional principal),
    option-type: (string-ascii 10),
    strike-price: uint,
    premium: uint,
    collateral: uint,
    expiry-block: uint,
    exercised: bool,
    settled: bool,
    created-at: uint
  }
)

(define-map option-exercises
  uint
  {
    exerciser: principal,
    exercise-block: uint,
    settlement-amount: uint,
    signature-hash: (buff 32)
  }
)

(define-map verified-claims
  { option-id: uint, claim-hash: (buff 32) }
  {
    verified: bool,
    verifier: principal,
    timestamp: uint
  }
)

(define-map writer-positions
  principal
  {
    total-written: uint,
    active-positions: uint,
    total-premiums-earned: uint
  }
)

(define-map holder-positions
  principal
  {
    total-purchased: uint,
    active-positions: uint,
    total-premiums-paid: uint
  }
)

;; public functions

;; Create a new option
(define-public (create-option
    (option-type (string-ascii 10))
    (strike-price uint)
    (premium uint)
    (collateral uint)
    (expiry-duration uint))
  (let
    (
      (option-id (var-get option-nonce))
      (caller tx-sender)
      (expiry-block (+ stacks-block-height expiry-duration))
    )
    (asserts! (or (is-eq option-type option-type-call) (is-eq option-type option-type-put)) 
      err-invalid-option-type)
    (asserts! (> strike-price u0) err-invalid-amount)
    (asserts! (>= premium min-premium) err-invalid-amount)
    (asserts! (>= collateral strike-price) err-insufficient-collateral)
    
    ;; Lock collateral from writer
    (try! (stx-transfer? collateral caller (as-contract tx-sender)))
    
    (map-set options option-id {
      writer: caller,
      holder: none,
      option-type: option-type,
      strike-price: strike-price,
      premium: premium,
      collateral: collateral,
      expiry-block: expiry-block,
      exercised: false,
      settled: false,
      created-at: stacks-block-height
    })
    
    ;; Update writer positions
    (let
      (
        (writer-pos (default-to 
          { total-written: u0, active-positions: u0, total-premiums-earned: u0 }
          (map-get? writer-positions caller)))
      )
      (map-set writer-positions caller {
        total-written: (+ (get total-written writer-pos) u1),
        active-positions: (+ (get active-positions writer-pos) u1),
        total-premiums-earned: (get total-premiums-earned writer-pos)
      })
    )
    
    (var-set option-nonce (+ option-id u1))
    (var-set total-options (+ (var-get total-options) u1))
    (ok option-id)
  )
)

;; Purchase an option
(define-public (purchase-option (option-id uint))
  (let
    (
      (caller tx-sender)
      (option (unwrap! (map-get? options option-id) err-not-found))
      (premium (get premium option))
      (platform-fee (/ (* premium platform-fee-percent) u100))
      (writer-payment (- premium platform-fee))
    )
    (asserts! (is-none (get holder option)) err-unauthorized)
    (asserts! (<= stacks-block-height (get expiry-block option)) err-option-expired)
    
    ;; Pay premium
    (try! (stx-transfer? premium caller (as-contract tx-sender)))
    
    ;; Pay writer
    (try! (as-contract (stx-transfer? writer-payment tx-sender (get writer option))))
    
    ;; Update option
    (map-set options option-id (merge option {
      holder: (some caller)
    }))
    
    ;; Update positions
    (let
      (
        (holder-pos (default-to 
          { total-purchased: u0, active-positions: u0, total-premiums-paid: u0 }
          (map-get? holder-positions caller)))
        (writer-pos (unwrap! (map-get? writer-positions (get writer option)) err-not-found))
      )
      (map-set holder-positions caller {
        total-purchased: (+ (get total-purchased holder-pos) u1),
        active-positions: (+ (get active-positions holder-pos) u1),
        total-premiums-paid: (+ (get total-premiums-paid holder-pos) premium)
      })
      
      (map-set writer-positions (get writer option) {
        total-written: (get total-written writer-pos),
        active-positions: (get active-positions writer-pos),
        total-premiums-earned: (+ (get total-premiums-earned writer-pos) writer-payment)
      })
    )
    
    (var-set total-volume (+ (var-get total-volume) premium))
    (ok true)
  )
)

;; Exercise an option with signature
(define-public (exercise-option (option-id uint) (signature-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (option (unwrap! (map-get? options option-id) err-not-found))
      (holder (unwrap! (get holder option) err-not-holder))
    )
    (asserts! (is-eq caller holder) err-not-holder)
    (asserts! (<= stacks-block-height (get expiry-block option)) err-option-expired)
    (asserts! (not (get exercised option)) err-already-exercised)
    
    ;; Mark as exercised
    (map-set options option-id (merge option {
      exercised: true
    }))
    
    ;; Record exercise
    (map-set option-exercises option-id {
      exerciser: caller,
      exercise-block: stacks-block-height,
      settlement-amount: (get strike-price option),
      signature-hash: signature-hash
    })
    
    (var-set total-exercised (+ (var-get total-exercised) u1))
    (ok true)
  )
)

;; Settle an exercised option
(define-public (settle-option (option-id uint))
  (let
    (
      (option (unwrap! (map-get? options option-id) err-not-found))
      (exercise (unwrap! (map-get? option-exercises option-id) err-not-found))
      (holder (unwrap! (get holder option) err-not-holder))
      (settlement-amount (get strike-price option))
    )
    (asserts! (get exercised option) err-unauthorized)
    (asserts! (not (get settled option)) err-already-exercised)
    
    ;; Transfer collateral to holder
    (try! (as-contract (stx-transfer? settlement-amount tx-sender holder)))
    
    ;; Return remaining collateral to writer if any
    (let
      (
        (remaining-collateral (- (get collateral option) settlement-amount))
      )
      (if (> remaining-collateral u0)
        (try! (as-contract (stx-transfer? remaining-collateral tx-sender (get writer option))))
        true
      )
    )
    
    ;; Mark as settled
    (map-set options option-id (merge option {
      settled: true
    }))
    
    ;; Update positions
    (let
      (
        (holder-pos (unwrap! (map-get? holder-positions holder) err-not-found))
        (writer-pos (unwrap! (map-get? writer-positions (get writer option)) err-not-found))
      )
      (map-set holder-positions holder (merge holder-pos {
        active-positions: (- (get active-positions holder-pos) u1)
      }))
      
      (map-set writer-positions (get writer option) (merge writer-pos {
        active-positions: (- (get active-positions writer-pos) u1)
      }))
    )
    
    (ok settlement-amount)
  )
)

;; Claim collateral after expiry (writer only)
(define-public (claim-expired-collateral (option-id uint))
  (let
    (
      (caller tx-sender)
      (option (unwrap! (map-get? options option-id) err-not-found))
    )
    (asserts! (is-eq caller (get writer option)) err-unauthorized)
    (asserts! (> stacks-block-height (get expiry-block option)) err-option-not-expired)
    (asserts! (not (get exercised option)) err-already-exercised)
    
    ;; Return collateral to writer
    (try! (as-contract (stx-transfer? (get collateral option) tx-sender caller)))
    
    ;; Update option
    (map-set options option-id (merge option {
      settled: true
    }))
    
    ;; Update writer position
    (let
      (
        (writer-pos (unwrap! (map-get? writer-positions caller) err-not-found))
      )
      (map-set writer-positions caller (merge writer-pos {
        active-positions: (- (get active-positions writer-pos) u1)
      }))
    )
    
    (ok (get collateral option))
  )
)

;; Verify a claim
(define-public (verify-claim (option-id uint) (claim-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (option (unwrap! (map-get? options option-id) err-not-found))
    )
    ;; Simple verification - in production would verify signature
    (map-set verified-claims { option-id: option-id, claim-hash: claim-hash } {
      verified: true,
      verifier: caller,
      timestamp: stacks-block-height
    })
    (ok true)
  )
)

;; read only functions

;; Get option details
(define-read-only (get-option (option-id uint))
  (map-get? options option-id)
)

;; Get exercise details
(define-read-only (get-exercise (option-id uint))
  (map-get? option-exercises option-id)
)

;; Get verified claim
(define-read-only (get-verified-claim (option-id uint) (claim-hash (buff 32)))
  (map-get? verified-claims { option-id: option-id, claim-hash: claim-hash })
)

;; Get writer positions
(define-read-only (get-writer-positions (writer principal))
  (map-get? writer-positions writer)
)

;; Get holder positions
(define-read-only (get-holder-positions (holder principal))
  (map-get? holder-positions holder)
)

;; Get platform stats
(define-read-only (get-platform-stats)
  (ok {
    total-options: (var-get total-options),
    total-exercised: (var-get total-exercised),
    total-volume: (var-get total-volume),
    platform-fee-percent: platform-fee-percent
  })
)

;; Check if option is exercisable
(define-read-only (is-exercisable (option-id uint))
  (match (map-get? options option-id)
    option (ok (and
      (is-some (get holder option))
      (<= stacks-block-height (get expiry-block option))
      (not (get exercised option))))
    (ok false)
  )
)

;; Check if option is expired
(define-read-only (is-expired (option-id uint))
  (match (map-get? options option-id)
    option (ok (> stacks-block-height (get expiry-block option)))
    (ok false)
  )
)

