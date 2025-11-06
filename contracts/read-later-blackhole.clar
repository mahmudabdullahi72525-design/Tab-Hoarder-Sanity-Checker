;; title: read-later-blackhole
;; version: 1.0.0
;; summary: Tracks articles destined for eternal 'later'
;; description: This contract monitors the lifecycle of articles saved for later reading.
;; It tracks bookmarks, read completion rates, calculates decay rates, and identifies 
;; perpetual procrastination patterns in reading habits.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-article-not-found (err u201))
(define-constant err-already-read (err u202))
(define-constant err-invalid-url (err u203))
(define-constant err-invalid-title (err u204))
(define-constant err-user-not-found (err u205))
(define-constant err-article-exists (err u206))

;; Decay thresholds (in blocks, roughly days)
(define-constant decay-fresh u144)      ;; ~1 day
(define-constant decay-week u1008)      ;; ~7 days  
(define-constant decay-month u4320)     ;; ~30 days
(define-constant decay-stale u12960)    ;; ~90 days

;; Achievement thresholds
(define-constant achievement-reader u10)       ;; Read 10 articles
(define-constant achievement-hoarder u50)      ;; Saved 50 articles
(define-constant achievement-procrastinator u30) ;; 30 unread articles

;; data vars
(define-data-var total-articles-saved uint u0)
(define-data-var total-articles-read uint u0)
(define-data-var total-users uint u0)
(define-data-var article-id-nonce uint u0)

;; data maps

;; Article metadata and status
(define-map articles
  { article-id: uint }
  {
    owner: principal,
    url: (string-ascii 256),
    title: (string-utf8 100),
    saved-at: uint,
    read-at: (optional uint),
    is-read: bool,
    days-to-read: (optional uint),
    tags: (optional (string-ascii 50))
  }
)

;; User reading statistics
(define-map user-stats
  { user: principal }
  {
    total-saved: uint,
    total-read: uint,
    currently-unread: uint,
    read-rate: uint,
    average-days-to-read: uint,
    longest-unread-streak: uint,
    joined-at: uint
  }
)

;; User's article list for quick lookup
(define-map user-articles
  { user: principal, index: uint }
  { article-id: uint }
)

;; Article decay tracking
(define-map article-decay
  { article-id: uint }
  {
    decay-level: (string-ascii 20),
    days-unread: uint,
    decay-score: uint
  }
)

;; Reading patterns by time periods
(define-map reading-patterns
  { user: principal, period: uint }
  {
    articles-saved: uint,
    articles-read: uint,
    average-completion: uint
  }
)

;; User achievements
(define-map achievements
  { user: principal }
  {
    is-reader: bool,
    is-hoarder: bool,
    is-procrastinator: bool,
    total-achievements: uint
  }
)

;; public functions

;; Save an article for later reading
(define-public (save-article (url (string-ascii 256)) (title (string-utf8 100)))
  (let
    (
      (caller tx-sender)
      (new-id (+ (var-get article-id-nonce) u1))
      (current-block stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len url) u0) err-invalid-url)
    (asserts! (> (len title) u0) err-invalid-title)
    
    ;; Get or create user stats
    (let
      (
        (stats (default-to 
          {
            total-saved: u0,
            total-read: u0,
            currently-unread: u0,
            read-rate: u0,
            average-days-to-read: u0,
            longest-unread-streak: u0,
            joined-at: current-block
          }
          (map-get? user-stats { user: caller })))
      )
      ;; Create article entry
      (map-set articles
        { article-id: new-id }
        {
          owner: caller,
          url: url,
          title: title,
          saved-at: current-block,
          read-at: none,
          is-read: false,
          days-to-read: none,
          tags: none
        }
      )
      
      ;; Add to user's article list
      (map-set user-articles
        { user: caller, index: (get total-saved stats) }
        { article-id: new-id }
      )
      
      ;; Initialize decay tracking
      (map-set article-decay
        { article-id: new-id }
        {
          decay-level: "fresh",
          days-unread: u0,
          decay-score: u0
        }
      )
      
      ;; Update user stats
      (map-set user-stats
        { user: caller }
        (merge stats {
          total-saved: (+ (get total-saved stats) u1),
          currently-unread: (+ (get currently-unread stats) u1)
        })
      )
      
      ;; Update global counters
      (var-set article-id-nonce new-id)
      (var-set total-articles-saved (+ (var-get total-articles-saved) u1))
      
      ;; Check if this is a new user
      (if (is-eq (get total-saved stats) u0)
        (var-set total-users (+ (var-get total-users) u1))
        true
      )
      
      ;; Check for hoarder achievement
      (update-achievements caller)
      
      (ok new-id)
    )
  )
)

;; Mark an article as read
(define-public (mark-as-read (article-id uint))
  (let
    (
      (caller tx-sender)
      (article (unwrap! (map-get? articles { article-id: article-id }) err-article-not-found))
      (current-block stacks-block-height)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner article) caller) err-owner-only)
    ;; Verify not already read
    (asserts! (not (get is-read article)) err-already-read)
    
    (let
      (
        (days-to-read (- current-block (get saved-at article)))
        (stats (unwrap! (map-get? user-stats { user: caller }) err-user-not-found))
      )
      ;; Update article
      (map-set articles
        { article-id: article-id }
        (merge article {
          read-at: (some current-block),
          is-read: true,
          days-to-read: (some days-to-read)
        })
      )
      
      ;; Update decay tracking
      (map-set article-decay
        { article-id: article-id }
        {
          decay-level: "completed",
          days-unread: u0,
          decay-score: u0
        }
      )
      
      ;; Calculate new averages
      (let
        (
          (total-read-new (+ (get total-read stats) u1))
          (old-avg (get average-days-to-read stats))
          (new-avg (/ (+ (* old-avg (get total-read stats)) days-to-read) total-read-new))
          (new-rate (/ (* total-read-new u100) (get total-saved stats)))
        )
        ;; Update user stats
        (map-set user-stats
          { user: caller }
          (merge stats {
            total-read: total-read-new,
            currently-unread: (- (get currently-unread stats) u1),
            read-rate: new-rate,
            average-days-to-read: new-avg
          })
        )
        
        ;; Update global counter
        (var-set total-articles-read (+ (var-get total-articles-read) u1))
        
        ;; Check for reader achievement
        (update-achievements caller)
        
        (ok days-to-read)
      )
    )
  )
)

