;; delay-payouts.clar
;; Payout when onset date exceeds climatology by N days
;; Automated insurance payouts for delayed monsoon onset

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-authorized (err u301))
(define-constant err-invalid-amount (err u302))
(define-constant err-policy-not-found (err u303))
(define-constant err-already-claimed (err u304))
(define-constant err-insufficient-funds (err u305))
(define-constant err-policy-expired (err u306))
(define-constant err-delay-threshold-not-met (err u307))
(define-constant err-transfer-failed (err u308))

;; Minimum premium amount (in microSTX)
(define-constant min-premium u1000000)

;; Data Variables
(define-data-var contract-admin principal tx-sender)
(define-data-var total-policies uint u0)
(define-data-var total-pool-balance uint u0)
(define-data-var total-paid-out uint u0)
(define-data-var reserve-ratio uint u20) ;; 20% reserve requirement

;; Data Maps

;; Store insurance policies
(define-map policies
  { policy-id: uint }
  {
    farmer: principal,
    season: uint,
    crop-id: uint,
    region: (string-ascii 50),
    coverage-amount: uint,
    premium-paid: uint,
    delay-threshold-days: uint,
    purchased-at: uint,
    active: bool
  }
)

;; Store policy claims
(define-map claims
  { policy-id: uint }
  {
    claimed: bool,
    payout-amount: uint,
    actual-delay-days: uint,
    claimed-at: uint,
    processed-by: principal
  }
)

;; Track policies by farmer and season
(define-map farmer-policies
  { farmer: principal, season: uint }
  { policy-ids: (list 10 uint) }
)

;; Premium pricing based on coverage and delay threshold
(define-map premium-rates
  { delay-threshold-days: uint }
  { rate-percent: uint, base-premium: uint }
)

;; Pool contributions tracking
(define-map pool-contributions
  { contributor: principal }
  { total-contributed: uint, contribution-count: uint }
)

;; Season payout statistics
(define-map season-stats
  { season: uint }
  {
    total-policies: uint,
    total-claims: uint,
    total-payout: uint,
    avg-delay: uint
  }
)

;; Public Functions

