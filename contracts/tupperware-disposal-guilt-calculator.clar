;; title: tupperware-disposal-guilt-calculator
;; version: 1.0.0
;; summary: Measures shame of throwing away container with food
;; description: This contract quantifies the emotional and environmental cost of
;;              disposing of both the food and its container.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-container-not-found (err u201))
(define-constant err-invalid-value (err u202))
(define-constant err-already-disposed (err u203))

;; Guilt multipliers
(define-constant guilt-base u100)
(define-constant guilt-food-waste-multiplier u50)
(define-constant guilt-container-value-multiplier u25)
(define-constant guilt-age-multiplier u10)
(define-constant guilt-environmental-multiplier u75)

;; Container condition scores
(define-constant condition-pristine u100)
(define-constant condition-good u75)
(define-constant condition-fair u50)
(define-constant condition-poor u25)
(define-constant condition-biohazard u0)

;; Data variables
(define-data-var next-container-id uint u0)
(define-data-var total-containers uint u0)
(define-data-var total-disposed uint u0)
(define-data-var cumulative-guilt uint u0)

;; Container tracking data structure
(define-map containers
  { container-id: uint }
  {
    owner: principal,
    description: (string-ascii 100),
    purchase-value: uint,
    emotional-attachment: uint,
    food-freshness: uint,
    days-old: uint,
    container-condition: uint,
    created-at: uint,
    is-disposed: bool,
    disposal-guilt-score: uint
  }
)

;; Disposal records
(define-map disposal-history
  { disposal-id: uint }
  {
    container-id: uint,
    owner: principal,
    guilt-score: uint,
    disposal-reason: (string-ascii 50),
    disposed-at: uint,
    food-wasted: bool,
    container-salvaged: bool
  }
)

;; User guilt statistics
(define-map user-guilt-stats
  { user: principal }
  {
    total-disposals: uint,
    cumulative-guilt: uint,
    average-guilt: uint,
    worst-guilt-score: uint,
    containers-salvaged: uint
  }
)

;; Public functions

;; Create a new container tracking entry
(define-public (create-container 
    (description (string-ascii 100)) 
    (purchase-value uint) 
    (emotional-attachment uint))
  (let
    (
      (container-id (var-get next-container-id))
    )
    (asserts! (<= emotional-attachment u100) err-invalid-value)
    (map-set containers
      { container-id: container-id }
      {
        owner: tx-sender,
        description: description,
        purchase-value: purchase-value,
        emotional-attachment: emotional-attachment,
        food-freshness: u100,
        days-old: u0,
        container-condition: condition-pristine,
        created-at: stacks-block-height,
        is-disposed: false,
        disposal-guilt-score: u0
      }
    )
    (var-set next-container-id (+ container-id u1))
    (var-set total-containers (+ (var-get total-containers) u1))
    (ok container-id)
  )
)

;; Update container status (aging, deterioration)
(define-public (update-container-status 
    (container-id uint) 
    (days-to-add uint) 
    (freshness-loss uint))
  (let
    (
      (container (unwrap! (map-get? containers { container-id: container-id }) err-container-not-found))
      (new-days (+ (get days-old container) days-to-add))
      (new-freshness (if (> (get food-freshness container) freshness-loss)
                       (- (get food-freshness container) freshness-loss)
                       u0))
      (new-condition (calculate-container-condition new-days new-freshness))
    )
    (asserts! (is-eq (get owner container) tx-sender) err-owner-only)
    (asserts! (not (get is-disposed container)) err-already-disposed)
    (map-set containers
      { container-id: container-id }
      (merge container {
        days-old: new-days,
        food-freshness: new-freshness,
        container-condition: new-condition
      })
    )
    (ok true)
  )
)

;; Calculate and record disposal guilt
(define-public (dispose-container 
    (container-id uint) 
    (reason (string-ascii 50))
    (food-wasted bool)
    (container-salvaged bool))
  (let
    (
      (container (unwrap! (map-get? containers { container-id: container-id }) err-container-not-found))
      (guilt-score (calculate-guilt-score container food-wasted container-salvaged))
      (disposal-id (var-get total-disposed))
    )
    (asserts! (is-eq (get owner container) tx-sender) err-owner-only)
    (asserts! (not (get is-disposed container)) err-already-disposed)
    
    ;; Update container status
    (map-set containers
      { container-id: container-id }
      (merge container {
        is-disposed: true,
        disposal-guilt-score: guilt-score
      })
    )
    
    ;; Record disposal
    (map-set disposal-history
      { disposal-id: disposal-id }
      {
        container-id: container-id,
        owner: tx-sender,
        guilt-score: guilt-score,
        disposal-reason: reason,
        disposed-at: stacks-block-height,
        food-wasted: food-wasted,
        container-salvaged: container-salvaged
      }
    )
    
    ;; Update statistics
    (var-set total-disposed (+ disposal-id u1))
    (var-set cumulative-guilt (+ (var-get cumulative-guilt) guilt-score))
    (update-user-guilt-stats tx-sender guilt-score container-salvaged)
    
    (ok guilt-score)
  )
)

