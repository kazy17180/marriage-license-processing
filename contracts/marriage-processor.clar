;; marriage-processor
;; Processes marriage licenses with ceremony scheduling and certificate issuance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-waiting-period (err u105))
(define-constant err-ceremony-not-completed (err u106))
(define-constant err-invalid-partner (err u107))

;; Application status
(define-constant status-pending "pending")
(define-constant status-approved "approved")
(define-constant status-ceremony-scheduled "scheduled")
(define-constant status-ceremony-completed "completed")
(define-constant status-certificate-issued "issued")
(define-constant status-denied "denied")

;; Waiting period (3 days = 432 blocks at 10 min/block)
(define-constant waiting-period-blocks u432)

;; Data Variables
(define-data-var next-application-id uint u1)
(define-data-var next-certificate-id uint u1)

;; Data Maps

;; Marriage license applications
(define-map applications
  { application-id: uint }
  {
    partner-1: principal,
    partner-2: principal,
    partner-1-name: (string-utf8 100),
    partner-2-name: (string-utf8 100),
    submitted-at: uint,
    approved-at: (optional uint),
    status: (string-ascii 20),
    denied-reason: (optional (string-utf8 256))
  }
)

;; Ceremony details
(define-map ceremonies
  { application-id: uint }
  {
    ceremony-date: uint,
    officiant: principal,
    scheduled-at: uint,
    completed: bool,
    completed-at: (optional uint),
    location: (optional (string-utf8 200))
  }
)

;; Marriage certificates
(define-map certificates
  { certificate-id: uint }
  {
    application-id: uint,
    partner-1: principal,
    partner-2: principal,
    partner-1-name: (string-utf8 100),
    partner-2-name: (string-utf8 100),
    certificate-number: (string-ascii 50),
    issued-at: uint,
    issued-by: principal
  }
)

;; Application to certificate mapping
(define-map application-to-certificate
  { application-id: uint }
  { certificate-id: uint }
)

;; Certificate number to ID mapping
(define-map certificate-number-to-id
  { certificate-number: (string-ascii 50) }
  { certificate-id: uint }
)

;; Authorized officiants
(define-map officiants
  { officiant: principal }
  { 
    authorized: bool,
    name: (string-utf8 100),
    registered-at: uint
  }
)

;; Partner to applications (track marriages)
(define-map partner-applications
  { partner: principal, application-id: uint }
  { exists: bool }
)

;; Read-only functions

(define-read-only (get-application (application-id uint))
  (map-get? applications { application-id: application-id })
)

(define-read-only (get-ceremony (application-id uint))
  (map-get? ceremonies { application-id: application-id })
)

(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates { certificate-id: certificate-id })
)

(define-read-only (get-certificate-by-number (certificate-number (string-ascii 50)))
  (match (map-get? certificate-number-to-id { certificate-number: certificate-number })
    entry (map-get? certificates { certificate-id: (get certificate-id entry) })
    none)
)

(define-read-only (get-certificate-by-application (application-id uint))
  (match (map-get? application-to-certificate { application-id: application-id })
    entry (map-get? certificates { certificate-id: (get certificate-id entry) })
    none)
)

(define-read-only (is-officiant-authorized (officiant principal))
  (default-to false
    (get authorized (map-get? officiants { officiant: officiant })))
)

(define-read-only (get-officiant-info (officiant principal))
  (map-get? officiants { officiant: officiant })
)

(define-read-only (can-issue-certificate (application-id uint))
  (match (map-get? applications { application-id: application-id })
    app
      (match (map-get? ceremonies { application-id: application-id })
        ceremony
          (and
            (is-eq (get status app) status-ceremony-completed)
            (get completed ceremony))
        false)
    false)
)

(define-read-only (get-next-application-id)
  (var-get next-application-id)
)

(define-read-only (get-next-certificate-id)
  (var-get next-certificate-id)
)

;; Private functions

(define-private (generate-certificate-number (certificate-id uint))
  (unwrap-panic (as-max-len? 
    (concat "CERT-" (unwrap-panic (as-max-len? (int-to-ascii certificate-id) u50))) 
    u50))
)

(define-private (check-waiting-period (approved-at uint))
  (>= stacks-block-height (+ approved-at waiting-period-blocks))
)

;; Public functions

