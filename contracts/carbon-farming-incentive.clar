;; Carbon Farming Incentive Wallet
;; A system that rewards farmers with tokens for verified soil health improvements

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-verifier (err u103))
(define-constant err-invalid-report (err u104))
(define-constant err-report-not-found (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-invalid-parameters (err u109))
(define-constant err-withdrawal-failed (err u110))
(define-constant err-farm-too-small (err u111))
(define-constant err-invalid-carbon-data (err u112))

;; Token reward base rate (tokens per ton of CO2 sequestered)
(define-constant base-reward-rate u1000)
(define-constant min-farm-size u1)
(define-constant max-withdrawal u100000)
(define-constant bonus-multiplier u150)
(define-constant consecutive-bonus-threshold u3)

;; Data Variables
(define-data-var total-farmers uint u0)
(define-data-var total-reports uint u0)
(define-data-var total-carbon-sequestered uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var contract-balance uint u1000000)
(define-data-var next-report-id uint u1)

;; Data Maps
(define-map farmers
  principal
  {
    farm-name: (string-ascii 100),
    location-lat: int,
    location-long: int,
    farm-size-hectares: uint,
    baseline-carbon-percent: uint,
    registration-block: uint,
    total-reports-submitted: uint,
    verified-reports: uint,
    total-rewards-earned: uint,
    pending-rewards: uint,
    last-report-block: uint,
    is-active: bool
  }
)

(define-map soil-health-reports
  uint
  {
    farmer: principal,
    report-block: uint,
    carbon-percent-improvement: uint,
    carbon-sequestered-tons: uint,
    practice-description: (string-ascii 200),
    documentation-hash: (string-ascii 64),
    is-verified: bool,
    verifier: (optional principal),
    verification-block: (optional uint),
    reward-amount: uint,
    verification-notes: (string-ascii 200)
  }
)

(define-map verifiers
  principal
  {
    authorized-by: principal,
    authorization-block: uint,
    total-verifications: uint,
    is-active: bool
  }
)

(define-map farmer-report-history
  { farmer: principal, report-index: uint }
  uint
)

;; Read-only functions
(define-read-only (get-farmer-info (farmer principal))
  (ok (map-get? farmers farmer))
)

(define-read-only (get-report-info (report-id uint))
  (ok (map-get? soil-health-reports report-id))
)

(define-read-only (get-verifier-info (verifier principal))
  (ok (map-get? verifiers verifier))
)

(define-read-only (is-registered-farmer (farmer principal))
  (is-some (map-get? farmers farmer))
)

(define-read-only (is-authorized-verifier (verifier principal))
  (match (map-get? verifiers verifier)
    verifier-data (get is-active verifier-data)
    false
  )
)

(define-read-only (get-total-farmers)
  (ok (var-get total-farmers))
)

(define-read-only (get-total-reports)
  (ok (var-get total-reports))
)

(define-read-only (get-total-carbon-sequestered)
  (ok (var-get total-carbon-sequestered))
)

(define-read-only (get-total-rewards-distributed)
  (ok (var-get total-rewards-distributed))
)

(define-read-only (get-contract-balance)
  (ok (var-get contract-balance))
)

(define-read-only (get-farmer-pending-rewards (farmer principal))
  (match (map-get? farmers farmer)
    farmer-data (ok (get pending-rewards farmer-data))
    err-not-registered
  )
)

(define-read-only (calculate-reward (carbon-tons uint) (farm-size uint) (consecutive-reports uint))
  (let
    (
      (base-reward (* carbon-tons base-reward-rate))
      (size-multiplier (/ farm-size u10))
      (size-bonus (* base-reward size-multiplier))
      (has-consecutive-bonus (>= consecutive-reports consecutive-bonus-threshold))
      (bonus (if has-consecutive-bonus
        (/ (* base-reward bonus-multiplier) u100)
        u0
      ))
    )
    (ok (+ base-reward size-bonus bonus))
  )
)

;; Public functions
(define-public (register-farmer 
  (farm-name (string-ascii 100))
  (location-lat int)
  (location-long int)
  (farm-size-hectares uint)
  (baseline-carbon-percent uint)
)
  (let
    (
      (farmer tx-sender)
    )
    (asserts! (is-none (map-get? farmers farmer)) err-already-registered)
    (asserts! (>= farm-size-hectares min-farm-size) err-farm-too-small)
    (asserts! (<= baseline-carbon-percent u100) err-invalid-parameters)
    
    (map-set farmers farmer
      {
        farm-name: farm-name,
        location-lat: location-lat,
        location-long: location-long,
        farm-size-hectares: farm-size-hectares,
        baseline-carbon-percent: baseline-carbon-percent,
        registration-block: stacks-block-height,
        total-reports-submitted: u0,
        verified-reports: u0,
        total-rewards-earned: u0,
        pending-rewards: u0,
        last-report-block: u0,
        is-active: true
      }
    )
    
    (var-set total-farmers (+ (var-get total-farmers) u1))
    (ok true)
  )
)

(define-public (submit-soil-health-report
  (carbon-percent-improvement uint)
  (carbon-sequestered-tons uint)
  (practice-description (string-ascii 200))
  (documentation-hash (string-ascii 64))
)
  (let
    (
      (farmer tx-sender)
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-registered))
      (report-id (var-get next-report-id))
      (current-reports (get total-reports-submitted farmer-data))
    )
    (asserts! (get is-active farmer-data) err-not-registered)
    (asserts! (> carbon-sequestered-tons u0) err-invalid-carbon-data)
    (asserts! (<= carbon-percent-improvement u100) err-invalid-carbon-data)
    
    (map-set soil-health-reports report-id
      {
        farmer: farmer,
        report-block: stacks-block-height,
        carbon-percent-improvement: carbon-percent-improvement,
        carbon-sequestered-tons: carbon-sequestered-tons,
        practice-description: practice-description,
        documentation-hash: documentation-hash,
        is-verified: false,
        verifier: none,
        verification-block: none,
        reward-amount: u0,
        verification-notes: ""
      }
    )
    
    (map-set farmer-report-history
      { farmer: farmer, report-index: current-reports }
      report-id
    )
    
    (map-set farmers farmer
      (merge farmer-data {
        total-reports-submitted: (+ current-reports u1),
        last-report-block: stacks-block-height
      })
    )
    
    (var-set next-report-id (+ report-id u1))
    (var-set total-reports (+ (var-get total-reports) u1))
    (ok report-id)
  )
)

