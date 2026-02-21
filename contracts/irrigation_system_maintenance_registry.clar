;; title: irrigation_system_maintenance_registry
;; version: 1.0.0
;; summary: Smart contract for Irrigation System Maintenance Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var contract-owner principal tx-sender)
(define-data-var next-system-id uint u1)

(define-map systems
  { system-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    status: (string-ascii 20),
    created-at: uint,
    last-maintained: uint
  }
)

(define-map maintenance-records
  { record-id: uint, system-id: uint }
  {
    performed-by: principal,
    maintenance-type: (string-ascii 50),
    cost: uint,
    completed-at: uint,
    notes: (string-ascii 200)
  }
)

(define-map system-maintenance-count
  { system-id: uint }
  { count: uint }
)

(define-read-only (get-system (system-id uint))
  (map-get? systems { system-id: system-id })
)

(define-read-only (get-maintenance-record (record-id uint) (system-id uint))
  (map-get? maintenance-records { record-id: record-id, system-id: system-id })
)

(define-read-only (get-maintenance-count (system-id uint))
  (default-to { count: u0 } (map-get? system-maintenance-count { system-id: system-id }))
)

(define-public (register-system (location (string-ascii 100)))
  (let
    (
      (system-id (var-get next-system-id))
    )
    (map-set systems
      { system-id: system-id }
      {
        owner: tx-sender,
        location: location,
        status: "active",
        created-at: burn-block-height,
        last-maintained: burn-block-height
      }
    )
    (var-set next-system-id (+ system-id u1))
    (ok system-id)
  )
)

(define-public (update-system-status (system-id uint) (new-status (string-ascii 20)))
  (let
    (
      (system (map-get? systems { system-id: system-id }))
    )
    (if (is-none system)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic system)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (ok (map-set systems
          { system-id: system-id }
          (merge (unwrap-panic system) { status: new-status })
        ))
      )
    )
  )
)

(define-public (log-maintenance (system-id uint) (maintenance-type (string-ascii 50)) (cost uint) (notes (string-ascii 200)))
  (let
    (
      (system (map-get? systems { system-id: system-id }))
      (record-id (+ (get count (get-maintenance-count system-id)) u1))
    )
    (if (is-none system)
      (err ERR-NOT-FOUND)
      (begin
        (map-set maintenance-records
          { record-id: record-id, system-id: system-id }
          {
            performed-by: tx-sender,
            maintenance-type: maintenance-type,
            cost: cost,
            completed-at: burn-block-height,
            notes: notes
          }
        )
        (map-set system-maintenance-count
          { system-id: system-id }
          { count: record-id }
        )
        (map-set systems
          { system-id: system-id }
          (merge (unwrap-panic system) { last-maintained: burn-block-height })
        )
        (ok record-id)
      )
    )
  )
)

(define-public (deactivate-system (system-id uint))
  (let
    (
      (system (map-get? systems { system-id: system-id }))
    )
    (if (is-none system)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic system)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (ok (map-set systems
          { system-id: system-id }
          (merge (unwrap-panic system) { status: "inactive" })
        ))
      )
    )
  )
)
