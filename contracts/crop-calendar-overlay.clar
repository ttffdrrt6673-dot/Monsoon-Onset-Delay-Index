;; crop-calendar-overlay.clar
;; Sowing windows and moisture stress weighting
;; Manages agricultural calendar integration for monsoon-based farming

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-invalid-data (err u202))
(define-constant err-crop-not-found (err u203))
(define-constant err-window-not-found (err u204))
(define-constant err-invalid-dates (err u205))

;; Data Variables
(define-data-var contract-admin principal tx-sender)
(define-data-var total-crops uint u0)
(define-data-var total-regions uint u0)

;; Data Maps

;; Store crop information with unique IDs
(define-map crops
  { crop-id: uint }
  { 
    name: (string-ascii 50),
    min-growing-days: uint,
    moisture-requirement: uint,
    created-at: uint,
    active: bool
  }
)

;; Store sowing windows for crops in specific regions
(define-map sowing-windows
  { crop-id: uint, region: (string-ascii 50) }
  {
    start-pentad: uint,
    end-pentad: uint,
    optimal-pentad: uint,
    min-rainfall-mm: uint,
    created-at: uint
  }
)

;; Store moisture stress weights based on delay duration
(define-map stress-weights
  { crop-id: uint, delay-days: uint }
  {
    stress-factor: uint,
    yield-impact-percent: uint,
    updated-at: uint
  }
)

;; Store regional characteristics
(define-map regions
  { region: (string-ascii 50) }
  {
    avg-rainfall: uint,
    soil-type: (string-ascii 30),
    altitude: uint,
    registered-at: uint
  }
)

;; Store crop-specific planting records
(define-map planting-records
  { farmer: principal, season: uint, crop-id: uint }
  {
    region: (string-ascii 50),
    planted-pentad: uint,
    area-hectares: uint,
    recorded-at: uint
  }
)

;; Track crop name to ID mapping
(define-map crop-name-to-id
  { name: (string-ascii 50) }
  { crop-id: uint }
)

;; Public Functions

