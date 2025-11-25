;; Savings Matcher Contract
;; Manages participant savings accounts and donor matching fund pools
;; Locks participant deposits and adds matching funds when savings milestones are reached

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-not-qualified (err u105))
(define-constant err-milestone-not-reached (err u106))
(define-constant err-invalid-milestone (err u107))
(define-constant err-already-claimed (err u108))
(define-constant err-account-inactive (err u109))

;; Milestone percentages (in basis points, 10000 = 100%)
(define-constant milestone-25 u2500)
(define-constant milestone-50 u5000)
(define-constant milestone-75 u7500)
(define-constant milestone-100 u10000)

;; Data Variables
(define-data-var total-donor-pool uint u0)
(define-data-var total-participants uint u0)
(define-data-var total-matched-funds uint u0)
(define-data-var matching-ratio uint u10000) ;; 1:1 ratio (10000 basis points = 1x)

;; Data Maps
(define-map participants
  principal
  {
    savings-goal: uint,
    total-deposited: uint,
    total-matched: uint,
    is-active: bool,
    registration-block: uint,
    last-deposit-block: uint,
    milestones-claimed: (list 4 uint)
  }
)

(define-map donor-contributions
  principal
  {
    total-contributed: uint,
    contribution-count: uint,
    first-contribution-block: uint
  }
)

(define-map milestone-claims
  { participant: principal, milestone: uint }
  {
    claimed: bool,
    claim-amount: uint,
    claim-block: uint
  }
)

;; Read-only functions
(define-read-only (get-participant-info (participant principal))
  (ok (map-get? participants participant))
)

(define-read-only (get-donor-info (donor principal))
  (ok (map-get? donor-contributions donor))
)

(define-read-only (get-total-donor-pool)
  (ok (var-get total-donor-pool))
)

(define-read-only (get-total-participants)
  (ok (var-get total-participants))
)

(define-read-only (get-total-matched-funds)
  (ok (var-get total-matched-funds))
)

(define-read-only (get-matching-ratio)
  (ok (var-get matching-ratio))
)

(define-read-only (calculate-milestone-progress (participant principal))
  (let
    (
      (participant-data (unwrap! (map-get? participants participant) (err err-not-found)))
      (goal (get savings-goal participant-data))
      (deposited (get total-deposited participant-data))
    )
    (if (is-eq goal u0)
      (ok u0)
      (ok (/ (* deposited u10000) goal))
    )
  )
)

(define-read-only (get-available-match-amount (participant principal) (milestone uint))
  (let
    (
      (participant-data (unwrap! (map-get? participants participant) (err err-not-found)))
      (goal (get savings-goal participant-data))
      (ratio (var-get matching-ratio))
    )
    (ok (/ (* (/ (* goal milestone) u10000) ratio) u10000))
  )
)

(define-read-only (has-claimed-milestone (participant principal) (milestone uint))
  (match (map-get? milestone-claims { participant: participant, milestone: milestone })
    claim-data (ok (get claimed claim-data))
    (ok false)
  )
)

;; Public functions
(define-public (register-participant (savings-goal uint))
  (let
    (
      (participant tx-sender)
    )
    (asserts! (> savings-goal u0) err-invalid-amount)
    (asserts! (is-none (map-get? participants participant)) err-already-exists)
    
    (map-set participants participant
      {
        savings-goal: savings-goal,
        total-deposited: u0,
        total-matched: u0,
        is-active: true,
        registration-block: stacks-block-height,
        last-deposit-block: u0,
        milestones-claimed: (list)
      }
    )
    (var-set total-participants (+ (var-get total-participants) u1))
    (ok true)
  )
)

(define-public (make-deposit (amount uint))
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active participant-data) err-account-inactive)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update participant data
    (map-set participants participant
      (merge participant-data
        {
          total-deposited: (+ (get total-deposited participant-data) amount),
          last-deposit-block: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

(define-public (contribute-to-donor-pool (amount uint))
  (let
    (
      (donor tx-sender)
      (existing-contribution (map-get? donor-contributions donor))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update donor pool
    (var-set total-donor-pool (+ (var-get total-donor-pool) amount))
    
    ;; Update donor contribution record
    (match existing-contribution
      contrib
        (map-set donor-contributions donor
          {
            total-contributed: (+ (get total-contributed contrib) amount),
            contribution-count: (+ (get contribution-count contrib) u1),
            first-contribution-block: (get first-contribution-block contrib)
          }
        )
      (map-set donor-contributions donor
        {
          total-contributed: amount,
          contribution-count: u1,
          first-contribution-block: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

(define-public (claim-milestone-match (milestone uint))
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) err-not-found))
      (progress (unwrap! (calculate-milestone-progress participant) err-not-found))
      (match-amount (unwrap! (get-available-match-amount participant milestone) err-invalid-milestone))
      (current-pool (var-get total-donor-pool))
    )
    ;; Validate milestone
    (asserts! (or (is-eq milestone milestone-25)
                  (or (is-eq milestone milestone-50)
                      (or (is-eq milestone milestone-75)
                          (is-eq milestone milestone-100))))
              err-invalid-milestone)
    
    ;; Check if milestone reached
    (asserts! (>= progress milestone) err-milestone-not-reached)
    
    ;; Check if already claimed
    (asserts! (not (unwrap! (has-claimed-milestone participant milestone) err-not-found))
              err-already-claimed)
    
    ;; Check account is active
    (asserts! (get is-active participant-data) err-account-inactive)
    
    ;; Check sufficient funds in donor pool
    (asserts! (>= current-pool match-amount) err-insufficient-funds)
    
    ;; Transfer matched funds to participant
    (try! (as-contract (stx-transfer? match-amount tx-sender participant)))
    
    ;; Update records
    (var-set total-donor-pool (- current-pool match-amount))
    (var-set total-matched-funds (+ (var-get total-matched-funds) match-amount))
    
    (map-set participants participant
      (merge participant-data
        {
          total-matched: (+ (get total-matched participant-data) match-amount)
        }
      )
    )
    
    (map-set milestone-claims { participant: participant, milestone: milestone }
      {
        claimed: true,
        claim-amount: match-amount,
        claim-block: stacks-block-height
      }
    )
    
    (ok match-amount)
  )
)

(define-public (withdraw-savings)
  (let
    (
      (participant tx-sender)
      (participant-data (unwrap! (map-get? participants participant) err-not-found))
      (total-amount (get total-deposited participant-data))
    )
    (asserts! (> total-amount u0) err-insufficient-funds)
    (asserts! (get is-active participant-data) err-account-inactive)
    
    ;; Transfer deposited funds to participant
    (try! (as-contract (stx-transfer? total-amount tx-sender participant)))
    
    ;; Update participant data
    (map-set participants participant
      (merge participant-data
        {
          total-deposited: u0,
          is-active: false
        }
      )
    )
    
    (ok total-amount)
  )
)

;; Admin functions
(define-public (set-matching-ratio (new-ratio uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-ratio u0) err-invalid-amount)
    (var-set matching-ratio new-ratio)
    (ok true)
  )
)

(define-public (deactivate-participant (participant principal))
  (let
    (
      (participant-data (unwrap! (map-get? participants participant) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set participants participant
      (merge participant-data { is-active: false })
    )
    (ok true)
  )
)

;; title: savings-matcher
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