;; Register an officiant (admin only)
(define-public (register-officiant (officiant principal) (name (string-utf8 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set officiants
      { officiant: officiant }
      {
        authorized: true,
        name: name,
        registered-at: stacks-block-height
      })
    (ok true))
)

;; Revoke officiant authorization (admin only)
(define-public (revoke-officiant (officiant principal))
  (let
    ((officiant-info (unwrap! (map-get? officiants { officiant: officiant }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set officiants
      { officiant: officiant }
      (merge officiant-info { authorized: false }))
    (ok true))
)

;; Submit marriage license application
(define-public (submit-application
    (partner-1 principal)
    (partner-2 principal)
    (partner-1-name (string-utf8 100))
    (partner-2-name (string-utf8 100))
  )
  (let
    ((application-id (var-get next-application-id)))
    
    ;; Validate partners are different
    (asserts! (not (is-eq partner-1 partner-2)) err-invalid-partner)
    
    ;; Verify one of the partners is the sender
    (asserts! (or (is-eq tx-sender partner-1) (is-eq tx-sender partner-2)) err-unauthorized)
    
    (map-set applications
      { application-id: application-id }
      {
        partner-1: partner-1,
        partner-2: partner-2,
        partner-1-name: partner-1-name,
        partner-2-name: partner-2-name,
        submitted-at: stacks-block-height,
        approved-at: none,
        status: status-pending,
        denied-reason: none
      })
    
    ;; Track applications for both partners
    (map-set partner-applications
      { partner: partner-1, application-id: application-id }
      { exists: true })
    (map-set partner-applications
      { partner: partner-2, application-id: application-id }
      { exists: true })
    
    (var-set next-application-id (+ application-id u1))
    (ok application-id))
)

;; Approve application (admin only)
(define-public (approve-application (application-id uint))
  (let
    ((application (unwrap! (map-get? applications { application-id: application-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status application) status-pending) err-invalid-status)
    
    (map-set applications
      { application-id: application-id }
      (merge application {
        status: status-approved,
        approved-at: (some stacks-block-height)
      }))
    (ok true))
)

;; Deny application (admin only)
(define-public (deny-application (application-id uint) (reason (string-utf8 256)))
  (let
    ((application (unwrap! (map-get? applications { application-id: application-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status application) status-pending) err-invalid-status)
    
    (map-set applications
      { application-id: application-id }
      (merge application {
        status: status-denied,
        denied-reason: (some reason)
      }))
    (ok true))
)

;; Schedule ceremony (admin only)
(define-public (schedule-ceremony
    (application-id uint)
    (ceremony-date uint)
    (officiant principal)
    (location (string-utf8 200))
  )
  (let
    ((application (unwrap! (map-get? applications { application-id: application-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status application) status-approved) err-invalid-status)
    (asserts! (is-officiant-authorized officiant) err-unauthorized)
    
    ;; Check waiting period has passed
    (asserts! (check-waiting-period (unwrap! (get approved-at application) err-invalid-status)) err-waiting-period)
    
    (map-set ceremonies
      { application-id: application-id }
      {
        ceremony-date: ceremony-date,
        officiant: officiant,
        scheduled-at: stacks-block-height,
        completed: false,
        completed-at: none,
        location: (some location)
      })
    
    (map-set applications
      { application-id: application-id }
      (merge application { status: status-ceremony-scheduled }))
    
    (ok true))
)

;; Record ceremony completion (officiant or admin)
(define-public (complete-ceremony (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (ceremony (unwrap! (map-get? ceremonies { application-id: application-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-eq tx-sender (get officiant ceremony)))
              err-unauthorized)
    (asserts! (is-eq (get status application) status-ceremony-scheduled) err-invalid-status)
    (asserts! (not (get completed ceremony)) err-invalid-status)
    
    (map-set ceremonies
      { application-id: application-id }
      (merge ceremony {
        completed: true,
        completed-at: (some stacks-block-height)
      }))
    
    (map-set applications
      { application-id: application-id }
      (merge application { status: status-ceremony-completed }))
    
    (ok true))
)

;; Issue marriage certificate (admin only)
(define-public (issue-certificate (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (ceremony (unwrap! (map-get? ceremonies { application-id: application-id }) err-not-found))
      (certificate-id (var-get next-certificate-id))
      (certificate-number (generate-certificate-number certificate-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status application) status-ceremony-completed) err-ceremony-not-completed)
    (asserts! (get completed ceremony) err-ceremony-not-completed)
    
    ;; Check certificate not already issued
    (asserts! (is-none (map-get? application-to-certificate { application-id: application-id })) err-already-exists)
    
    (map-set certificates
      { certificate-id: certificate-id }
      {
        application-id: application-id,
        partner-1: (get partner-1 application),
        partner-2: (get partner-2 application),
        partner-1-name: (get partner-1-name application),
        partner-2-name: (get partner-2-name application),
        certificate-number: certificate-number,
        issued-at: stacks-block-height,
        issued-by: tx-sender
      })
    
    (map-set application-to-certificate
      { application-id: application-id }
      { certificate-id: certificate-id })
    
    (map-set certificate-number-to-id
      { certificate-number: certificate-number }
      { certificate-id: certificate-id })
    
    (map-set applications
      { application-id: application-id }
      (merge application { status: status-certificate-issued }))
    
    (var-set next-certificate-id (+ certificate-id u1))
    (ok certificate-id))
)
