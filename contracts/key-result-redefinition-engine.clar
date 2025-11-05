;; Key Result Redefinition Engine Contract
;; Converts missed targets into valuable "learning milestones"

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-status (err u203))
(define-constant err-already-recorded (err u204))
(define-constant err-invalid-input (err u205))
(define-constant err-invalid-target (err u206))

;; Data Variables
(define-data-var result-id-nonce uint u0)
(define-data-var total-results-created uint u0)
(define-data-var total-results-redefined uint u0)
(define-data-var total-learning-milestones uint u0)
(define-data-var total-targets-achieved uint u0)

;; Result Status Constants
(define-constant status-pending "pending")
(define-constant status-in-progress "in-progress")
(define-constant status-achieved "achieved")
(define-constant status-missed "missed")
(define-constant status-redefined "redefined")
(define-constant status-learning "learning")

;; Data Maps
(define-map key-results
  { result-id: uint }
  {
    owner: principal,
    description: (string-ascii 256),
    original-target: uint,
    current-target: uint,
    actual-performance: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint,
    completed-at: (optional uint),
    redefinition-count: uint,
    learning-milestone-count: uint,
    achievement-percentage: uint
  }
)

(define-map user-results
  { owner: principal, index: uint }
  { result-id: uint }
)

(define-map user-result-count
  { owner: principal }
  { count: uint }
)

(define-map redefinition-history
  { result-id: uint, redefinition-index: uint }
  {
    old-target: uint,
    new-target: uint,
    actual-performance: uint,
    redefined-at: uint,
    reason: (string-ascii 128),
    learning-insight: (string-ascii 256)
  }
)

(define-map learning-milestones
  { result-id: uint, milestone-index: uint }
  {
    description: (string-ascii 256),
    original-target: uint,
    achieved-value: uint,
    created-at: uint,
    insight: (string-ascii 256)
  }
)

(define-map performance-records
  { result-id: uint, record-index: uint }
  {
    performance-value: uint,
    recorded-at: uint,
    notes: (string-ascii 128)
  }
)

