;; Personalized Training Optimizer
;; A smart contract for creating, managing, and adapting individualized training programs
;; based on athlete performance data, recovery metrics, and competition schedules.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-data (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-inactive-program (err u205))

;; Data Variables
(define-data-var next-program-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var total-programs uint u0)
(define-data-var total-sessions uint u0)

;; Data Maps

;; Store training programs
(define-map training-programs
  { program-id: uint }
  {
    athlete-id: uint,
    coach: principal,
    goal: (string-ascii 100),
    start-date: uint,
    end-date: uint,
    competition-date: uint,
    intensity-level: uint,
    volume-score: uint,
    focus-areas: (list 5 (string-ascii 50)),
    active: bool,
    created-at: uint
  }
)

;; Store training sessions
(define-map training-sessions
  { session-id: uint }
  {
    program-id: uint,
    athlete-id: uint,
    session-date: uint,
    session-type: (string-ascii 50),
    duration: uint,
    intensity: uint,
    completed: bool,
    performance-rating: uint,
    fatigue-level: uint,
    notes: (string-ascii 200)
  }
)

;; Store recovery metrics
(define-map recovery-tracking
  { athlete-id: uint, tracking-date: uint }
  {
    sleep-quality: uint,
    muscle-soreness: uint,
    resting-heart-rate: uint,
    readiness-score: uint,
    recovery-recommendations: (list 3 (string-ascii 100))
  }
)

;; Store nutrition plans
(define-map nutrition-protocols
  { athlete-id: uint, program-id: uint }
  {
    daily-calories: uint,
    protein-grams: uint,
    carb-grams: uint,
    fat-grams: uint,
    hydration-liters: uint,
    supplements: (list 5 (string-ascii 50)),
    meal-timing: (list 5 (string-ascii 50))
  }
)

;; Store adaptation triggers
(define-map program-adaptations
  { program-id: uint, adaptation-date: uint }
  {
    reason: (string-ascii 150),
    previous-intensity: uint,
    new-intensity: uint,
    previous-volume: uint,
    new-volume: uint,
    adapted-by: principal
  }
)

;; Store tapering strategies for competitions
(define-map tapering-plans
  { athlete-id: uint, competition-date: uint }
  {
    taper-start-date: uint,
    volume-reduction-rate: uint,
    intensity-maintenance: uint,
    predicted-peak-date: uint,
    strategy-notes: (string-ascii 200)
  }
)

;; Track overtraining indicators
(define-map overtraining-monitoring
  { athlete-id: uint }
  {
    consecutive-high-intensity-days: uint,
    average-fatigue-score: uint,
    recovery-deficit: uint,
    rest-recommended: bool,
    last-rest-day: uint
  }
)

;; Public Functions

