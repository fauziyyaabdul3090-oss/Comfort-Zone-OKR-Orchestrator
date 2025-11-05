;; Stretch Goal Shrink Wrapper Contract
;; Reframes ambitious "try new things" goals into comfortable, achievable targets

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-input (err u105))

;; Data Variables
(define-data-var goal-id-nonce uint u0)
(define-data-var total-goals-created uint u0)
(define-data-var total-goals-reframed uint u0)
(define-data-var total-goals-completed uint u0)

;; Goal Status Constants
(define-constant status-active "active")
(define-constant status-reframed "reframed")
(define-constant status-completed "completed")
(define-constant status-abandoned "abandoned")

;; Data Maps
(define-map stretch-goals
  { goal-id: uint }
  {
    owner: principal,
    original-definition: (string-ascii 256),
    current-definition: (string-ascii 256),
    original-target-days: uint,
    current-target-days: uint,
    status: (string-ascii 20),
    created-at: uint,
    reframed-at: (optional uint),
    completed-at: (optional uint),
    reframe-count: uint,
    comfort-score: uint
  }
)

(define-map user-goals
  { owner: principal, index: uint }
  { goal-id: uint }
)

(define-map user-goal-count
  { owner: principal }
  { count: uint }
)

(define-map goal-reframe-history
  { goal-id: uint, reframe-index: uint }
  {
    old-definition: (string-ascii 256),
    new-definition: (string-ascii 256),
    old-target-days: uint,
    new-target-days: uint,
    reframed-at: uint,
    reason: (string-ascii 128)
  }
)

;; Private Functions
(define-private (increment-goal-nonce)
  (let ((current-nonce (var-get goal-id-nonce)))
    (var-set goal-id-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (get-user-goal-count-internal (owner principal))
  (default-to u0
    (get count (map-get? user-goal-count { owner: owner }))
  )
)

(define-private (increment-user-goal-count (owner principal))
  (let ((current-count (get-user-goal-count-internal owner)))
    (map-set user-goal-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (calculate-comfort-score (original-days uint) (current-days uint))
  (if (>= current-days original-days)
    u100
    (/ (* current-days u100) original-days)
  )
)

;; Public Functions

;; Create a new stretch goal
(define-public (create-stretch-goal 
    (definition (string-ascii 256))
    (target-days uint)
    (initial-comfort-score uint)
  )
  (let
    (
      (new-goal-id (increment-goal-nonce))
      (user-index (increment-user-goal-count tx-sender))
      (block-height-now stacks-block-height)
    )
    (asserts! (> (len definition) u0) err-invalid-input)
    (asserts! (> target-days u0) err-invalid-input)
    (asserts! (<= initial-comfort-score u100) err-invalid-input)
    
    (map-set stretch-goals
      { goal-id: new-goal-id }
      {
        owner: tx-sender,
        original-definition: definition,
        current-definition: definition,
        original-target-days: target-days,
        current-target-days: target-days,
        status: status-active,
        created-at: block-height-now,
        reframed-at: none,
        completed-at: none,
        reframe-count: u0,
        comfort-score: initial-comfort-score
      }
    )
    
    (map-set user-goals
      { owner: tx-sender, index: user-index }
      { goal-id: new-goal-id }
    )
    
    (var-set total-goals-created (+ (var-get total-goals-created) u1))
    (ok new-goal-id)
  )
)

;; Reframe a stretch goal into a more comfortable target
(define-public (reframe-goal
    (goal-id uint)
    (new-definition (string-ascii 256))
    (new-target-days uint)
    (reason (string-ascii 128))
  )
  (let
    (
      (goal (unwrap! (map-get? stretch-goals { goal-id: goal-id }) err-not-found))
      (current-reframe-count (get reframe-count goal))
      (block-height-now stacks-block-height)
      (new-comfort-score (calculate-comfort-score 
        (get original-target-days goal) 
        new-target-days
      ))
    )
    (asserts! (is-eq (get owner goal) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status goal) status-active) err-invalid-status)
    (asserts! (> (len new-definition) u0) err-invalid-input)
    (asserts! (> new-target-days u0) err-invalid-input)
    
    ;; Record reframe history
    (map-set goal-reframe-history
      { goal-id: goal-id, reframe-index: current-reframe-count }
      {
        old-definition: (get current-definition goal),
        new-definition: new-definition,
        old-target-days: (get current-target-days goal),
        new-target-days: new-target-days,
        reframed-at: block-height-now,
        reason: reason
      }
    )
    
    ;; Update goal
    (map-set stretch-goals
      { goal-id: goal-id }
      (merge goal {
        current-definition: new-definition,
        current-target-days: new-target-days,
        status: status-reframed,
        reframed-at: (some block-height-now),
        reframe-count: (+ current-reframe-count u1),
        comfort-score: new-comfort-score
      })
    )
    
    (var-set total-goals-reframed (+ (var-get total-goals-reframed) u1))
    (ok true)
  )
)

;; Mark a goal as completed
(define-public (complete-goal (goal-id uint))
  (let
    (
      (goal (unwrap! (map-get? stretch-goals { goal-id: goal-id }) err-not-found))
      (block-height-now stacks-block-height)
    )
    (asserts! (is-eq (get owner goal) tx-sender) err-unauthorized)
    (asserts! (or 
      (is-eq (get status goal) status-active)
      (is-eq (get status goal) status-reframed)
    ) err-invalid-status)
    
    (map-set stretch-goals
      { goal-id: goal-id }
      (merge goal {
        status: status-completed,
        completed-at: (some block-height-now)
      })
    )
    
    (var-set total-goals-completed (+ (var-get total-goals-completed) u1))
    (ok true)
  )
)

;; Abandon a goal
(define-public (abandon-goal (goal-id uint))
  (let
    (
      (goal (unwrap! (map-get? stretch-goals { goal-id: goal-id }) err-not-found))
    )
    (asserts! (is-eq (get owner goal) tx-sender) err-unauthorized)
    (asserts! (or 
      (is-eq (get status goal) status-active)
      (is-eq (get status goal) status-reframed)
    ) err-invalid-status)
    
    (map-set stretch-goals
      { goal-id: goal-id }
      (merge goal { status: status-abandoned })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get goal details
(define-read-only (get-goal (goal-id uint))
  (ok (map-get? stretch-goals { goal-id: goal-id }))
)

;; Get user's goal by index
(define-read-only (get-user-goal-by-index (owner principal) (index uint))
  (ok (map-get? user-goals { owner: owner, index: index }))
)

;; Get user's goal count
(define-read-only (get-user-goal-count (owner principal))
  (ok (get-user-goal-count-internal owner))
)

;; Get reframe history entry
(define-read-only (get-reframe-history (goal-id uint) (reframe-index uint))
  (ok (map-get? goal-reframe-history { goal-id: goal-id, reframe-index: reframe-index }))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-goals-created: (var-get total-goals-created),
    total-goals-reframed: (var-get total-goals-reframed),
    total-goals-completed: (var-get total-goals-completed),
    next-goal-id: (var-get goal-id-nonce)
  })
)

;; Get comfort score for a goal
(define-read-only (get-goal-comfort-score (goal-id uint))
  (match (map-get? stretch-goals { goal-id: goal-id })
    goal (ok (get comfort-score goal))
    err-not-found
  )
)

;; Check if goal is owned by user
(define-read-only (is-goal-owner (goal-id uint) (user principal))
  (match (map-get? stretch-goals { goal-id: goal-id })
    goal (ok (is-eq (get owner goal) user))
    err-not-found
  )
)

;; title: stretch-goal-shrink-wrapper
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

