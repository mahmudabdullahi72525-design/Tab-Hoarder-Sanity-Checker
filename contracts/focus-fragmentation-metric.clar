;; title: focus-fragmentation-metric
;; version: 1.0.0
;; summary: Quantifies cognitive damage per additional tab
;; description: This contract tracks and measures the cognitive fragmentation 
;; caused by excessive browser tab usage. It maintains user tab counts over time,
;; calculates fragmentation scores, and provides analytics on attention degradation.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-tab-count (err u101))
(define-constant err-user-not-found (err u102))
(define-constant err-invalid-timestamp (err u103))
(define-constant err-already-registered (err u104))

;; Fragmentation thresholds
(define-constant threshold-normal u10)
(define-constant threshold-moderate u25)
(define-constant threshold-high u50)
(define-constant threshold-critical u100)

;; Scoring multipliers
(define-constant score-normal u1)
(define-constant score-moderate u2)
(define-constant score-high u4)
(define-constant score-critical u8)

;; data vars
(define-data-var total-users uint u0)
(define-data-var global-tab-count uint u0)
(define-data-var highest-score uint u0)

;; data maps
;; Main user data structure
(define-map user-data
  { user: principal }
  {
    current-tab-count: uint,
    fragmentation-score: uint,
    total-sessions: uint,
    first-registered: uint,
    last-updated: uint,
    peak-tabs: uint,
    average-tabs: uint
  }
)

;; Historical tab count records
(define-map tab-history
  { user: principal, session-id: uint }
  {
    tab-count: uint,
    timestamp: uint,
    score-at-time: uint
  }
)

;; Daily aggregates for analytics
(define-map daily-stats
  { user: principal, day: uint }
  {
    max-tabs: uint,
    min-tabs: uint,
    updates-count: uint,
    average-score: uint
  }
)

;; Leaderboard tracking
(define-map score-leaderboard
  { rank: uint }
  {
    user: principal,
    score: uint
  }
)

;; public functions

;; Register a new user with initial tab count
(define-public (register-tabs (tab-count uint))
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    ;; Validate input
    (asserts! (> tab-count u0) err-invalid-tab-count)
    (asserts! (is-none (map-get? user-data { user: caller })) err-already-registered)
    
    ;; Calculate initial score
    (let
      (
        (initial-score (calculate-score tab-count))
      )
      ;; Create user record
      (map-set user-data
        { user: caller }
        {
          current-tab-count: tab-count,
          fragmentation-score: initial-score,
          total-sessions: u1,
          first-registered: current-block,
          last-updated: current-block,
          peak-tabs: tab-count,
          average-tabs: tab-count
        }
      )
      
      ;; Record in history
      (map-set tab-history
        { user: caller, session-id: u1 }
        {
          tab-count: tab-count,
          timestamp: current-block,
          score-at-time: initial-score
        }
      )
      
      ;; Update global stats
      (var-set total-users (+ (var-get total-users) u1))
      (var-set global-tab-count (+ (var-get global-tab-count) tab-count))
      
      ;; Update highest score if needed
      (if (> initial-score (var-get highest-score))
        (var-set highest-score initial-score)
        true
      )
      
      (ok initial-score)
    )
  )
)

;; Update user's tab count
(define-public (update-tab-count (new-count uint))
  (let
    (
      (caller tx-sender)
      (user-info (unwrap! (map-get? user-data { user: caller }) err-user-not-found))
      (current-block stacks-block-height)
      (new-session-id (+ (get total-sessions user-info) u1))
    )
    ;; Validate input
    (asserts! (> new-count u0) err-invalid-tab-count)
    
    ;; Calculate new score and averages
    (let
      (
        (new-score (calculate-score new-count))
        (old-avg (get average-tabs user-info))
        (total-sess (get total-sessions user-info))
        (new-avg (/ (+ (* old-avg total-sess) new-count) new-session-id))
        (new-peak (if (> new-count (get peak-tabs user-info)) 
                     new-count 
                     (get peak-tabs user-info)))
      )
      ;; Update user data
      (map-set user-data
        { user: caller }
        (merge user-info {
          current-tab-count: new-count,
          fragmentation-score: new-score,
          total-sessions: new-session-id,
          last-updated: current-block,
          peak-tabs: new-peak,
          average-tabs: new-avg
        })
      )
      
      ;; Record in history
      (map-set tab-history
        { user: caller, session-id: new-session-id }
        {
          tab-count: new-count,
          timestamp: current-block,
          score-at-time: new-score
        }
      )
      
      ;; Update global tab count
      (var-set global-tab-count 
        (+ (- (var-get global-tab-count) (get current-tab-count user-info)) new-count))
      
      (ok new-score)
    )
  )
)

;; Reset user stats (for testing or new start)
(define-public (reset-user-stats)
  (let
    (
      (caller tx-sender)
      (user-info (unwrap! (map-get? user-data { user: caller }) err-user-not-found))
    )
    ;; Update global count
    (var-set global-tab-count 
      (- (var-get global-tab-count) (get current-tab-count user-info)))
    
    ;; Remove user data
    (map-delete user-data { user: caller })
    
    ;; Decrease total users
    (var-set total-users (- (var-get total-users) u1))
    
    (ok true)
  )
)

;; read only functions

;; Get user's fragmentation score
(define-read-only (get-fragmentation-score (user principal))
  (ok (get fragmentation-score (unwrap! (map-get? user-data { user: user }) err-user-not-found)))
)

;; Get complete user data
(define-read-only (get-user-data (user principal))
  (ok (unwrap! (map-get? user-data { user: user }) err-user-not-found))
)

;; Get user's tab history for a specific session
(define-read-only (get-session-history (user principal) (session-id uint))
  (ok (unwrap! (map-get? tab-history { user: user, session-id: session-id }) err-user-not-found))
)

;; Get current tab count for user
(define-read-only (get-current-tabs (user principal))
  (ok (get current-tab-count (unwrap! (map-get? user-data { user: user }) err-user-not-found)))
)

;; Get user's peak tabs
(define-read-only (get-peak-tabs (user principal))
  (ok (get peak-tabs (unwrap! (map-get? user-data { user: user }) err-user-not-found)))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-users: (var-get total-users),
    global-tab-count: (var-get global-tab-count),
    highest-score: (var-get highest-score),
    average-tabs-per-user: (if (> (var-get total-users) u0)
                              (/ (var-get global-tab-count) (var-get total-users))
                              u0)
  })
)

;; Calculate fragmentation severity level
(define-read-only (get-severity-level (user principal))
  (let
    (
      (user-info (unwrap! (map-get? user-data { user: user }) err-user-not-found))
      (tabs (get current-tab-count user-info))
    )
    (ok 
      (if (< tabs threshold-normal) "normal"
        (if (< tabs threshold-moderate) "moderate"
          (if (< tabs threshold-high) "high"
            (if (< tabs threshold-critical) "critical"
              "extreme"))))
    )
  )
)

;; Check if user is registered
(define-read-only (is-user-registered (user principal))
  (ok (is-some (map-get? user-data { user: user })))
)

;; private functions

;; Calculate fragmentation score based on tab count
(define-private (calculate-score (tabs uint))
  (if (< tabs threshold-normal)
    (* tabs score-normal)
    (if (< tabs threshold-moderate)
      (* tabs score-moderate)
      (if (< tabs threshold-high)
        (* tabs score-high)
        (* tabs score-critical))))
)

