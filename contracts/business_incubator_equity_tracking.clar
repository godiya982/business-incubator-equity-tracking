;; title: business_incubator_equity_tracking
;; version: 1.0.0
;; summary: Smart contract for Business Incubator Equity Tracking

;; Error constants
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-EQUITY u400)
(define-constant ERR-STARTUP-EXISTS u409)

;; Data structures
(define-map startups
  { startup-id: uint }
  {
    founder: principal,
    name: (string-ascii 64),
    equity-total: uint,
    created-block: uint,
    status: (string-ascii 16)
  }
)

(define-map investor-holdings
  { startup-id: uint, investor: principal }
  {
    equity-percentage: uint,
    investment-amount: uint,
    invested-block: uint
  }
)

(define-map incubator-admin
  { admin: principal }
  { authorized: bool }
)

(define-data-var startup-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Initialize contract owner
(map-set incubator-admin { admin: tx-sender } { authorized: true })

;; Register a new startup
(define-public (register-startup (startup-id uint) (name (string-ascii 64)) (founder principal) (initial-equity uint))
  (let ((caller tx-sender))
    (if (is-eq (get authorized (default-to { authorized: false } (map-get? incubator-admin { admin: caller }))) true)
      (if (> initial-equity u0)
        (begin
          (map-set startups
            { startup-id: startup-id }
            {
              founder: founder,
              name: name,
              equity-total: initial-equity,
              created-block: burn-block-height,
              status: "active"
            }
          )
          (var-set startup-counter (+ (var-get startup-counter) u1))
          (ok u200)
        )
        (err ERR-INVALID-EQUITY)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

;; Record investor equity stake
(define-public (add-investor-stake (startup-id uint) (investor principal) (equity-percentage uint) (investment-amount uint))
  (let ((startup (map-get? startups { startup-id: startup-id })))
    (if (is-some startup)
      (if (and (> equity-percentage u0) (<= equity-percentage u100))
        (begin
          (map-set investor-holdings
            { startup-id: startup-id, investor: investor }
            {
              equity-percentage: equity-percentage,
              investment-amount: investment-amount,
              invested-block: burn-block-height
            }
          )
          (ok u201)
        )
        (err ERR-INVALID-EQUITY)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Update startup status
(define-public (update-startup-status (startup-id uint) (new-status (string-ascii 16)))
  (let ((startup (map-get? startups { startup-id: startup-id })) (caller tx-sender))
    (if (is-some startup)
      (if (is-eq caller (get founder (unwrap! startup (err ERR-NOT-FOUND))))
        (begin
          (map-set startups
            { startup-id: startup-id }
            (merge (unwrap! startup (err ERR-NOT-FOUND)) { status: new-status })
          )
          (ok u202)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Authorize admin
(define-public (set-admin-authorization (admin principal) (authorized bool))
  (let ((caller tx-sender))
    (if (is-eq caller (var-get contract-owner))
      (begin
        (map-set incubator-admin { admin: admin } { authorized: authorized })
        (ok u203)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

;; Query startup details
(define-read-only (get-startup (startup-id uint))
  (map-get? startups { startup-id: startup-id })
)

;; Query investor holdings
(define-read-only (get-investor-stake (startup-id uint) (investor principal))
  (map-get? investor-holdings { startup-id: startup-id, investor: investor })
)

;; Get total registered startups
(define-read-only (get-total-startups)
  (ok (var-get startup-counter))
)
