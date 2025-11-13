;; title: fridge-placement-visibility-correlation
;; version: 1.0.0
;; summary: Proves back shelf items enter witness protection
;; description: This contract tracks the correlation between where items are placed 
;;              in the fridge and their likelihood of being forgotten forever.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-item-not-found (err u101))
(define-constant err-invalid-zone (err u102))
(define-constant err-item-exists (err u103))
(define-constant err-invalid-visibility (err u104))

;; Placement zone scores (higher = more visible)
(define-constant zone-front u100)
(define-constant zone-middle u50)
(define-constant zone-back u10)

;; Data variables
(define-data-var next-item-id uint u0)
(define-data-var total-items uint u0)
(define-data-var forgotten-items uint u0)

;; Item placement data structure
(define-map items
  { item-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    zone: (string-ascii 10),
    visibility-score: uint,
    days-since-viewed: uint,
    placed-at: uint,
    last-viewed-at: uint,
    is-forgotten: bool
  }
)

;; Zone statistics
(define-map zone-stats
  { zone: (string-ascii 10) }
  {
    total-placements: uint,
    forgotten-count: uint,
    average-days-forgotten: uint
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-items: uint,
    forgotten-items: uint,
    current-items: uint
  }
)

;; Public functions

;; Place a new item in the fridge
(define-public (place-item (name (string-ascii 50)) (zone (string-ascii 10)))
  (let
    (
      (item-id (var-get next-item-id))
      (visibility (get-zone-visibility zone))
      (current-block stacks-block-height)
    )
    (asserts! (> visibility u0) err-invalid-zone)
    (map-set items
      { item-id: item-id }
      {
        owner: tx-sender,
        name: name,
        zone: zone,
        visibility-score: visibility,
        days-since-viewed: u0,
        placed-at: current-block,
        last-viewed-at: current-block,
        is-forgotten: false
      }
    )
    (var-set next-item-id (+ item-id u1))
    (var-set total-items (+ (var-get total-items) u1))
    (update-user-stats tx-sender u1 u0)
    (update-zone-placement zone)
    (ok item-id)
  )
)

;; Record viewing an item (resets days-since-viewed)
(define-public (view-item (item-id uint))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
    )
    (asserts! (is-eq (get owner item) tx-sender) err-owner-only)
    (map-set items
      { item-id: item-id }
      (merge item {
        days-since-viewed: u0,
        last-viewed-at: stacks-block-height,
        is-forgotten: false
      })
    )
    (ok true)
  )
)

;; Update days since last viewed (simulates time passing)
(define-public (update-days-unviewed (item-id uint) (days uint))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
      (new-days (+ (get days-since-viewed item) days))
      (forgotten-threshold u7)
    )
    (asserts! (is-eq (get owner item) tx-sender) err-owner-only)
    (map-set items
      { item-id: item-id }
      (merge item {
        days-since-viewed: new-days,
        is-forgotten: (>= new-days forgotten-threshold)
      })
    )
    (if (and (>= new-days forgotten-threshold) (not (get is-forgotten item)))
      (begin
        (var-set forgotten-items (+ (var-get forgotten-items) u1))
        (update-user-stats tx-sender u0 u1)
        (update-zone-forgotten (get zone item))
        (ok true)
      )
      (ok true)
    )
  )
)

;; Remove item from tracking (consumed or disposed)
(define-public (remove-item (item-id uint))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
    )
    (asserts! (is-eq (get owner item) tx-sender) err-owner-only)
    (map-delete items { item-id: item-id })
    (update-user-stats-removal tx-sender (get is-forgotten item))
    (ok true)
  )
)

;; Calculate rediscovery probability based on zone and days
(define-public (calculate-rediscovery-probability (item-id uint))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
      (visibility (get visibility-score item))
      (days (get days-since-viewed item))
      (time-penalty (* days u5))
      (base-probability (if (> visibility time-penalty) (- visibility time-penalty) u0))
    )
    (ok base-probability)
  )
)

;; Read-only functions

;; Get item details
(define-read-only (get-item (item-id uint))
  (map-get? items { item-id: item-id })
)

;; Get zone statistics
(define-read-only (get-zone-statistics (zone (string-ascii 10)))
  (map-get? zone-stats { zone: zone })
)

;; Get user statistics
(define-read-only (get-user-statistics (user principal))
  (map-get? user-stats { user: user })
)

;; Get total system statistics
(define-read-only (get-total-statistics)
  (ok {
    total-items: (var-get total-items),
    forgotten-items: (var-get forgotten-items),
    next-item-id: (var-get next-item-id)
  })
)

;; Check if item is in danger zone (likely to be forgotten)
(define-read-only (is-danger-zone (item-id uint))
  (match (map-get? items { item-id: item-id })
    item
      (ok (and 
        (> (get days-since-viewed item) u3)
        (< (get visibility-score item) u30)
      ))
    (err err-item-not-found)
  )
)

;; Private helper functions

;; Get visibility score for a zone
(define-private (get-zone-visibility (zone (string-ascii 10)))
  (if (is-eq zone "front")
    zone-front
    (if (is-eq zone "middle")
      zone-middle
      (if (is-eq zone "back")
        zone-back
        u0
      )
    )
  )
)

;; Update zone placement statistics
(define-private (update-zone-placement (zone (string-ascii 10)))
  (match (map-get? zone-stats { zone: zone })
    stats
      (map-set zone-stats
        { zone: zone }
        (merge stats { total-placements: (+ (get total-placements stats) u1) })
      )
    (map-set zone-stats
      { zone: zone }
      { total-placements: u1, forgotten-count: u0, average-days-forgotten: u0 }
    )
  )
)

;; Update zone forgotten statistics
(define-private (update-zone-forgotten (zone (string-ascii 10)))
  (match (map-get? zone-stats { zone: zone })
    stats
      (let
        (
          (new-forgotten (+ (get forgotten-count stats) u1))
          (total (get total-placements stats))
          (avg (if (> total u0) (/ (* new-forgotten u100) total) u0))
        )
        (map-set zone-stats
          { zone: zone }
          (merge stats {
            forgotten-count: new-forgotten,
            average-days-forgotten: avg
          })
        )
      )
    true
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (items-added uint) (items-forgotten uint))
  (match (map-get? user-stats { user: user })
    stats
      (map-set user-stats
        { user: user }
        {
          total-items: (+ (get total-items stats) items-added),
          forgotten-items: (+ (get forgotten-items stats) items-forgotten),
          current-items: (+ (get current-items stats) items-added)
        }
      )
    (map-set user-stats
      { user: user }
      {
        total-items: items-added,
        forgotten-items: items-forgotten,
        current-items: items-added
      }
    )
  )
)

;; Update user statistics on removal
(define-private (update-user-stats-removal (user principal) (was-forgotten bool))
  (match (map-get? user-stats { user: user })
    stats
      (map-set user-stats
        { user: user }
        (merge stats {
          current-items: (if (> (get current-items stats) u0) (- (get current-items stats) u1) u0)
        })
      )
    true
  )
)

