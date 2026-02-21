;; title: pizza_franchise_royalty_distribution
;; version: 1.0.0
;; summary: Smart contract for Pizza Franchise Royalty Distribution

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-AMOUNT u400)
(define-constant ERR-INSUFFICIENT-BALANCE u402)

(define-data-var owner principal tx-sender)
(define-data-var total-royalties-collected uint u0)

(define-map franchises { franchise-id: uint } { owner: principal, location: (string-ascii 100), monthly-revenue: uint, royalty-rate: uint, created-block: uint })

(define-map royalty-payments { franchise-id: uint, payment-id: uint } { amount: uint, timestamp: uint, status: (string-ascii 20) })

(define-map franchise-balances { franchise-id: uint } { balance: uint })

(define-map franchise-payments-count { franchise-id: uint } { count: uint })

(define-public (register-franchise (franchise-id uint) (location (string-ascii 100)) (royalty-rate uint))
  (let ((existing (map-get? franchises { franchise-id: franchise-id })))
    (if (is-some existing)
      (err u409)
      (begin
        (map-set franchises { franchise-id: franchise-id } { owner: tx-sender, location: location, monthly-revenue: u0, royalty-rate: royalty-rate, created-block: burn-block-height })
        (map-set franchise-balances { franchise-id: franchise-id } { balance: u0 })
        (map-set franchise-payments-count { franchise-id: franchise-id } { count: u0 })
        (ok u1)
      )
    )
  )
)

(define-public (record-revenue (franchise-id uint) (amount uint))
  (let ((franchise (map-get? franchises { franchise-id: franchise-id })))
    (if (is-none franchise)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic franchise))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set franchises { franchise-id: franchise-id } (merge (unwrap-panic franchise) { monthly-revenue: (+ (get monthly-revenue (unwrap-panic franchise)) amount) }))
          (ok amount)
        )
      )
    )
  )
)

(define-public (pay-royalty (franchise-id uint) (amount uint))
  (let ((franchise (map-get? franchises { franchise-id: franchise-id })) (current-balance (map-get? franchise-balances { franchise-id: franchise-id })) (payment-count (map-get? franchise-payments-count { franchise-id: franchise-id })))
    (if (is-none franchise)
      (err ERR-NOT-FOUND)
      (if (is-eq amount u0)
        (err ERR-INVALID-AMOUNT)
        (begin
          (map-set franchise-balances { franchise-id: franchise-id } { balance: (+ (get balance (unwrap-panic current-balance)) amount) })
          (let ((new-count (+ (get count (unwrap-panic payment-count)) u1)))
            (map-set royalty-payments { franchise-id: franchise-id, payment-id: new-count } { amount: amount, timestamp: burn-block-height, status: "completed" })
            (map-set franchise-payments-count { franchise-id: franchise-id } { count: new-count })
            (var-set total-royalties-collected (+ (var-get total-royalties-collected) amount))
            (ok amount)
          )
        )
      )
    )
  )
)

(define-public (withdraw-balance (franchise-id uint) (amount uint))
  (let ((franchise (map-get? franchises { franchise-id: franchise-id })) (current-balance (map-get? franchise-balances { franchise-id: franchise-id })))
    (if (is-none franchise)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic franchise))))
        (err ERR-UNAUTHORIZED)
        (if (> amount (get balance (unwrap-panic current-balance)))
          (err ERR-INSUFFICIENT-BALANCE)
          (begin
            (map-set franchise-balances { franchise-id: franchise-id } { balance: (- (get balance (unwrap-panic current-balance)) amount) })
            (ok amount)
          )
        )
      )
    )
  )
)

(define-read-only (get-franchise-details (franchise-id uint))
  (map-get? franchises { franchise-id: franchise-id })
)

(define-read-only (get-franchise-balance (franchise-id uint))
  (map-get? franchise-balances { franchise-id: franchise-id })
)

(define-read-only (get-total-royalties)
  (var-get total-royalties-collected)
)