;; Create new training program
(define-public (create-training-program
  (athlete-id uint)
  (goal (string-ascii 100))
  (start-date uint)
  (end-date uint)
  (competition-date uint)
  (intensity-level uint)
  (volume-score uint)
  (focus-areas (list 5 (string-ascii 50))))
  (let
    (
      (program-id (var-get next-program-id))
    )
    (asserts! (and (<= intensity-level u10) (<= volume-score u100)) err-invalid-data)
    (asserts! (and (< start-date end-date) (< end-date competition-date)) err-invalid-data)
    
    (map-set training-programs
      { program-id: program-id }
      {
        athlete-id: athlete-id,
        coach: tx-sender,
        goal: goal,
        start-date: start-date,
        end-date: end-date,
        competition-date: competition-date,
        intensity-level: intensity-level,
        volume-score: volume-score,
        focus-areas: focus-areas,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-program-id (+ program-id u1))
    (var-set total-programs (+ (var-get total-programs) u1))
    (ok program-id)
  )
)

;; Log training session
(define-public (log-training-session
  (program-id uint)
  (athlete-id uint)
  (session-type (string-ascii 50))
  (duration uint)
  (intensity uint)
  (performance-rating uint)
  (fatigue-level uint)
  (notes (string-ascii 200)))
  (let
    (
      (session-id (var-get next-session-id))
      (program (unwrap! (map-get? training-programs { program-id: program-id }) err-not-found))
    )
    (asserts! (get active program) err-inactive-program)
    (asserts! (and (<= intensity u10) (<= performance-rating u10) (<= fatigue-level u10)) err-invalid-data)
    
    (map-set training-sessions
      { session-id: session-id }
      {
        program-id: program-id,
        athlete-id: athlete-id,
        session-date: stacks-block-height,
        session-type: session-type,
        duration: duration,
        intensity: intensity,
        completed: true,
        performance-rating: performance-rating,
        fatigue-level: fatigue-level,
        notes: notes
      }
    )
    
    (var-set next-session-id (+ session-id u1))
    (var-set total-sessions (+ (var-get total-sessions) u1))
    
    ;; Check for overtraining indicators
    (check-overtraining athlete-id intensity fatigue-level)
    
    (ok session-id)
  )
)

;; Update recovery metrics
(define-public (update-recovery-metrics
  (athlete-id uint)
  (sleep-quality uint)
  (muscle-soreness uint)
  (resting-heart-rate uint)
  (recommendations (list 3 (string-ascii 100))))
  (let
    (
      (readiness-score (calculate-readiness sleep-quality muscle-soreness))
    )
    (asserts! (and (<= sleep-quality u10) (<= muscle-soreness u10)) err-invalid-data)
    
    (map-set recovery-tracking
      { athlete-id: athlete-id, tracking-date: stacks-block-height }
      {
        sleep-quality: sleep-quality,
        muscle-soreness: muscle-soreness,
        resting-heart-rate: resting-heart-rate,
        readiness-score: readiness-score,
        recovery-recommendations: recommendations
      }
    )
    (ok true)
  )
)

;; Set nutrition protocol
(define-public (set-nutrition-protocol
  (athlete-id uint)
  (program-id uint)
  (daily-calories uint)
  (protein-grams uint)
  (carb-grams uint)
  (fat-grams uint)
  (hydration-liters uint)
  (supplements (list 5 (string-ascii 50)))
  (meal-timing (list 5 (string-ascii 50))))
  (let
    (
      (program (unwrap! (map-get? training-programs { program-id: program-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get coach program)) (is-eq tx-sender contract-owner)) err-unauthorized)
    
    (map-set nutrition-protocols
      { athlete-id: athlete-id, program-id: program-id }
      {
        daily-calories: daily-calories,
        protein-grams: protein-grams,
        carb-grams: carb-grams,
        fat-grams: fat-grams,
        hydration-liters: hydration-liters,
        supplements: supplements,
        meal-timing: meal-timing
      }
    )
    (ok true)
  )
)

;; Adapt training program based on performance
(define-public (adapt-program
  (program-id uint)
  (new-intensity uint)
  (new-volume uint)
  (reason (string-ascii 150)))
  (let
    (
      (program (unwrap! (map-get? training-programs { program-id: program-id }) err-not-found))
      (previous-intensity (get intensity-level program))
      (previous-volume (get volume-score program))
    )
    (asserts! (or (is-eq tx-sender (get coach program)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (and (<= new-intensity u10) (<= new-volume u100)) err-invalid-data)
    
    ;; Update program
    (map-set training-programs
      { program-id: program-id }
      (merge program { intensity-level: new-intensity, volume-score: new-volume })
    )
    
    ;; Log adaptation
    (map-set program-adaptations
      { program-id: program-id, adaptation-date: stacks-block-height }
      {
        reason: reason,
        previous-intensity: previous-intensity,
        new-intensity: new-intensity,
        previous-volume: previous-volume,
        new-volume: new-volume,
        adapted-by: tx-sender
      }
    )
    (ok true)
  )
)

;; Create tapering plan for competition
(define-public (create-tapering-plan
  (athlete-id uint)
  (competition-date uint)
  (taper-start-date uint)
  (volume-reduction-rate uint)
  (intensity-maintenance uint)
  (strategy-notes (string-ascii 200)))
  (begin
    (asserts! (< taper-start-date competition-date) err-invalid-data)
    (asserts! (and (<= volume-reduction-rate u100) (<= intensity-maintenance u100)) err-invalid-data)
    
    (map-set tapering-plans
      { athlete-id: athlete-id, competition-date: competition-date }
      {
        taper-start-date: taper-start-date,
        volume-reduction-rate: volume-reduction-rate,
        intensity-maintenance: intensity-maintenance,
        predicted-peak-date: (- competition-date u1),
        strategy-notes: strategy-notes
      }
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get training program
(define-read-only (get-training-program (program-id uint))
  (ok (unwrap! (map-get? training-programs { program-id: program-id }) err-not-found))
)

;; Get training session
(define-read-only (get-training-session (session-id uint))
  (ok (unwrap! (map-get? training-sessions { session-id: session-id }) err-not-found))
)

;; Get recovery metrics
(define-read-only (get-recovery-metrics (athlete-id uint) (tracking-date uint))
  (ok (unwrap! (map-get? recovery-tracking { athlete-id: athlete-id, tracking-date: tracking-date }) err-not-found))
)

;; Get nutrition protocol
(define-read-only (get-nutrition-protocol (athlete-id uint) (program-id uint))
  (ok (unwrap! (map-get? nutrition-protocols { athlete-id: athlete-id, program-id: program-id }) err-not-found))
)

;; Get tapering plan
(define-read-only (get-tapering-plan (athlete-id uint) (competition-date uint))
  (ok (unwrap! (map-get? tapering-plans { athlete-id: athlete-id, competition-date: competition-date }) err-not-found))
)

;; Get overtraining status
(define-read-only (get-overtraining-status (athlete-id uint))
  (ok (unwrap! (map-get? overtraining-monitoring { athlete-id: athlete-id }) err-not-found))
)

;; Get total programs count
(define-read-only (get-total-programs)
  (ok (var-get total-programs))
)

;; Get total sessions count
(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

;; Private Functions

;; Calculate readiness score from recovery metrics
(define-private (calculate-readiness (sleep-quality uint) (muscle-soreness uint))
  (let
    (
      (sleep-component (* sleep-quality u6))
      (soreness-penalty (* muscle-soreness u4))
    )
    (if (>= sleep-component soreness-penalty)
      (- sleep-component soreness-penalty)
      u0
    )
  )
)

;; Check for overtraining indicators
(define-private (check-overtraining (athlete-id uint) (intensity uint) (fatigue uint))
  (let
    (
      (current-status (default-to
        { consecutive-high-intensity-days: u0, average-fatigue-score: u0, recovery-deficit: u0, rest-recommended: false, last-rest-day: u0 }
        (map-get? overtraining-monitoring { athlete-id: athlete-id })
      ))
      (high-intensity-days (if (>= intensity u8) (+ (get consecutive-high-intensity-days current-status) u1) u0))
      (new-avg-fatigue (/ (+ (* (get average-fatigue-score current-status) u9) fatigue) u10))
      (needs-rest (or (>= high-intensity-days u5) (>= new-avg-fatigue u8)))
    )
    (map-set overtraining-monitoring
      { athlete-id: athlete-id }
      {
        consecutive-high-intensity-days: high-intensity-days,
        average-fatigue-score: new-avg-fatigue,
        recovery-deficit: (if needs-rest (+ (get recovery-deficit current-status) u1) u0),
        rest-recommended: needs-rest,
        last-rest-day: (if (< intensity u3) stacks-block-height (get last-rest-day current-status))
      }
    )
  )
)


;; title: personalized-training-optimizer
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

