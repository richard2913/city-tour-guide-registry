;; title: city_tour_guide_registry
;; version: 1.0.0
;; summary: Smart contract for City Tour Guide Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var next-guide-id uint u1)

(define-map guides
  { guide-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    city: (string-ascii 50),
    rating: uint,
    tours-completed: uint,
    created-at: uint,
    verified: bool
  }
)

(define-map guide-by-owner
  { owner: principal }
  { guide-id: uint }
)

(define-map tour-reviews
  { review-id: uint }
  {
    guide-id: uint,
    reviewer: principal,
    rating: uint,
    comment: (string-ascii 200),
    created-at: uint
  }
)

(define-data-var next-review-id uint u1)

(define-public (register-guide (name (string-ascii 100)) (city (string-ascii 50)))
  (let ((guide-id (var-get next-guide-id)))
    (if (is-some (map-get? guide-by-owner { owner: tx-sender }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set guides
          { guide-id: guide-id }
          {
            owner: tx-sender,
            name: name,
            city: city,
            rating: u0,
            tours-completed: u0,
            created-at: burn-block-height,
            verified: false
          }
        )
        (map-set guide-by-owner { owner: tx-sender } { guide-id: guide-id })
        (var-set next-guide-id (+ guide-id u1))
        (ok guide-id)
      )
    )
  )
)

(define-public (verify-guide (guide-id uint))
  (if (not (is-eq tx-sender CONTRACT-OWNER))
    (err ERR-UNAUTHORIZED)
    (match (map-get? guides { guide-id: guide-id })
      guide (begin
        (map-set guides
          { guide-id: guide-id }
          (merge guide { verified: true })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (complete-tour (guide-id uint))
  (match (map-get? guides { guide-id: guide-id })
    guide (begin
      (if (not (is-eq tx-sender (get owner guide)))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set guides
            { guide-id: guide-id }
            (merge guide { tours-completed: (+ (get tours-completed guide) u1) })
          )
          (ok (get tours-completed guide))
        )
      )
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (submit-review (guide-id uint) (rating uint) (comment (string-ascii 200)))
  (if (or (> rating u5) (is-eq rating u0))
    (err ERR-INVALID-INPUT)
    (match (map-get? guides { guide-id: guide-id })
      guide (let ((review-id (var-get next-review-id)))
        (map-set tour-reviews
          { review-id: review-id }
          {
            guide-id: guide-id,
            reviewer: tx-sender,
            rating: rating,
            comment: comment,
            created-at: burn-block-height
          }
        )
        (var-set next-review-id (+ review-id u1))
        (ok review-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-guide (guide-id uint))
  (map-get? guides { guide-id: guide-id })
)

(define-read-only (get-guide-by-owner (owner principal))
  (map-get? guide-by-owner { owner: owner })
)

(define-read-only (get-review (review-id uint))
  (map-get? tour-reviews { review-id: review-id })
)