;; Delete an article (remove from saved list)
(define-public (delete-article (article-id uint))
  (let
    (
      (caller tx-sender)
      (article (unwrap! (map-get? articles { article-id: article-id }) err-article-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner article) caller) err-owner-only)
    
    (let
      (
        (stats (unwrap! (map-get? user-stats { user: caller }) err-user-not-found))
      )
      ;; Update stats if unread
      (if (not (get is-read article))
        (map-set user-stats
          { user: caller }
          (merge stats {
            currently-unread: (- (get currently-unread stats) u1)
          })
        )
        true
      )
      
      ;; Remove article
      (map-delete articles { article-id: article-id })
      (map-delete article-decay { article-id: article-id })
      
      (ok true)
    )
  )
)

;; Update article decay status (can be called by anyone to update decay)
(define-public (update-decay-status (article-id uint))
  (let
    (
      (article (unwrap! (map-get? articles { article-id: article-id }) err-article-not-found))
      (current-block stacks-block-height)
    )
    ;; Only update if not read
    (asserts! (not (get is-read article)) err-already-read)
    
    (let
      (
        (days-unread (- current-block (get saved-at article)))
        (decay-level (calculate-decay-level days-unread))
        (decay-score (calculate-decay-score days-unread))
      )
      (map-set article-decay
        { article-id: article-id }
        {
          decay-level: decay-level,
          days-unread: days-unread,
          decay-score: decay-score
        }
      )
      
      (ok decay-score)
    )
  )
)

;; read only functions

;; Get article details
(define-read-only (get-article (article-id uint))
  (ok (unwrap! (map-get? articles { article-id: article-id }) err-article-not-found))
)

;; Get user reading statistics
(define-read-only (get-user-stats (user principal))
  (ok (unwrap! (map-get? user-stats { user: user }) err-user-not-found))
)

;; Get user's read rate percentage
(define-read-only (get-read-rate (user principal))
  (let
    (
      (stats (unwrap! (map-get? user-stats { user: user }) err-user-not-found))
    )
    (ok (get read-rate stats))
  )
)

;; Get article decay information
(define-read-only (get-decay-info (article-id uint))
  (ok (unwrap! (map-get? article-decay { article-id: article-id }) err-article-not-found))
)

;; Get user article by index
(define-read-only (get-user-article-at (user principal) (index uint))
  (ok (unwrap! (map-get? user-articles { user: user, index: index }) err-article-not-found))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-articles-saved: (var-get total-articles-saved),
    total-articles-read: (var-get total-articles-read),
    total-users: (var-get total-users),
    global-read-rate: (if (> (var-get total-articles-saved) u0)
                        (/ (* (var-get total-articles-read) u100) (var-get total-articles-saved))
                        u0),
    total-unread: (- (var-get total-articles-saved) (var-get total-articles-read))
  })
)

;; Get user achievements
(define-read-only (get-achievements (user principal))
  (ok (default-to
    {
      is-reader: false,
      is-hoarder: false,
      is-procrastinator: false,
      total-achievements: u0
    }
    (map-get? achievements { user: user })))
)

;; Check if article is stale (unread for long time)
(define-read-only (is-article-stale (article-id uint))
  (let
    (
      (article (unwrap! (map-get? articles { article-id: article-id }) err-article-not-found))
      (current-block stacks-block-height)
    )
    (ok (and 
      (not (get is-read article))
      (> (- current-block (get saved-at article)) decay-stale)))
  )
)

;; private functions

;; Calculate decay level based on days unread
(define-private (calculate-decay-level (days uint))
  (if (< days decay-fresh) "fresh"
    (if (< days decay-week) "aging"
      (if (< days decay-month) "stale"
        (if (< days decay-stale) "forgotten"
          "ancient"))))
)

;; Calculate decay score
(define-private (calculate-decay-score (days uint))
  (if (< days decay-fresh) days
    (if (< days decay-week) (* days u2)
      (if (< days decay-month) (* days u4)
        (* days u8))))
)

;; Update user achievements
(define-private (update-achievements (user principal))
  (match (map-get? user-stats { user: user })
    stats
    (let
      (
        (is-reader (>= (get total-read stats) achievement-reader))
        (is-hoarder (>= (get total-saved stats) achievement-hoarder))
        (is-procrastinator (>= (get currently-unread stats) achievement-procrastinator))
        (total (+ 
                 (if is-reader u1 u0)
                 (+ (if is-hoarder u1 u0)
                    (if is-procrastinator u1 u0))))
      )
      (begin
        (map-set achievements
          { user: user }
          {
            is-reader: is-reader,
            is-hoarder: is-hoarder,
            is-procrastinator: is-procrastinator,
            total-achievements: total
          }
        )
        true
      )
    )
    false
  )
)

