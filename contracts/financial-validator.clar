;; Financial Validator Contract
;; Verifies participant eligibility and qualification criteria
;; Validates income levels, deposit consistency, and education completion

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-amount (err u203))
(define-constant err-invalid-parameter (err u204))
(define-constant err-not-verified (err u205))
(define-constant err-below-threshold (err u206))
(define-constant err-insufficient-deposits (err u207))
(define-constant err-course-not-completed (err u208))

;; Income level thresholds (in STX)
(define-constant income-min-threshold u50000000) ;; 50 STX minimum
(define-constant income-max-threshold u500000000) ;; 500 STX maximum
(define-constant min-deposit-frequency u6) ;; Minimum 6 deposits required
(define-constant min-deposit-amount u1000000) ;; 1 STX minimum per deposit
(define-constant qualification-score-threshold u70) ;; 70% minimum score

;; Data Variables
(define-data-var total-profiles uint u0)
(define-data-var total-verified uint u0)
(define-data-var total-qualified uint u0)

;; Data Maps
(define-map financial-profiles
  principal
  {
    annual-income: uint,
    income-verified: bool,
    income-verification-block: uint,
    verification-authority: (optional principal),
    profile-created-block: uint,
    is-active: bool
  }
)

(define-map deposit-history
  principal
  {
    deposit-count: uint,
    total-deposited: uint,
    first-deposit-block: uint,
    last-deposit-block: uint,
    average-deposit-amount: uint,
    consistent-deposits: bool
  }
)

(define-map education-records
  principal
  {
    course-completed: bool,
    completion-date: uint,
    course-provider: (optional principal),
    certificate-hash: (optional (buff 32))
  }
)

(define-map qualification-scores
  principal
  {
    income-score: uint,
    deposit-score: uint,
    education-score: uint,
    total-score: uint,
    is-qualified: bool,
    last-updated: uint
  }
)

(define-map verification-authorities
  principal
  {
    authorized: bool,
    verification-count: uint,
    added-block: uint
  }
)

;; Read-only functions
(define-read-only (get-financial-profile (participant principal))
  (ok (map-get? financial-profiles participant))
)

(define-read-only (get-deposit-history (participant principal))
  (ok (map-get? deposit-history participant))
)

(define-read-only (get-education-record (participant principal))
  (ok (map-get? education-records participant))
)

(define-read-only (get-qualification-score (participant principal))
  (ok (map-get? qualification-scores participant))
)

(define-read-only (is-qualified (participant principal))
  (match (map-get? qualification-scores participant)
    score-data (ok (get is-qualified score-data))
    (ok false)
  )
)

(define-read-only (get-total-profiles)
  (ok (var-get total-profiles))
)

(define-read-only (get-total-verified)
  (ok (var-get total-verified))
)

(define-read-only (get-total-qualified)
  (ok (var-get total-qualified))
)

(define-read-only (is-verification-authority (authority principal))
  (match (map-get? verification-authorities authority)
    auth-data (ok (get authorized auth-data))
    (ok false)
  )
)

(define-read-only (calculate-income-score (annual-income uint))
  (if (and (>= annual-income income-min-threshold) (<= annual-income income-max-threshold))
    (ok u30) ;; Full income score (30 points)
    (if (< annual-income income-min-threshold)
      (ok u0)
      (ok u15) ;; Partial score if above max but verified
    )
  )
)

(define-read-only (calculate-deposit-score (deposit-count uint) (consistent bool))
  (let
    (
      (frequency-score (if (>= deposit-count min-deposit-frequency) u20 u10))
      (consistency-score (if consistent u20 u10))
    )
    (ok (+ frequency-score consistency-score))
  )
)