;; Set premium rate for a delay threshold
(define-public (set-premium-rate (delay-threshold-days uint) (rate-percent uint) (base-premium uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (asserts! (<= rate-percent u100) err-invalid-amount)
    (ok (map-set premium-rates
      { delay-threshold-days: delay-threshold-days }
      { rate-percent: rate-percent, base-premium: base-premium }
    ))
  )
)

;; Purchase insurance policy
(define-public (purchase-policy 
    (season uint)
    (crop-id uint)
    (region (string-ascii 50))
    (coverage-amount uint)
    (delay-threshold-days uint)
    (premium-amount uint))
  (let
    (
      (new-policy-id (+ (var-get total-policies) u1))
      (current-balance (var-get total-pool-balance))
    )
    (asserts! (>= premium-amount min-premium) err-invalid-amount)
    (asserts! (> coverage-amount u0) err-invalid-amount)
    (asserts! (> delay-threshold-days u0) err-invalid-amount)
    
    ;; Transfer premium to contract
    (try! (stx-transfer? premium-amount tx-sender (as-contract tx-sender)))
    
    ;; Create policy
    (map-set policies
      { policy-id: new-policy-id }
      {
        farmer: tx-sender,
        season: season,
        crop-id: crop-id,
        region: region,
        coverage-amount: coverage-amount,
        premium-paid: premium-amount,
        delay-threshold-days: delay-threshold-days,
        purchased-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Update pool balance
    (var-set total-pool-balance (+ current-balance premium-amount))
    (var-set total-policies new-policy-id)
    
    ;; Track farmer's policies
    (let
      (
        (existing-policies (default-to { policy-ids: (list) } (map-get? farmer-policies { farmer: tx-sender, season: season })))
      )
      (map-set farmer-policies
        { farmer: tx-sender, season: season }
        { policy-ids: (unwrap-panic (as-max-len? (append (get policy-ids existing-policies) new-policy-id) u10)) }
      )
    )
    
    (ok new-policy-id)
  )
)

;; Process claim for delayed onset
(define-public (process-claim (policy-id uint) (actual-delay-days uint))
  (let
    (
      (policy-data (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
      (claim-data (map-get? claims { policy-id: policy-id }))
      (payout-amount (get coverage-amount policy-data))
      (current-pool (var-get total-pool-balance))
    )
    ;; Verify policy is active
    (asserts! (get active policy-data) err-policy-expired)
    
    ;; Check if already claimed
    (asserts! (is-none claim-data) err-already-claimed)
    
    ;; Verify delay threshold is met
    (asserts! (>= actual-delay-days (get delay-threshold-days policy-data)) err-delay-threshold-not-met)
    
    ;; Verify sufficient pool funds
    (asserts! (>= current-pool payout-amount) err-insufficient-funds)
    
    ;; Process payout
    (try! (as-contract (stx-transfer? payout-amount tx-sender (get farmer policy-data))))
    
    ;; Record claim
    (map-set claims
      { policy-id: policy-id }
      {
        claimed: true,
        payout-amount: payout-amount,
        actual-delay-days: actual-delay-days,
        claimed-at: stacks-block-height,
        processed-by: tx-sender
      }
    )
    
    ;; Update policy status
    (map-set policies
      { policy-id: policy-id }
      (merge policy-data { active: false })
    )
    
    ;; Update pool and stats
    (var-set total-pool-balance (- current-pool payout-amount))
    (var-set total-paid-out (+ (var-get total-paid-out) payout-amount))
    
    ;; Update season stats
    (let
      (
        (season (get season policy-data))
        (stats (default-to { total-policies: u0, total-claims: u0, total-payout: u0, avg-delay: u0 } 
                            (map-get? season-stats { season: season })))
      )
      (map-set season-stats
        { season: season }
        {
          total-policies: (get total-policies stats),
          total-claims: (+ (get total-claims stats) u1),
          total-payout: (+ (get total-payout stats) payout-amount),
          avg-delay: actual-delay-days
        }
      )
    )
    
    (ok payout-amount)
  )
)

;; Add funds to insurance pool
(define-public (contribute-to-pool (amount uint))
  (let
    (
      (current-balance (var-get total-pool-balance))
      (contributor-data (default-to { total-contributed: u0, contribution-count: u0 } 
                                      (map-get? pool-contributions { contributor: tx-sender })))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (var-set total-pool-balance (+ current-balance amount))
    
    (map-set pool-contributions
      { contributor: tx-sender }
      {
        total-contributed: (+ (get total-contributed contributor-data) amount),
        contribution-count: (+ (get contribution-count contributor-data) u1)
      }
    )
    
    (ok true)
  )
)

;; Cancel policy before season start
(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy-data (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
      (refund-amount (/ (* (get premium-paid policy-data) u80) u100)) ;; 80% refund
    )
    (asserts! (is-eq tx-sender (get farmer policy-data)) err-not-authorized)
    (asserts! (get active policy-data) err-policy-expired)
    
    ;; Refund premium (80%)
    (try! (as-contract (stx-transfer? refund-amount tx-sender (get farmer policy-data))))
    
    ;; Deactivate policy
    (map-set policies
      { policy-id: policy-id }
      (merge policy-data { active: false })
    )
    
    (var-set total-pool-balance (- (var-get total-pool-balance) refund-amount))
    (ok refund-amount)
  )
)

;; Read-only Functions

;; Get policy details
(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

;; Get claim details
(define-read-only (get-claim (policy-id uint))
  (map-get? claims { policy-id: policy-id })
)

;; Get farmer's policies for a season
(define-read-only (get-farmer-policies (farmer principal) (season uint))
  (map-get? farmer-policies { farmer: farmer, season: season })
)

;; Get premium rate
(define-read-only (get-premium-rate (delay-threshold-days uint))
  (map-get? premium-rates { delay-threshold-days: delay-threshold-days })
)

;; Get season statistics
(define-read-only (get-season-stats (season uint))
  (map-get? season-stats { season: season })
)

;; Get pool balance
(define-read-only (get-pool-balance)
  (var-get total-pool-balance)
)

;; Get total policies issued
(define-read-only (get-total-policies)
  (var-get total-policies)
)

;; Get total amount paid out
(define-read-only (get-total-paid-out)
  (var-get total-paid-out)
)

;; Get contributor information
(define-read-only (get-contributor-info (contributor principal))
  (map-get? pool-contributions { contributor: contributor })
)

;; Calculate available payout capacity
(define-read-only (get-available-capacity)
  (let
    (
      (pool (var-get total-pool-balance))
      (reserve (/ (* pool (var-get reserve-ratio)) u100))
    )
    (if (> pool reserve)
      (- pool reserve)
      u0
    )
  )
)

;; Check if policy is claimable
(define-read-only (is-claimable (policy-id uint) (actual-delay-days uint))
  (let
    (
      (policy-data (map-get? policies { policy-id: policy-id }))
      (claim-data (map-get? claims { policy-id: policy-id }))
    )
    (if (and (is-some policy-data) (is-none claim-data))
      (let
        (
          (policy (unwrap-panic policy-data))
        )
        (and
          (get active policy)
          (>= actual-delay-days (get delay-threshold-days policy))
        )
      )
      false
    )
  )
)

;; Get contract admin
(define-read-only (get-admin)
  (var-get contract-admin)
)

;; title: delay-payouts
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

