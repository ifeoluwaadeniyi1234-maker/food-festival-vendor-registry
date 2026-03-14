;; title: food_festival_vendor_registry
;; version: 1.0.0
;; summary: Smart contract for Food Festival Vendor Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var vendor-counter uint u0)
(define-data-var festival-active bool true)

(define-map vendors
  { vendor-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    food-type: (string-ascii 50),
    booth-number: uint,
    registration-fee-paid: bool,
    created-at: uint,
    rating: uint
  }
)

(define-map vendor-owners
  { owner: principal }
  { vendor-id: uint }
)

(define-map booth-assignments
  { booth-number: uint }
  { vendor-id: uint }
)

(define-read-only (get-vendor (vendor-id uint))
  (map-get? vendors { vendor-id: vendor-id })
)

(define-read-only (get-vendor-by-owner (owner principal))
  (map-get? vendor-owners { owner: owner })
)

(define-read-only (is-booth-available (booth-number uint))
  (is-none (map-get? booth-assignments { booth-number: booth-number }))
)

(define-public (register-vendor (name (string-ascii 100)) (food-type (string-ascii 50)) (booth-number uint))
  (let ((vendor-id (var-get vendor-counter)))
    (asserts! (var-get festival-active) (err u500))
    (asserts! (is-booth-available booth-number) (err ERR-ALREADY-EXISTS))
    (asserts! (is-none (map-get? vendor-owners { owner: tx-sender })) (err ERR-ALREADY-EXISTS))
    (map-set vendors
      { vendor-id: vendor-id }
      {
        name: name,
        owner: tx-sender,
        food-type: food-type,
        booth-number: booth-number,
        registration-fee-paid: false,
        created-at: burn-block-height,
        rating: u0
      }
    )
    (map-set vendor-owners { owner: tx-sender } { vendor-id: vendor-id })
    (map-set booth-assignments { booth-number: booth-number } { vendor-id: vendor-id })
    (var-set vendor-counter (+ vendor-id u1))
    (ok vendor-id)
  )
)

(define-public (confirm-payment (vendor-id uint))
  (let ((vendor (unwrap! (map-get? vendors { vendor-id: vendor-id }) (err ERR-NOT-FOUND))))
    (asserts! (is-eq (get owner vendor) tx-sender) (err ERR-UNAUTHORIZED))
    (map-set vendors
      { vendor-id: vendor-id }
      (merge vendor { registration-fee-paid: true })
    )
    (ok true)
  )
)

(define-public (update-rating (vendor-id uint) (new-rating uint))
  (let ((vendor (unwrap! (map-get? vendors { vendor-id: vendor-id }) (err ERR-NOT-FOUND))))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (asserts! (<= new-rating u5) (err ERR-INVALID-INPUT))
    (map-set vendors
      { vendor-id: vendor-id }
      (merge vendor { rating: new-rating })
    )
    (ok true)
  )
)

(define-public (remove-vendor (vendor-id uint))
  (let ((vendor (unwrap! (map-get? vendors { vendor-id: vendor-id }) (err ERR-NOT-FOUND))))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (map-delete vendors { vendor-id: vendor-id })
    (map-delete vendor-owners { owner: (get owner vendor) })
    (map-delete booth-assignments { booth-number: (get booth-number vendor) })
    (ok true)
  )
)

(define-public (toggle-festival-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (var-set festival-active (not (var-get festival-active)))
    (ok (var-get festival-active))
  )
)