;; Public functions
(define-public (create-financial-profile (annual-income uint))
  (let
    (
      (participant tx-sender)
    )
    (asserts! (> annual-income u0) err-invalid-amount)
    (asserts! (is-none (map-get? financial-profiles participant)) err-already-exists)
    
    (map-set financial-profiles participant
      {
        annual-income: annual-income,
        income-verified: false,
        income-verification-block: u0,
        verification-authority: none,
        profile-created-block: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set deposit-history participant
      {
        deposit-count: u0,
        total-deposited: u0,
        first-deposit-block: u0,
        last-deposit-block: u0,
        average-deposit-amount: u0,
        consistent-deposits: false
      }
    )
    
    (map-set education-records participant
      {
        course-completed: false,
        completion-date: u0,
        course-provider: none,
        certificate-hash: none
      }
    )
    
    (var-set total-profiles (+ (var-get total-profiles) u1))
    (ok true)
  )
)

(define-public (verify-income (participant principal) (verified bool))
  (let
    (
      (authority tx-sender)
      (profile (unwrap! (map-get? financial-profiles participant) err-not-found))
      (is-auth (unwrap! (is-verification-authority authority) err-owner-only))
    )
    (asserts! is-auth err-owner-only)
    
    (map-set financial-profiles participant
      (merge profile
        {
          income-verified: verified,
          income-verification-block: stacks-block-height,
          verification-authority: (some authority)
        }
      )
    )
    
    ;; Update verification authority stats
    (match (map-get? verification-authorities authority)
      auth-data
        (map-set verification-authorities authority
          (merge auth-data
            { verification-count: (+ (get verification-count auth-data) u1) }
          )
        )
      true
    )
    
    (if verified
      (var-set total-verified (+ (var-get total-verified) u1))
      true
    )
    
    (ok true)
  )
)

(define-public (record-deposit (amount uint))
  (let
    (
      (participant tx-sender)
      (history (unwrap! (map-get? deposit-history participant) err-not-found))
      (new-count (+ (get deposit-count history) u1))
      (new-total (+ (get total-deposited history) amount))
      (new-average (/ new-total new-count))
    )
    (asserts! (>= amount min-deposit-amount) err-invalid-amount)
    
    (map-set deposit-history participant
      {
        deposit-count: new-count,
        total-deposited: new-total,
        first-deposit-block: (if (is-eq (get first-deposit-block history) u0) 
                               stacks-block-height 
                               (get first-deposit-block history)),
        last-deposit-block: stacks-block-height,
        average-deposit-amount: new-average,
        consistent-deposits: (>= new-count min-deposit-frequency)
      }
    )
    
    (ok true)
  )
)

(define-public (complete-education-course (certificate-hash (buff 32)) (provider principal))
  (let
    (
      (participant tx-sender)
      (record (unwrap! (map-get? education-records participant) err-not-found))
    )
    (map-set education-records participant
      {
        course-completed: true,
        completion-date: stacks-block-height,
        course-provider: (some provider),
        certificate-hash: (some certificate-hash)
      }
    )
    
    (ok true)
  )
)

(define-public (calculate-qualification)
  (let
    (
      (participant tx-sender)
      (profile (unwrap! (map-get? financial-profiles participant) err-not-found))
      (history (unwrap! (map-get? deposit-history participant) err-not-found))
      (education (unwrap! (map-get? education-records participant) err-not-found))
      (income-score (unwrap! (calculate-income-score (get annual-income profile)) err-invalid-parameter))
      (deposit-score (unwrap! (calculate-deposit-score 
                                (get deposit-count history) 
                                (get consistent-deposits history)) 
                              err-invalid-parameter))
      (education-score (if (get course-completed education) u30 u0))
      (total-score (+ (+ income-score deposit-score) education-score))
      (qualified (and (get income-verified profile) 
                      (>= total-score qualification-score-threshold)))
    )
    (map-set qualification-scores participant
      {
        income-score: income-score,
        deposit-score: deposit-score,
        education-score: education-score,
        total-score: total-score,
        is-qualified: qualified,
        last-updated: stacks-block-height
      }
    )
    
    (if qualified
      (var-set total-qualified (+ (var-get total-qualified) u1))
      true
    )
    
    (ok total-score)
  )
)

(define-public (update-income (new-income uint))
  (let
    (
      (participant tx-sender)
      (profile (unwrap! (map-get? financial-profiles participant) err-not-found))
    )
    (asserts! (> new-income u0) err-invalid-amount)
    
    (map-set financial-profiles participant
      (merge profile
        {
          annual-income: new-income,
          income-verified: false,
          income-verification-block: u0,
          verification-authority: none
        }
      )
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (add-verification-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? verification-authorities authority)) err-already-exists)
    
    (map-set verification-authorities authority
      {
        authorized: true,
        verification-count: u0,
        added-block: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (remove-verification-authority (authority principal))
  (let
    (
      (auth-data (unwrap! (map-get? verification-authorities authority) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set verification-authorities authority
      (merge auth-data { authorized: false })
    )
    
    (ok true)
  )
)

(define-public (deactivate-profile (participant principal))
  (let
    (
      (profile (unwrap! (map-get? financial-profiles participant) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set financial-profiles participant
      (merge profile { is-active: false })
    )
    
    (ok true)
  )
)

;; title: financial-validator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

