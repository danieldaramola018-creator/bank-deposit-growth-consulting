(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-strategy-not-found (err u102))
(define-constant err-invalid-market-conditions (err u103))

(define-data-var strategy-counter uint u0)

(define-map strategies
  { strategy-id: uint }
  {
    consultant: principal,
    market-segment: (string-ascii 50),
    target-deposit-growth: uint,
    current-deposits: uint,
    pricing-tier: uint,
    campaign-status: (string-ascii 20)
  }
)

(define-map campaign-metrics
  { strategy-id: uint, campaign-id: uint }
  {
    impressions: uint,
    conversions: uint,
    cost-per-acquisition: uint,
    roi-percentage: uint
  }
)

(define-public (register-strategy
  (market-segment (string-ascii 50))
  (target-growth uint)
  (current-deposits uint)
  (pricing-tier uint))
  (let ((strategy-id (var-get strategy-counter)))
    (asserts! (> target-growth u0) err-invalid-amount)
    (asserts! (>= current-deposits u0) err-invalid-amount)
    (asserts! (and (>= pricing-tier u1) (<= pricing-tier u5)) err-invalid-market-conditions)
    (map-set strategies
      { strategy-id: strategy-id }
      {
        consultant: tx-sender,
        market-segment: market-segment,
        target-deposit-growth: target-growth,
        current-deposits: current-deposits,
        pricing-tier: pricing-tier,
        campaign-status: "active"
      }
    )
    (var-set strategy-counter (+ strategy-id u1))
    (ok strategy-id)
  )
)

(define-public (record-campaign-performance
  (strategy-id uint)
  (campaign-id uint)
  (impressions uint)
  (conversions uint)
  (cost-per-acq uint)
  (roi uint))
  (let ((strategy (map-get? strategies { strategy-id: strategy-id })))
    (asserts! (is-some strategy) err-strategy-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic strategy))) err-unauthorized)
    (asserts! (> impressions u0) err-invalid-amount)
    (map-set campaign-metrics
      { strategy-id: strategy-id, campaign-id: campaign-id }
      {
        impressions: impressions,
        conversions: conversions,
        cost-per-acquisition: cost-per-acq,
        roi-percentage: roi
      }
    )
    (ok true)
  )
)

(define-public (update-deposit-growth
  (strategy-id uint)
  (new-deposit-amount uint))
  (let ((strategy (map-get? strategies { strategy-id: strategy-id })))
    (asserts! (is-some strategy) err-strategy-not-found)
    (asserts! (is-eq tx-sender (get consultant (unwrap-panic strategy))) err-unauthorized)
    (asserts! (>= new-deposit-amount u0) err-invalid-amount)
    (map-set strategies
      { strategy-id: strategy-id }
      (merge (unwrap-panic strategy) { current-deposits: new-deposit-amount })
    )
    (ok true)
  )
)

(define-read-only (get-strategy (strategy-id uint))
  (map-get? strategies { strategy-id: strategy-id })
)

(define-read-only (get-campaign-metrics
  (strategy-id uint)
  (campaign-id uint))
  (map-get? campaign-metrics { strategy-id: strategy-id, campaign-id: campaign-id })
)

(define-read-only (get-strategy-counter)
  (var-get strategy-counter)
)
