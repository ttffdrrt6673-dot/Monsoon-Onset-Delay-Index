;; onset-oracle.clar
;; Pentad rainfall, OLR minima, low-level jet diagnostics
;; Monitors meteorological data for monsoon onset detection

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-not-found (err u104))

;; Data Variables
(define-data-var oracle-authority principal tx-sender)
(define-data-var current-season uint u0)
(define-data-var monsoon-onset-declared bool false)
(define-data-var onset-date uint u0)

;; Data Maps
;; Store pentad (5-day) rainfall data: season -> pentad-number -> rainfall (mm)
(define-map pentad-rainfall
  { season: uint, pentad: uint }
  { rainfall-mm: uint, timestamp: uint, reporter: principal }
)

;; Store OLR (Outgoing Longwave Radiation) minima data
(define-map olr-data
  { season: uint, pentad: uint }
  { olr-value: uint, timestamp: uint, reporter: principal }
)

;; Store low-level jet diagnostics (wind speed at 850mb)
(define-map jet-diagnostics
  { season: uint, pentad: uint }
  { wind-speed: uint, wind-direction: uint, timestamp: uint, reporter: principal }
)

;; Store climatological baseline for comparison
(define-map climatology-baseline
  { region: (string-ascii 50) }
  { avg-onset-pentad: uint, avg-rainfall-threshold: uint, avg-olr-threshold: uint }
)

;; Store monsoon onset records
(define-map onset-records
  { season: uint }
  { onset-pentad: uint, actual-date: uint, delay-days: int, declared-at: uint }
)

;; Authorized oracle reporters
(define-map authorized-oracles
  { oracle: principal }
  { authorized: bool, added-at: uint }
)

;; Public Functions

;; Initialize climatology baseline for a region
(define-public (set-climatology (region (string-ascii 50)) (onset-pentad uint) (rainfall-threshold uint) (olr-threshold uint))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-authority)) err-owner-only)
    (asserts! (and (> onset-pentad u0) (<= onset-pentad u73)) err-invalid-data)
    (ok (map-set climatology-baseline
      { region: region }
      { avg-onset-pentad: onset-pentad, avg-rainfall-threshold: rainfall-threshold, avg-olr-threshold: olr-threshold }
    ))
  )
)

;; Add authorized oracle reporter
(define-public (add-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-authority)) err-owner-only)
    (ok (map-set authorized-oracles
      { oracle: oracle }
      { authorized: true, added-at: stacks-block-height }
    ))
  )
)

;; Remove oracle authorization
(define-public (remove-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-authority)) err-owner-only)
    (ok (map-delete authorized-oracles { oracle: oracle }))
  )
)

;; Submit pentad rainfall data
(define-public (submit-rainfall (season uint) (pentad uint) (rainfall-mm uint))
  (let
    (
      (is-authorized (default-to false (get authorized (map-get? authorized-oracles { oracle: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender (var-get oracle-authority)) is-authorized) err-not-authorized)
    (asserts! (and (> pentad u0) (<= pentad u73)) err-invalid-data)
    (ok (map-set pentad-rainfall
      { season: season, pentad: pentad }
      { rainfall-mm: rainfall-mm, timestamp: stacks-block-height, reporter: tx-sender }
    ))
  )
)

;; Submit OLR data
(define-public (submit-olr (season uint) (pentad uint) (olr-value uint))
  (let
    (
      (is-authorized (default-to false (get authorized (map-get? authorized-oracles { oracle: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender (var-get oracle-authority)) is-authorized) err-not-authorized)
    (asserts! (and (> pentad u0) (<= pentad u73)) err-invalid-data)
    (ok (map-set olr-data
      { season: season, pentad: pentad }
      { olr-value: olr-value, timestamp: stacks-block-height, reporter: tx-sender }
    ))
  )
)

;; Submit low-level jet diagnostics
(define-public (submit-jet-data (season uint) (pentad uint) (wind-speed uint) (wind-direction uint))
  (let
    (
      (is-authorized (default-to false (get authorized (map-get? authorized-oracles { oracle: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender (var-get oracle-authority)) is-authorized) err-not-authorized)
    (asserts! (and (> pentad u0) (<= pentad u73)) err-invalid-data)
    (asserts! (< wind-direction u360) err-invalid-data)
    (ok (map-set jet-diagnostics
      { season: season, pentad: pentad }
      { wind-speed: wind-speed, wind-direction: wind-direction, timestamp: stacks-block-height, reporter: tx-sender }
    ))
  )
)

;; Declare monsoon onset for current season
(define-public (declare-onset (season uint) (onset-pentad uint) (actual-date uint) (delay-days int))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-authority)) err-owner-only)
    (asserts! (and (> onset-pentad u0) (<= onset-pentad u73)) err-invalid-data)
    (var-set monsoon-onset-declared true)
    (var-set onset-date actual-date)
    (var-set current-season season)
    (ok (map-set onset-records
      { season: season }
      { onset-pentad: onset-pentad, actual-date: actual-date, delay-days: delay-days, declared-at: stacks-block-height }
    ))
  )
)

;; Update current season
(define-public (set-season (season uint))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-authority)) err-owner-only)
    (var-set current-season season)
    (var-set monsoon-onset-declared false)
    (ok season)
  )
)

;; Read-only Functions

;; Get pentad rainfall data
(define-read-only (get-rainfall (season uint) (pentad uint))
  (map-get? pentad-rainfall { season: season, pentad: pentad })
)

;; Get OLR data
(define-read-only (get-olr (season uint) (pentad uint))
  (map-get? olr-data { season: season, pentad: pentad })
)

;; Get jet diagnostics
(define-read-only (get-jet-data (season uint) (pentad uint))
  (map-get? jet-diagnostics { season: season, pentad: pentad })
)

;; Get climatology baseline
(define-read-only (get-baseline (region (string-ascii 50)))
  (map-get? climatology-baseline { region: region })
)

;; Get onset record for a season
(define-read-only (get-onset-record (season uint))
  (map-get? onset-records { season: season })
)

;; Check if monsoon onset has been declared
(define-read-only (is-onset-declared)
  (var-get monsoon-onset-declared)
)

;; Get current season
(define-read-only (get-current-season)
  (var-get current-season)
)

;; Get onset date
(define-read-only (get-onset-date)
  (var-get onset-date)
)

;; Check if address is authorized oracle
(define-read-only (is-authorized-oracle (oracle principal))
  (default-to false (get authorized (map-get? authorized-oracles { oracle: oracle })))
)

;; Get oracle authority
(define-read-only (get-oracle-authority)
  (var-get oracle-authority)
)

;; title: onset-oracle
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

