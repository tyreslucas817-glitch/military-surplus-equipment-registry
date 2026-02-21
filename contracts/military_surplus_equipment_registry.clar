;; title: military_surplus_equipment_registry
;; version: 1.0.0
;; summary: Smart contract for Military Surplus Equipment Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-QUANTITY u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map equipment
  { equipment-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    quantity: uint,
    condition: (string-ascii 20),
    location: (string-ascii 100),
    registered-at: uint,
    registered-by: principal,
    available: bool
  }
)

(define-map equipment-listings
  { listing-id: uint }
  {
    equipment-id: uint,
    price-per-unit: uint,
    units-available: uint,
    listing-date: uint
  }
)

(define-data-var equipment-counter uint u0)
(define-data-var listing-counter uint u0)

(define-public (register-equipment (name (string-ascii 100)) (category (string-ascii 50)) (quantity uint) (condition (string-ascii 20)) (location (string-ascii 100)))
  (let
    ((new-id (+ (var-get equipment-counter) u1)))
    (if (> quantity u0)
      (begin
        (map-set equipment
          { equipment-id: new-id }
          {
            name: name,
            category: category,
            quantity: quantity,
            condition: condition,
            location: location,
            registered-at: burn-block-height,
            registered-by: tx-sender,
            available: true
          }
        )
        (var-set equipment-counter new-id)
        (ok new-id)
      )
      (err ERR-INVALID-QUANTITY)
    )
  )
)

(define-public (update-equipment-quantity (equipment-id uint) (new-quantity uint))
  (let
    ((equipment-data (map-get? equipment { equipment-id: equipment-id })))
    (match equipment-data
      equipment-entry
        (if (is-eq (get registered-by equipment-entry) tx-sender)
          (begin
            (map-set equipment
              { equipment-id: equipment-id }
              (merge equipment-entry { quantity: new-quantity })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (create-listing (equipment-id uint) (price-per-unit uint) (units-available uint))
  (let
    ((equipment-data (map-get? equipment { equipment-id: equipment-id }))
     (new-listing-id (+ (var-get listing-counter) u1)))
    (match equipment-data
      equipment-entry
        (if (and (is-eq (get registered-by equipment-entry) tx-sender) (> units-available u0))
          (begin
            (map-set equipment-listings
              { listing-id: new-listing-id }
              {
                equipment-id: equipment-id,
                price-per-unit: price-per-unit,
                units-available: units-available,
                listing-date: burn-block-height
              }
            )
            (var-set listing-counter new-listing-id)
            (ok new-listing-id)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (mark-equipment-unavailable (equipment-id uint))
  (let
    ((equipment-data (map-get? equipment { equipment-id: equipment-id })))
    (match equipment-data
      equipment-entry
        (if (is-eq (get registered-by equipment-entry) tx-sender)
          (begin
            (map-set equipment
              { equipment-id: equipment-id }
              (merge equipment-entry { available: false })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-listing (listing-id uint))
  (map-get? equipment-listings { listing-id: listing-id })
)

(define-read-only (get-equipment-counter)
  (ok (var-get equipment-counter))
)
