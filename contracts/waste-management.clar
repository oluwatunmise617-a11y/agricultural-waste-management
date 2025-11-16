(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1001))
(define-constant ERR_INVALID_ID (err u1002))
(define-constant ERR_WASTE_TYPE_EXISTS (err u1003))
(define-constant ERR_INSUFFICIENT_FUNDS (err u1004))

(define-map waste-types
  { waste-id: uint }
  {
    waste-name: (string-ascii 64),
    characteristics: (string-ascii 256),
    treatment-method: (string-ascii 128),
    regulatory-level: uint,
    sustainability-score: uint,
    created-by: principal,
    created-at: uint
  }
)

(define-map disposal-records
  { record-id: uint }
  {
    waste-id: uint,
    volume: uint,
    disposal-date: uint,
    location: (string-ascii 128),
    cost: uint,
    compliance-verified: bool,
    disposed-by: principal
  }
)

(define-map consultants
  { consultant-id: uint }
  {
    name: (string-ascii 64),
    expertise: (string-ascii 128),
    active: bool,
    total-consultations: uint,
    verified: bool,
    joined-at: uint
  }
)

(define-data-var next-waste-id uint u0)
(define-data-var next-record-id uint u0)
(define-data-var next-consultant-id uint u0)
(define-data-var total-waste-disposed uint u0)
(define-data-var total-compliance-checks uint u0)

(define-public (register-waste-type (waste-name (string-ascii 64)) (characteristics (string-ascii 256)) (treatment-method (string-ascii 128)) (regulatory-level uint) (sustainability-score uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (and (> sustainability-score u0) (<= sustainability-score u100)) (err u1005))
    (let ((waste-id (var-get next-waste-id)))
      (map-set waste-types
        { waste-id: waste-id }
        {
          waste-name: waste-name,
          characteristics: characteristics,
          treatment-method: treatment-method,
          regulatory-level: regulatory-level,
          sustainability-score: sustainability-score,
          created-by: tx-sender,
          created-at: u0
        }
      )
      (var-set next-waste-id (+ waste-id u1))
      (ok waste-id)
    )
  )
)

(define-public (record-disposal (waste-id uint) (volume uint) (location (string-ascii 128)) (cost uint))
  (begin
    (asserts! (is-some (map-get? waste-types { waste-id: waste-id })) ERR_INVALID_ID)
    (asserts! (> volume u0) (err u1006))
    (let ((record-id (var-get next-record-id)))
      (map-set disposal-records
        { record-id: record-id }
        {
          waste-id: waste-id,
          volume: volume,
          disposal-date: u0,
          location: location,
          cost: cost,
          compliance-verified: false,
          disposed-by: tx-sender
        }
      )
      (var-set next-record-id (+ record-id u1))
      (var-set total-waste-disposed (+ (var-get total-waste-disposed) volume))
      (ok record-id)
    )
  )
)

(define-public (verify-compliance (record-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (let ((record (map-get? disposal-records { record-id: record-id })))
      (asserts! (is-some record) ERR_INVALID_ID)
      (let ((unwrapped-record (unwrap! record ERR_INVALID_ID)))
        (map-set disposal-records
          { record-id: record-id }
          (merge unwrapped-record { compliance-verified: true })
        )
        (var-set total-compliance-checks (+ (var-get total-compliance-checks) u1))
        (ok true)
      )
    )
  )
)

(define-public (register-consultant (name (string-ascii 64)) (expertise (string-ascii 128)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (let ((consultant-id (var-get next-consultant-id)))
      (map-set consultants
        { consultant-id: consultant-id }
        {
          name: name,
          expertise: expertise,
          active: true,
          total-consultations: u0,
          verified: true,
          joined-at: u0
        }
      )
      (var-set next-consultant-id (+ consultant-id u1))
      (ok consultant-id)
    )
  )
)

(define-read-only (get-waste-type (waste-id uint))
  (map-get? waste-types { waste-id: waste-id })
)

(define-read-only (get-disposal-record (record-id uint))
  (map-get? disposal-records { record-id: record-id })
)

(define-read-only (get-consultant (consultant-id uint))
  (map-get? consultants { consultant-id: consultant-id })
)

(define-read-only (get-stats)
  {
    total-waste-types: (var-get next-waste-id),
    total-disposal-records: (var-get next-record-id),
    total-waste-disposed: (var-get total-waste-disposed),
    total-consultants: (var-get next-consultant-id),
    compliance-checks: (var-get total-compliance-checks)
  }
)

