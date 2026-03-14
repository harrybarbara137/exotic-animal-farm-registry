;; title: exotic_animal_farm_registry
;; version: 1.0.0
;; summary: Smart contract for Exotic Animal Farm Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-FARM-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map farms
  { farm-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    license-number: (string-ascii 50),
    created-at: uint,
    is-active: bool
  }
)

(define-map animals
  { animal-id: uint }
  {
    farm-id: uint,
    species: (string-ascii 50),
    name: (string-ascii 50),
    age: uint,
    health-status: (string-ascii 30),
    registered-at: uint
  }
)

(define-map farm-counter
  { key: (string-ascii 1) }
  { count: uint }
)

(define-map animal-counter
  { key: (string-ascii 1) }
  { count: uint }
)

(define-data-var total-inspections uint u0)

(define-read-only (get-farm (farm-id uint))
  (map-get? farms { farm-id: farm-id })
)

(define-read-only (get-animal (animal-id uint))
  (map-get? animals { animal-id: animal-id })
)

(define-read-only (get-farm-count)
  (default-to { count: u0 } (map-get? farm-counter { key: "f" }))
)

(define-public (register-farm
  (name (string-ascii 100))
  (location (string-ascii 200))
  (license-number (string-ascii 50))
)
  (let
    (
      (farm-count (get count (get-farm-count)))
      (new-farm-id (+ farm-count u1))
    )
    (map-set farms
      { farm-id: new-farm-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        license-number: license-number,
        created-at: burn-block-height,
        is-active: true
      }
    )
    (map-set farm-counter
      { key: "f" }
      { count: new-farm-id }
    )
    (ok new-farm-id)
  )
)

(define-public (register-animal
  (farm-id uint)
  (species (string-ascii 50))
  (name (string-ascii 50))
  (age uint)
)
  (let
    (
      (farm (map-get? farms { farm-id: farm-id }))
      (animal-count (default-to { count: u0 } (map-get? animal-counter { key: "a" })))
      (new-animal-id (+ (get count animal-count) u1))
    )
    (if (is-none farm)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic farm)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set animals
            { animal-id: new-animal-id }
            {
              farm-id: farm-id,
              species: species,
              name: name,
              age: age,
              health-status: "healthy",
              registered-at: burn-block-height
            }
          )
          (map-set animal-counter
            { key: "a" }
            { count: new-animal-id }
          )
          (ok new-animal-id)
        )
      )
    )
  )
)

(define-public (update-animal-health
  (animal-id uint)
  (new-status (string-ascii 30))
)
  (let
    (
      (animal (map-get? animals { animal-id: animal-id }))
    )
    (if (is-none animal)
      (err ERR-NOT-FOUND)
      (begin
        (map-set animals
          { animal-id: animal-id }
          (merge (unwrap-panic animal) { health-status: new-status })
        )
        (ok true)
      )
    )
  )
)

(define-public (deactivate-farm (farm-id uint))
  (let
    (
      (farm (map-get? farms { farm-id: farm-id }))
    )
    (if (is-none farm)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic farm)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set farms
            { farm-id: farm-id }
            (merge (unwrap-panic farm) { is-active: false })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (log-inspection (farm-id uint))
  (if (is-none (map-get? farms { farm-id: farm-id }))
    (err ERR-NOT-FOUND)
    (begin
      (var-set total-inspections (+ (var-get total-inspections) u1))
      (ok (var-get total-inspections))
    )
  )
)

(define-read-only (get-total-inspections)
  (var-get total-inspections)
)
