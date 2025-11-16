
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u1001))
(define-constant ERR-INVALID-AUDIT (err u1002))
(define-constant ERR-INVALID-SCORE (err u1003))
(define-constant ERR-NOT-FOUND (err u1004))

(define-map websites
  { website-id: uint }
  {
    url: (string-ascii 128),
    agency-name: (string-ascii 64),
    wcag-compliance-level: (string-ascii 8),
    accessibility-score: uint,
    last-audit-date: uint,
    audit-status: (string-ascii 10),
    active: bool
  }
)

(define-map audit-results
  { audit-id: uint }
  {
    website-id: uint,
    wcag-2-1-aa-compliant: bool,
    wcag-2-1-aaa-compliant: bool,
    critical-issues: uint,
    major-issues: uint,
    minor-issues: uint,
    audit-date: uint,
    auditor-notes: (string-ascii 256)
  }
)

(define-map remediation-plans
  { plan-id: uint }
  {
    website-id: uint,
    audit-id: uint,
    remediation-target-date: uint,
    items-to-fix: uint,
    status: (string-ascii 16),
    created-at: uint
  }
)

(define-map training-records
  { training-id: uint }
  {
    website-id: uint,
    topic: (string-ascii 64),
    participant-count: uint,
    completion-date: uint,
    certification-status: (string-ascii 16)
  }
)

(define-data-var next-website-id uint u0)
(define-data-var next-audit-id uint u0)
(define-data-var next-plan-id uint u0)
(define-data-var next-training-id uint u0)
(define-data-var overall-compliance-rate uint u0)

(define-public (register-website (url (string-ascii 128)) (agency-name (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    
    (let ((website-id (var-get next-website-id)))
      (map-set websites
        { website-id: website-id }
        {
          url: url,
          agency-name: agency-name,
          wcag-compliance-level: "pending ",
          accessibility-score: u0,
          last-audit-date: u0,
          audit-status: "not-audit ",
          active: true
        }
      )
      (var-set next-website-id (+ website-id u1))
      (ok website-id)
    )
  )
)

(define-public (submit-audit-results (website-id uint) (wcag-aa bool) (wcag-aaa bool) (critical uint) (major uint) (minor uint) (notes (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (is-some (map-get? websites { website-id: website-id })) ERR-NOT-FOUND)
    
    (let (
      (website (unwrap! (map-get? websites { website-id: website-id }) ERR-NOT-FOUND))
      (audit-id (var-get next-audit-id))
      (score (if (and wcag-aa wcag-aaa) u100 (if wcag-aa u75 u0)))
    )
      (map-set audit-results
        { audit-id: audit-id }
        {
          website-id: website-id,
          wcag-2-1-aa-compliant: wcag-aa,
          wcag-2-1-aaa-compliant: wcag-aaa,
          critical-issues: critical,
          major-issues: major,
          minor-issues: minor,
          audit-date: burn-block-height,
          auditor-notes: notes
        }
      )
      
      (map-set websites
        { website-id: website-id }
        (merge website
          {
            accessibility-score: score,
            last-audit-date: burn-block-height,
            audit-status: "completed ",
            wcag-compliance-level: (if wcag-aaa "aaa-pass" (if wcag-aa "aa-pass" "none   "))
          }
        )
      )
      
      (var-set next-audit-id (+ audit-id u1))
      (ok audit-id)
    )
  )
)

(define-public (create-remediation-plan (website-id uint) (audit-id uint) (target-date uint) (items uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (is-some (map-get? websites { website-id: website-id })) ERR-NOT-FOUND)
    (asserts! (is-some (map-get? audit-results { audit-id: audit-id })) ERR-NOT-FOUND)
    
    (let ((plan-id (var-get next-plan-id)))
      (map-set remediation-plans
        { plan-id: plan-id }
        {
          website-id: website-id,
          audit-id: audit-id,
          remediation-target-date: target-date,
          items-to-fix: items,
          status: "in-progress",
          created-at: burn-block-height
        }
      )
      (var-set next-plan-id (+ plan-id u1))
      (ok plan-id)
    )
  )
)

(define-public (record-training-completion (website-id uint) (topic (string-ascii 64)) (participants uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (is-some (map-get? websites { website-id: website-id })) ERR-NOT-FOUND)
    
    (let ((training-id (var-get next-training-id)))
      (map-set training-records
        { training-id: training-id }
        {
          website-id: website-id,
          topic: topic,
          participant-count: participants,
          completion-date: burn-block-height,
          certification-status: "completed"
        }
      )
      (var-set next-training-id (+ training-id u1))
      (ok training-id)
    )
  )
)

(define-public (update-compliance-rate (rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (asserts! (<= rate u100) ERR-INVALID-SCORE)
    (var-set overall-compliance-rate rate)
    (ok true)
  )
)

(define-read-only (get-website (website-id uint))
  (map-get? websites { website-id: website-id })
)

(define-read-only (get-audit-results (audit-id uint))
  (map-get? audit-results { audit-id: audit-id })
)

(define-read-only (get-remediation-plan (plan-id uint))
  (map-get? remediation-plans { plan-id: plan-id })
)

(define-read-only (get-training-record (training-id uint))
  (map-get? training-records { training-id: training-id })
)

(define-read-only (get-overall-compliance-rate)
  (var-get overall-compliance-rate)
)

(define-read-only (get-website-count)
  (var-get next-website-id)
)

