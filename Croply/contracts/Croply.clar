;; Croply Smart Contract
;; A contract for managing seasonal farming cycles with crop yields

;; Error constants
(define-constant ERR-NOT-FARMER (err u100))
(define-constant ERR-INVALID-SEASON (err u101))
(define-constant ERR-SEASON-NOT-GROWING (err u102))
(define-constant ERR-INSUFFICIENT-SEEDS (err u103))
(define-constant ERR-CROP-NOT-FOUND (err u104))
(define-constant ERR-INVALID-YIELD (err u105))
(define-constant ERR-SEASON-ALREADY-PLANTED (err u106))
(define-constant ERR-INVALID-GROWING-TIME (err u107))

;; Farm owner
(define-constant FARM-OWNER tx-sender)

;; Data variables
(define-data-var current-season uint u0)
(define-data-var growing-period uint u144) ;; Default 144 blocks (~24 hours)

;; Data maps
(define-map seasons
  uint
  {
    planting-height: uint,
    harvest-height: uint,
    total-yield: uint,
    is-growing: bool,
    farmers-count: uint
  }
)

(define-map farmer-crops
  {season: uint, farmer: principal}
  {
    seed-amount: uint,
    planted-at: uint,
    is-growing: bool
  }
)

(define-map farmer-season-harvests
  {season: uint, farmer: principal}
  uint
)

(define-map season-farmers
  uint
  (list 1000 principal)
)

;; Read-only functions

;; Get current season information
(define-read-only (get-current-season)
  (var-get current-season)
)

;; Get season details
(define-read-only (get-season-info (season uint))
  (map-get? seasons season)
)

;; Get farmer crop for specific season
(define-read-only (get-farmer-crop (season uint) (farmer principal))
  (map-get? farmer-crops {season: season, farmer: farmer})
)

;; Get farmer harvest total for season
(define-read-only (get-farmer-harvest-total (season uint) (farmer principal))
  (default-to u0 (map-get? farmer-season-harvests {season: season, farmer: farmer}))
)

;; Check if season is growing
(define-read-only (is-season-growing (season uint))
  (match (map-get? seasons season)
    season-data
    (and 
      (get is-growing season-data)
      (>= stacks-block-height (get planting-height season-data))
      (<= stacks-block-height (get harvest-height season-data))
    )
    false
  )
)

;; Get growing period
(define-read-only (get-growing-period)
  (var-get growing-period)
)

;; Check if farmer participated in season
(define-read-only (has-farmer-planted (season uint) (farmer principal))
  (is-some (map-get? farmer-crops {season: season, farmer: farmer}))
)

;; Public functions

;; Start a new growing season
(define-public (start-season (season uint) (duration uint))
  (begin
    (asserts! (is-eq tx-sender FARM-OWNER) ERR-NOT-FARMER)
    (asserts! (> duration u0) ERR-INVALID-GROWING-TIME)
    (asserts! (is-none (map-get? seasons season)) ERR-SEASON-ALREADY-PLANTED)
    
    (let ((planting-height stacks-block-height)
          (harvest-height (+ stacks-block-height duration)))
      
      (map-set seasons season
        {
          planting-height: planting-height,
          harvest-height: harvest-height,
          total-yield: u0,
          is-growing: true,
          farmers-count: u0
        }
      )
      
      (var-set current-season season)
      (ok season)
    )
  )
)