;; Simulate guilt before actual disposal (preview)
(define-public (preview-disposal-guilt 
    (container-id uint)
    (food-wasted bool)
    (container-salvaged bool))
  (let
    (
      (container (unwrap! (map-get? containers { container-id: container-id }) err-container-not-found))
      (guilt-score (calculate-guilt-score container food-wasted container-salvaged))
    )
    (asserts! (is-eq (get owner container) tx-sender) err-owner-only)
    (ok guilt-score)
  )
)

;; Read-only functions

;; Get container details
(define-read-only (get-container (container-id uint))
  (map-get? containers { container-id: container-id })
)

;; Get disposal record
(define-read-only (get-disposal-record (disposal-id uint))
  (map-get? disposal-history { disposal-id: disposal-id })
)

;; Get user guilt statistics
(define-read-only (get-user-guilt-statistics (user principal))
  (map-get? user-guilt-stats { user: user })
)

;; Get global statistics
(define-read-only (get-global-statistics)
  (ok {
    total-containers: (var-get total-containers),
    total-disposed: (var-get total-disposed),
    cumulative-guilt: (var-get cumulative-guilt),
    average-guilt: (if (> (var-get total-disposed) u0)
                     (/ (var-get cumulative-guilt) (var-get total-disposed))
                     u0)
  })
)

;; Get guilt severity level
(define-read-only (get-guilt-severity (guilt-score uint))
  (ok 
    (if (< guilt-score u100)
      "minimal"
      (if (< guilt-score u300)
        "moderate"
        (if (< guilt-score u600)
          "significant"
          (if (< guilt-score u1000)
            "severe"
            "crushing"
          )
        )
      )
    )
  )
)

;; Calculate environmental impact score
(define-read-only (calculate-environmental-impact (container-id uint))
  (match (map-get? containers { container-id: container-id })
    container
      (let
        (
          (food-waste-impact (if (< (get food-freshness container) u50) u200 u0))
          (plastic-impact (if (> (get container-condition container) u50) u150 u50))
          (total-impact (+ food-waste-impact plastic-impact))
        )
        (ok total-impact)
      )
    (err err-container-not-found)
  )
)

;; Private helper functions

;; Calculate comprehensive guilt score
(define-private (calculate-guilt-score 
    (container (tuple 
      (owner principal)
      (description (string-ascii 100))
      (purchase-value uint)
      (emotional-attachment uint)
      (food-freshness uint)
      (days-old uint)
      (container-condition uint)
      (created-at uint)
      (is-disposed bool)
      (disposal-guilt-score uint)))
    (food-wasted bool)
    (container-salvaged bool))
  (let
    (
      ;; Base guilt from throwing away anything
      (base-guilt guilt-base)
      
      ;; Food waste component
      (food-guilt (if food-wasted
                    (* (- u100 (get food-freshness container)) guilt-food-waste-multiplier)
                    u0))
      
      ;; Container value component
      (container-guilt (if (not container-salvaged)
                        (* (get purchase-value container) guilt-container-value-multiplier)
                        u0))
      
      ;; Emotional attachment penalty
      (emotional-guilt (* (get emotional-attachment container) u5))
      
      ;; Age-related guilt (longer you kept it, more guilt)
      (age-guilt (* (get days-old container) guilt-age-multiplier))
      
      ;; Environmental impact
      (environmental-guilt (if food-wasted
                            (* (- u100 (get food-freshness container)) guilt-environmental-multiplier)
                            u0))
      
      ;; Condition bonus (worse condition = slightly less guilt)
      (condition-reduction (/ (get container-condition container) u10))
      
      ;; Calculate total
      (total-guilt (+ base-guilt food-guilt container-guilt emotional-guilt age-guilt environmental-guilt))
      (adjusted-guilt (if (> total-guilt condition-reduction)
                        (- total-guilt condition-reduction)
                        u0))
    )
    adjusted-guilt
  )
)

;; Calculate container condition based on age and freshness
(define-private (calculate-container-condition (days uint) (freshness uint))
  (if (and (< days u3) (> freshness u80))
    condition-pristine
    (if (and (< days u7) (> freshness u50))
      condition-good
      (if (and (< days u14) (> freshness u20))
        condition-fair
        (if (< days u30)
          condition-poor
          condition-biohazard
        )
      )
    )
  )
)

;; Update user guilt statistics
(define-private (update-user-guilt-stats (user principal) (guilt-score uint) (salvaged bool))
  (match (map-get? user-guilt-stats { user: user })
    stats
      (let
        (
          (new-total (+ (get total-disposals stats) u1))
          (new-cumulative (+ (get cumulative-guilt stats) guilt-score))
          (new-average (/ new-cumulative new-total))
          (new-worst (if (> guilt-score (get worst-guilt-score stats))
                       guilt-score
                       (get worst-guilt-score stats)))
          (new-salvaged (if salvaged
                         (+ (get containers-salvaged stats) u1)
                         (get containers-salvaged stats)))
        )
        (map-set user-guilt-stats
          { user: user }
          {
            total-disposals: new-total,
            cumulative-guilt: new-cumulative,
            average-guilt: new-average,
            worst-guilt-score: new-worst,
            containers-salvaged: new-salvaged
          }
        )
      )
    (map-set user-guilt-stats
      { user: user }
      {
        total-disposals: u1,
        cumulative-guilt: guilt-score,
        average-guilt: guilt-score,
        worst-guilt-score: guilt-score,
        containers-salvaged: (if salvaged u1 u0)
      }
    )
  )
)