(define-public (verify-report
  (report-id uint)
  (approved bool)
  (verification-notes (string-ascii 200))
)
  (let
    (
      (verifier tx-sender)
      (verifier-data (unwrap! (map-get? verifiers verifier) err-not-verifier))
      (report (unwrap! (map-get? soil-health-reports report-id) err-report-not-found))
      (farmer (get farmer report))
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-registered))
    )
    (asserts! (get is-active verifier-data) err-not-verifier)
    (asserts! (not (get is-verified report)) err-already-verified)
    
    (if approved
      (let
        (
          (carbon-tons (get carbon-sequestered-tons report))
          (farm-size (get farm-size-hectares farmer-data))
          (consecutive-reports (get verified-reports farmer-data))
          (reward (unwrap-panic (calculate-reward carbon-tons farm-size consecutive-reports)))
        )
        (map-set soil-health-reports report-id
          (merge report {
            is-verified: true,
            verifier: (some verifier),
            verification-block: (some stacks-block-height),
            reward-amount: reward,
            verification-notes: verification-notes
          })
        )
        
        (map-set farmers farmer
          (merge farmer-data {
            verified-reports: (+ (get verified-reports farmer-data) u1),
            pending-rewards: (+ (get pending-rewards farmer-data) reward),
            total-rewards-earned: (+ (get total-rewards-earned farmer-data) reward)
          })
        )
        
        (map-set verifiers verifier
          (merge verifier-data {
            total-verifications: (+ (get total-verifications verifier-data) u1)
          })
        )
        
        (var-set total-carbon-sequestered (+ (var-get total-carbon-sequestered) carbon-tons))
        (ok true)
      )
      (begin
        (map-set soil-health-reports report-id
          (merge report {
            is-verified: false,
            verifier: (some verifier),
            verification-block: (some stacks-block-height),
            verification-notes: verification-notes
          })
        )
        (ok false)
      )
    )
  )
)

(define-public (withdraw-rewards (amount uint))
  (let
    (
      (farmer tx-sender)
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-registered))
      (pending (get pending-rewards farmer-data))
      (current-balance (var-get contract-balance))
    )
    (asserts! (get is-active farmer-data) err-not-registered)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount max-withdrawal) err-invalid-amount)
    (asserts! (<= amount pending) err-insufficient-balance)
    (asserts! (<= amount current-balance) err-insufficient-balance)
    
    (map-set farmers farmer
      (merge farmer-data {
        pending-rewards: (- pending amount)
      })
    )
    
    (var-set contract-balance (- current-balance amount))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) amount))
    (ok amount)
  )
)

(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? verifiers verifier)) err-already-registered)
    
    (map-set verifiers verifier
      {
        authorized-by: contract-owner,
        authorization-block: stacks-block-height,
        total-verifications: u0,
        is-active: true
      }
    )
    (ok true)
  )
)

(define-public (revoke-verifier (verifier principal))
  (let
    (
      (verifier-data (unwrap! (map-get? verifiers verifier) err-not-verifier))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set verifiers verifier
      (merge verifier-data { is-active: false })
    )
    (ok true)
  )
)

(define-public (deactivate-farmer-account)
  (let
    (
      (farmer tx-sender)
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-registered))
    )
    (map-set farmers farmer
      (merge farmer-data { is-active: false })
    )
    (ok true)
  )
)

(define-public (reactivate-farmer-account)
  (let
    (
      (farmer tx-sender)
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-registered))
    )
    (map-set farmers farmer
      (merge farmer-data { is-active: true })
    )
    (ok true)
  )
)

(define-public (fund-contract (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok true)
  )
)

;; title: carbon-farming-incentive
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