;; Plant seeds in current season
(define-public (plant-seeds (seed-amount uint))
  (let ((current-season-id (var-get current-season)))
    (begin
      (asserts! (> seed-amount u0) ERR-INVALID-YIELD)
      (asserts! (is-season-growing current-season-id) ERR-SEASON-NOT-GROWING)
      
      (let ((existing-crop (map-get? farmer-crops {season: current-season-id, farmer: tx-sender}))
            (current-harvest (get-farmer-harvest-total current-season-id tx-sender))
            (season-data (unwrap! (map-get? seasons current-season-id) ERR-INVALID-SEASON)))
        
        ;; Update farmer crop
        (map-set farmer-crops 
          {season: current-season-id, farmer: tx-sender}
          {
            seed-amount: seed-amount,
            planted-at: stacks-block-height,
            is-growing: true
          }
        )
        
        ;; Update farmer harvest total
        (map-set farmer-season-harvests
          {season: current-season-id, farmer: tx-sender}
          (+ current-harvest seed-amount)
        )
        
        ;; Update season data
        (map-set seasons current-season-id
          (merge season-data
            {
              total-yield: (+ (get total-yield season-data) seed-amount),
              farmers-count: (if (is-none existing-crop)
                            (+ (get farmers-count season-data) u1)
                            (get farmers-count season-data))
            }
          )
        )
        
        (ok seed-amount)
      )
    )
  )
)

;; Uproot crops from current season
(define-public (uproot-crops)
  (let ((current-season-id (var-get current-season)))
    (begin
      (asserts! (is-season-growing current-season-id) ERR-SEASON-NOT-GROWING)
      
      (let ((farmer-crop (unwrap! (map-get? farmer-crops {season: current-season-id, farmer: tx-sender}) ERR-CROP-NOT-FOUND))
            (season-data (unwrap! (map-get? seasons current-season-id) ERR-INVALID-SEASON))
            (crop-amount (get seed-amount farmer-crop)))
        
        ;; Remove farmer crop
        (map-delete farmer-crops {season: current-season-id, farmer: tx-sender})
        
        ;; Update season data
        (map-set seasons current-season-id
          (merge season-data
            {
              total-yield: (- (get total-yield season-data) crop-amount),
              farmers-count: (- (get farmers-count season-data) u1)
            }
          )
        )
        
        (ok crop-amount)
      )
    )
  )
)

;; End current season and prepare for next
(define-public (end-season)
  (begin
    (asserts! (is-eq tx-sender FARM-OWNER) ERR-NOT-FARMER)
    
    (let ((current-season-id (var-get current-season))
          (season-data (unwrap! (map-get? seasons current-season-id) ERR-INVALID-SEASON)))
      
      ;; Mark current season as not growing
      (map-set seasons current-season-id
        (merge season-data {is-growing: false})
      )
      
      (ok current-season-id)
    )
  )
)

;; Update growing period (only farm owner)
(define-public (set-growing-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender FARM-OWNER) ERR-NOT-FARMER)
    (asserts! (> new-period u0) ERR-INVALID-GROWING-TIME)
    
    (var-set growing-period new-period)
    (ok new-period)
  )
)

;; Batch plant multiple seed types (efficient farming)
(define-public (batch-plant-seeds (seed-amounts (list 100 uint)))
  (let ((current-season-id (var-get current-season)))
    (begin
      (asserts! (is-season-growing current-season-id) ERR-SEASON-NOT-GROWING)
      
      (let ((total-seeds (fold + seed-amounts u0)))
        (asserts! (> total-seeds u0) ERR-INVALID-YIELD)
        
        ;; Plant all seeds as one crop
        (plant-seeds total-seeds)
      )
    )
  )
)

;; Get season harvest statistics
(define-read-only (get-season-stats (season uint))
  (match (map-get? seasons season)
    season-data
    (ok {
      season: season,
      planting-height: (get planting-height season-data),
      harvest-height: (get harvest-height season-data),
      total-yield: (get total-yield season-data),
      farmers-count: (get farmers-count season-data),
      is-growing: (get is-growing season-data),
      blocks-until-harvest: (if (get is-growing season-data)
                         (if (> (get harvest-height season-data) stacks-block-height)
                           (- (get harvest-height season-data) stacks-block-height)
                           u0)
                         u0)
    })
    ERR-INVALID-SEASON
  )
)

;; Initialize farm with first season
(define-public (initialize-farm)
  (begin
    (asserts! (is-eq tx-sender FARM-OWNER) ERR-NOT-FARMER)
    (asserts! (is-eq (var-get current-season) u0) ERR-SEASON-ALREADY-PLANTED)
    
    (start-season u1 (var-get growing-period))
  )
)