;; Private Functions
(define-private (increment-result-nonce)
  (let ((current-nonce (var-get result-id-nonce)))
    (var-set result-id-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (get-user-result-count-internal (owner principal))
  (default-to u0
    (get count (map-get? user-result-count { owner: owner }))
  )
)

(define-private (increment-user-result-count (owner principal))
  (let ((current-count (get-user-result-count-internal owner)))
    (map-set user-result-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (calculate-achievement-percentage (actual uint) (target uint))
  (if (is-eq target u0)
    u0
    (if (>= actual target)
      u100
      (/ (* actual u100) target)
    )
  )
)

;; Public Functions

;; Define a new key result
(define-public (define-key-result
    (description (string-ascii 256))
    (target uint)
    (threshold uint)
  )
  (let
    (
      (new-result-id (increment-result-nonce))
      (user-index (increment-user-result-count tx-sender))
      (block-height-now stacks-block-height)
    )
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> target u0) err-invalid-target)
    (asserts! (<= threshold target) err-invalid-target)
    
    (map-set key-results
      { result-id: new-result-id }
      {
        owner: tx-sender,
        description: description,
        original-target: target,
        current-target: target,
        actual-performance: u0,
        status: status-pending,
        created-at: block-height-now,
        updated-at: block-height-now,
        completed-at: none,
        redefinition-count: u0,
        learning-milestone-count: u0,
        achievement-percentage: u0
      }
    )
    
    (map-set user-results
      { owner: tx-sender, index: user-index }
      { result-id: new-result-id }
    )
    
    (var-set total-results-created (+ (var-get total-results-created) u1))
    (ok new-result-id)
  )
)

;; Record performance for a key result
(define-public (record-performance
    (result-id uint)
    (performance-value uint)
    (notes (string-ascii 128))
  )
  (let
    (
      (result (unwrap! (map-get? key-results { result-id: result-id }) err-not-found))
      (block-height-now stacks-block-height)
      (achievement-pct (calculate-achievement-percentage 
        performance-value 
        (get current-target result)
      ))
      (new-status (if (>= performance-value (get current-target result))
        status-achieved
        status-in-progress
      ))
    )
    (asserts! (is-eq (get owner result) tx-sender) err-unauthorized)
    
    ;; Record performance history
    (map-set performance-records
      { result-id: result-id, record-index: (get redefinition-count result) }
      {
        performance-value: performance-value,
        recorded-at: block-height-now,
        notes: notes
      }
    )
    
    ;; Update key result
    (map-set key-results
      { result-id: result-id }
      (merge result {
        actual-performance: performance-value,
        status: new-status,
        updated-at: block-height-now,
        achievement-percentage: achievement-pct,
        completed-at: (if (is-eq new-status status-achieved) 
          (some block-height-now) 
          none
        )
      })
    )
    
    (if (is-eq new-status status-achieved)
      (var-set total-targets-achieved (+ (var-get total-targets-achieved) u1))
      true
    )
    
    (ok achievement-pct)
  )
)

;; Redefine a missed target into a learning milestone
(define-public (redefine-missed-target
    (result-id uint)
    (new-target uint)
    (reason (string-ascii 128))
    (learning-insight (string-ascii 256))
  )
  (let
    (
      (result (unwrap! (map-get? key-results { result-id: result-id }) err-not-found))
      (current-redefinition-count (get redefinition-count result))
      (block-height-now stacks-block-height)
      (new-achievement-pct (calculate-achievement-percentage
        (get actual-performance result)
        new-target
      ))
    )
    (asserts! (is-eq (get owner result) tx-sender) err-unauthorized)
    (asserts! (> new-target u0) err-invalid-target)
    (asserts! (> (len learning-insight) u0) err-invalid-input)
    
    ;; Record redefinition history
    (map-set redefinition-history
      { result-id: result-id, redefinition-index: current-redefinition-count }
      {
        old-target: (get current-target result),
        new-target: new-target,
        actual-performance: (get actual-performance result),
        redefined-at: block-height-now,
        reason: reason,
        learning-insight: learning-insight
      }
    )
    
    ;; Update key result
    (map-set key-results
      { result-id: result-id }
      (merge result {
        current-target: new-target,
        status: status-redefined,
        updated-at: block-height-now,
        redefinition-count: (+ current-redefinition-count u1),
        achievement-percentage: new-achievement-pct
      })
    )
    
    (var-set total-results-redefined (+ (var-get total-results-redefined) u1))
    (ok true)
  )
)

;; Create a learning milestone from a missed target
(define-public (create-learning-milestone
    (result-id uint)
    (milestone-description (string-ascii 256))
    (insight (string-ascii 256))
  )
  (let
    (
      (result (unwrap! (map-get? key-results { result-id: result-id }) err-not-found))
      (current-milestone-count (get learning-milestone-count result))
      (block-height-now stacks-block-height)
    )
    (asserts! (is-eq (get owner result) tx-sender) err-unauthorized)
    (asserts! (> (len milestone-description) u0) err-invalid-input)
    (asserts! (> (len insight) u0) err-invalid-input)
    
    ;; Create learning milestone
    (map-set learning-milestones
      { result-id: result-id, milestone-index: current-milestone-count }
      {
        description: milestone-description,
        original-target: (get original-target result),
        achieved-value: (get actual-performance result),
        created-at: block-height-now,
        insight: insight
      }
    )
    
    ;; Update key result
    (map-set key-results
      { result-id: result-id }
      (merge result {
        status: status-learning,
        learning-milestone-count: (+ current-milestone-count u1),
        updated-at: block-height-now
      })
    )
    
    (var-set total-learning-milestones (+ (var-get total-learning-milestones) u1))
    (ok current-milestone-count)
  )
)

;; Update key result status
(define-public (update-status (result-id uint) (new-status (string-ascii 20)))
  (let
    (
      (result (unwrap! (map-get? key-results { result-id: result-id }) err-not-found))
      (block-height-now stacks-block-height)
    )
    (asserts! (is-eq (get owner result) tx-sender) err-unauthorized)
    
    (map-set key-results
      { result-id: result-id }
      (merge result {
        status: new-status,
        updated-at: block-height-now
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get key result details
(define-read-only (get-key-result (result-id uint))
  (ok (map-get? key-results { result-id: result-id }))
)

;; Get user's result by index
(define-read-only (get-user-result-by-index (owner principal) (index uint))
  (ok (map-get? user-results { owner: owner, index: index }))
)

;; Get user's result count
(define-read-only (get-user-result-count (owner principal))
  (ok (get-user-result-count-internal owner))
)

;; Get redefinition history
(define-read-only (get-redefinition-history (result-id uint) (redefinition-index uint))
  (ok (map-get? redefinition-history { result-id: result-id, redefinition-index: redefinition-index }))
)

;; Get learning milestone
(define-read-only (get-learning-milestone (result-id uint) (milestone-index uint))
  (ok (map-get? learning-milestones { result-id: result-id, milestone-index: milestone-index }))
)

;; Get performance record
(define-read-only (get-performance-record (result-id uint) (record-index uint))
  (ok (map-get? performance-records { result-id: result-id, record-index: record-index }))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-results-created: (var-get total-results-created),
    total-results-redefined: (var-get total-results-redefined),
    total-learning-milestones: (var-get total-learning-milestones),
    total-targets-achieved: (var-get total-targets-achieved),
    next-result-id: (var-get result-id-nonce)
  })
)

;; Get achievement percentage
(define-read-only (get-achievement-percentage (result-id uint))
  (match (map-get? key-results { result-id: result-id })
    result (ok (get achievement-percentage result))
    err-not-found
  )
)

;; Check if result is owned by user
(define-read-only (is-result-owner (result-id uint) (user principal))
  (match (map-get? key-results { result-id: result-id })
    result (ok (is-eq (get owner result) user))
    err-not-found
  )
)

;; title: key-result-redefinition-engine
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