;; Register a new crop type
(define-public (register-crop (name (string-ascii 50)) (min-growing-days uint) (moisture-requirement uint))
  (let
    (
      (new-crop-id (+ (var-get total-crops) u1))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (asserts! (> min-growing-days u0) err-invalid-data)
    (asserts! (> moisture-requirement u0) err-invalid-data)
    (map-set crops
      { crop-id: new-crop-id }
      {
        name: name,
        min-growing-days: min-growing-days,
        moisture-requirement: moisture-requirement,
        created-at: stacks-block-height,
        active: true
      }
    )
    (map-set crop-name-to-id
      { name: name }
      { crop-id: new-crop-id }
    )
    (var-set total-crops new-crop-id)
    (ok new-crop-id)
  )
)

;; Register a region
(define-public (register-region (region (string-ascii 50)) (avg-rainfall uint) (soil-type (string-ascii 30)) (altitude uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (map-set regions
      { region: region }
      {
        avg-rainfall: avg-rainfall,
        soil-type: soil-type,
        altitude: altitude,
        registered-at: stacks-block-height
      }
    )
    (var-set total-regions (+ (var-get total-regions) u1))
    (ok true)
  )
)

;; Define sowing window for a crop in a region
(define-public (set-sowing-window 
    (crop-id uint) 
    (region (string-ascii 50)) 
    (start-pentad uint) 
    (end-pentad uint) 
    (optimal-pentad uint)
    (min-rainfall-mm uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (asserts! (is-some (map-get? crops { crop-id: crop-id })) err-crop-not-found)
    (asserts! (and (> start-pentad u0) (<= end-pentad u73)) err-invalid-data)
    (asserts! (and (>= optimal-pentad start-pentad) (<= optimal-pentad end-pentad)) err-invalid-dates)
    (ok (map-set sowing-windows
      { crop-id: crop-id, region: region }
      {
        start-pentad: start-pentad,
        end-pentad: end-pentad,
        optimal-pentad: optimal-pentad,
        min-rainfall-mm: min-rainfall-mm,
        created-at: stacks-block-height
      }
    ))
  )
)

;; Set moisture stress weight for crop based on delay
(define-public (set-stress-weight (crop-id uint) (delay-days uint) (stress-factor uint) (yield-impact-percent uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (asserts! (is-some (map-get? crops { crop-id: crop-id })) err-crop-not-found)
    (asserts! (<= yield-impact-percent u100) err-invalid-data)
    (ok (map-set stress-weights
      { crop-id: crop-id, delay-days: delay-days }
      {
        stress-factor: stress-factor,
        yield-impact-percent: yield-impact-percent,
        updated-at: stacks-block-height
      }
    ))
  )
)

;; Record a planting event
(define-public (record-planting (season uint) (crop-id uint) (region (string-ascii 50)) (planted-pentad uint) (area-hectares uint))
  (begin
    (asserts! (is-some (map-get? crops { crop-id: crop-id })) err-crop-not-found)
    (asserts! (and (> planted-pentad u0) (<= planted-pentad u73)) err-invalid-data)
    (asserts! (> area-hectares u0) err-invalid-data)
    (ok (map-set planting-records
      { farmer: tx-sender, season: season, crop-id: crop-id }
      {
        region: region,
        planted-pentad: planted-pentad,
        area-hectares: area-hectares,
        recorded-at: stacks-block-height
      }
    ))
  )
)

;; Update crop status
(define-public (update-crop-status (crop-id uint) (active bool))
  (let
    (
      (crop-data (unwrap! (map-get? crops { crop-id: crop-id }) err-crop-not-found))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) err-owner-only)
    (ok (map-set crops
      { crop-id: crop-id }
      (merge crop-data { active: active })
    ))
  )
)

;; Read-only Functions

;; Get crop information
(define-read-only (get-crop (crop-id uint))
  (map-get? crops { crop-id: crop-id })
)

;; Get crop ID by name
(define-read-only (get-crop-id (name (string-ascii 50)))
  (map-get? crop-name-to-id { name: name })
)

;; Get sowing window for crop in region
(define-read-only (get-sowing-window (crop-id uint) (region (string-ascii 50)))
  (map-get? sowing-windows { crop-id: crop-id, region: region })
)

;; Get stress weight for crop and delay
(define-read-only (get-stress-weight (crop-id uint) (delay-days uint))
  (map-get? stress-weights { crop-id: crop-id, delay-days: delay-days })
)

;; Get region information
(define-read-only (get-region (region (string-ascii 50)))
  (map-get? regions { region: region })
)

;; Get planting record
(define-read-only (get-planting-record (farmer principal) (season uint) (crop-id uint))
  (map-get? planting-records { farmer: farmer, season: season, crop-id: crop-id })
)

;; Calculate stress factor for given delay
(define-read-only (calculate-stress (crop-id uint) (delay-days uint))
  (let
    (
      (weight-data (map-get? stress-weights { crop-id: crop-id, delay-days: delay-days }))
    )
    (if (is-some weight-data)
      (ok (get stress-factor (unwrap-panic weight-data)))
      (ok u0)
    )
  )
)

;; Check if planting is within window
(define-read-only (is-within-window (crop-id uint) (region (string-ascii 50)) (pentad uint))
  (let
    (
      (window (map-get? sowing-windows { crop-id: crop-id, region: region }))
    )
    (if (is-some window)
      (let
        (
          (window-data (unwrap-panic window))
        )
        (and 
          (>= pentad (get start-pentad window-data))
          (<= pentad (get end-pentad window-data))
        )
      )
      false
    )
  )
)

;; Get total registered crops
(define-read-only (get-total-crops)
  (var-get total-crops)
)

;; Get total registered regions
(define-read-only (get-total-regions)
  (var-get total-regions)
)

;; Get contract admin
(define-read-only (get-admin)
  (var-get contract-admin)
)

;; title: crop-calendar-overlay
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

