;; FixDAO - Decentralized Building Maintenance Scheduler
;; A blockchain-based system for managing building maintenance jobs with verified records

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-worker-not-registered (err u105))
(define-constant err-building-not-registered (err u106))
(define-constant err-invalid-assignment (err u107))
(define-constant err-job-not-assigned (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-worker-inactive (err u110))

;; Job status codes
(define-constant status-created u1)
(define-constant status-assigned u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-verified u5)
(define-constant status-disputed u6)

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-emergency u4)

;; Data Variables
(define-data-var job-nonce uint u0)
(define-data-var building-nonce uint u0)
(define-data-var total-workers uint u0)
(define-data-var total-jobs-completed uint u0)

;; Data Maps

;; Worker registry
(define-map workers
  principal
  {
    registered-at: uint,
    total-jobs: uint,
    completed-jobs: uint,
    active-jobs: uint,
    is-active: bool,
    reputation-score: uint,
    total-earned: uint
  }
)

;; Building registry
(define-map buildings
  uint
  {
    owner: principal,
    location-hash: (buff 32),
    registered-at: uint,
    total-jobs: uint,
    active-jobs: uint,
    last-maintenance: uint
  }
)

;; Maintenance job records
(define-map maintenance-jobs
  uint
  {
    building-id: uint,
    creator: principal,
    assigned-worker: (optional principal),
    description: (string-ascii 256),
    priority: uint,
    status: uint,
    payment-amount: uint,
    created-at: uint,
    assigned-at: uint,
    started-at: uint,
    completed-at: uint,
    verified-at: uint,
    verification-hash: (optional (buff 32))
  }
)

;; Worker job assignments tracking
(define-map worker-job-list
  { worker: principal, job-id: uint }
  bool
)

;; Building job tracking
(define-map building-job-list
  { building-id: uint, job-id: uint }
  bool
)

;; Dispute records
(define-map job-disputes
  uint
  {
    job-id: uint,
    submitted-by: principal,
    reason: (string-ascii 256),
    submitted-at: uint,
    resolved: bool
  }
)

;; Building ownership
(define-map building-ownership
  uint
  principal
)

;; Read-only functions

(define-read-only (get-job-details (job-id uint))
  (ok (map-get? maintenance-jobs job-id))
)

(define-read-only (get-worker-info (worker principal))
  (ok (map-get? workers worker))
)

(define-read-only (get-building-info (building-id uint))
  (ok (map-get? buildings building-id))
)

(define-read-only (get-building-owner (building-id uint))
  (ok (map-get? building-ownership building-id))
)

(define-read-only (is-worker-registered (worker principal))
  (ok (is-some (map-get? workers worker)))
)

(define-read-only (is-building-registered (building-id uint))
  (ok (is-some (map-get? buildings building-id)))
)

(define-read-only (get-current-job-nonce)
  (ok (var-get job-nonce))
)

(define-read-only (get-current-building-nonce)
  (ok (var-get building-nonce))
)

(define-read-only (get-total-workers)
  (ok (var-get total-workers))
)

(define-read-only (get-total-jobs-completed)
  (ok (var-get total-jobs-completed))
)

(define-read-only (calculate-worker-rating (worker principal))
  (let
    (
      (worker-data (unwrap! (map-get? workers worker) err-not-found))
      (completed (get completed-jobs worker-data))
      (total (get total-jobs worker-data))
    )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* completed u100) total))
    )
  )
)

(define-read-only (check-worker-job-assignment (worker principal) (job-id uint))
  (ok (default-to false (map-get? worker-job-list { worker: worker, job-id: job-id })))
)

(define-read-only (check-building-job-link (building-id uint) (job-id uint))
  (ok (default-to false (map-get? building-job-list { building-id: building-id, job-id: job-id })))
)

(define-read-only (get-dispute-info (job-id uint))
  (ok (map-get? job-disputes job-id))
)

;; Public functions

(define-public (register-worker)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? workers caller)) err-already-exists)
    (map-set workers
      caller
      {
        registered-at: stacks-block-height,
        total-jobs: u0,
        completed-jobs: u0,
        active-jobs: u0,
        is-active: true,
        reputation-score: u100,
        total-earned: u0
      }
    )
    (var-set total-workers (+ (var-get total-workers) u1))
    (ok true)
  )
)

(define-public (update-worker-status (active bool))
  (let
    (
      (caller tx-sender)
      (worker-data (unwrap! (map-get? workers caller) err-worker-not-registered))
    )
    (map-set workers
      caller
      (merge worker-data { is-active: active })
    )
    (ok true)
  )
)

(define-public (register-building (location-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (new-building-id (+ (var-get building-nonce) u1))
    )
    (map-set buildings
      new-building-id
      {
        owner: caller,
        location-hash: location-hash,
        registered-at: stacks-block-height,
        total-jobs: u0,
        active-jobs: u0,
        last-maintenance: u0
      }
    )
    (map-set building-ownership new-building-id caller)
    (var-set building-nonce new-building-id)
    (ok new-building-id)
  )
)

(define-public (create-maintenance-job
  (building-id uint)
  (description (string-ascii 256))
  (priority uint)
  (payment-amount uint)
  )
  (let
    (
      (caller tx-sender)
      (building-owner (unwrap! (map-get? building-ownership building-id) err-building-not-registered))
      (building-data (unwrap! (map-get? buildings building-id) err-building-not-registered))
      (new-job-id (+ (var-get job-nonce) u1))
    )
    (asserts! (is-eq caller building-owner) err-unauthorized)
    (asserts! (> payment-amount u0) err-invalid-amount)
    (asserts! (and (>= priority priority-low) (<= priority priority-emergency)) err-invalid-status)
    
    (map-set maintenance-jobs
      new-job-id
      {
        building-id: building-id,
        creator: caller,
        assigned-worker: none,
        description: description,
        priority: priority,
        status: status-created,
        payment-amount: payment-amount,
        created-at: stacks-block-height,
        assigned-at: u0,
        started-at: u0,
        completed-at: u0,
        verified-at: u0,
        verification-hash: none
      }
    )
    
    (map-set building-job-list
      { building-id: building-id, job-id: new-job-id }
      true
    )
    
    (map-set buildings
      building-id
      (merge building-data {
        total-jobs: (+ (get total-jobs building-data) u1),
        active-jobs: (+ (get active-jobs building-data) u1)
      })
    )
    
    (var-set job-nonce new-job-id)
    (ok new-job-id)
  )
)

(define-public (assign-job-to-worker (job-id uint) (worker principal))
  (let
    (
      (caller tx-sender)
      (job-data (unwrap! (map-get? maintenance-jobs job-id) err-not-found))
      (worker-data (unwrap! (map-get? workers worker) err-worker-not-registered))
      (building-owner (unwrap! (map-get? building-ownership (get building-id job-data)) err-building-not-registered))
    )
    (asserts! (is-eq caller building-owner) err-unauthorized)
    (asserts! (is-eq (get status job-data) status-created) err-invalid-status)
    (asserts! (get is-active worker-data) err-worker-inactive)
    
    (map-set maintenance-jobs
      job-id
      (merge job-data {
        assigned-worker: (some worker),
        status: status-assigned,
        assigned-at: stacks-block-height
      })
    )
    
    (map-set worker-job-list
      { worker: worker, job-id: job-id }
      true
    )
    
    (map-set workers
      worker
      (merge worker-data {
        total-jobs: (+ (get total-jobs worker-data) u1),
        active-jobs: (+ (get active-jobs worker-data) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (start-job (job-id uint))
  (let
    (
      (caller tx-sender)
      (job-data (unwrap! (map-get? maintenance-jobs job-id) err-not-found))
      (assigned-worker (unwrap! (get assigned-worker job-data) err-job-not-assigned))
    )
    (asserts! (is-eq caller assigned-worker) err-unauthorized)
    (asserts! (is-eq (get status job-data) status-assigned) err-invalid-status)
    
    (map-set maintenance-jobs
      job-id
      (merge job-data {
        status: status-in-progress,
        started-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (complete-job (job-id uint) (completion-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (job-data (unwrap! (map-get? maintenance-jobs job-id) err-not-found))
      (assigned-worker (unwrap! (get assigned-worker job-data) err-job-not-assigned))
    )
    (asserts! (is-eq caller assigned-worker) err-unauthorized)
    (asserts! (is-eq (get status job-data) status-in-progress) err-invalid-status)
    
    (map-set maintenance-jobs
      job-id
      (merge job-data {
        status: status-completed,
        completed-at: stacks-block-height,
        verification-hash: (some completion-hash)
      })
    )
    
    (ok true)
  )
)

(define-public (verify-job (job-id uint) (verification-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (job-data (unwrap! (map-get? maintenance-jobs job-id) err-not-found))
      (building-owner (unwrap! (map-get? building-ownership (get building-id job-data)) err-building-not-registered))
      (building-data (unwrap! (map-get? buildings (get building-id job-data)) err-building-not-registered))
      (assigned-worker (unwrap! (get assigned-worker job-data) err-job-not-assigned))
      (worker-data (unwrap! (map-get? workers assigned-worker) err-worker-not-registered))
    )
    (asserts! (is-eq caller building-owner) err-unauthorized)
    (asserts! (is-eq (get status job-data) status-completed) err-invalid-status)
    
    (map-set maintenance-jobs
      job-id
      (merge job-data {
        status: status-verified,
        verified-at: stacks-block-height,
        verification-hash: (some verification-hash)
      })
    )
    
    (map-set workers
      assigned-worker
      (merge worker-data {
        completed-jobs: (+ (get completed-jobs worker-data) u1),
        active-jobs: (- (get active-jobs worker-data) u1),
        total-earned: (+ (get total-earned worker-data) (get payment-amount job-data))
      })
    )
    
    (map-set buildings
      (get building-id job-data)
      (merge building-data {
        active-jobs: (- (get active-jobs building-data) u1),
        last-maintenance: stacks-block-height
      })
    )
    
    (var-set total-jobs-completed (+ (var-get total-jobs-completed) u1))
    (ok true)
  )
)

(define-public (submit-dispute (job-id uint) (reason (string-ascii 256)))
  (let
    (
      (caller tx-sender)
      (job-data (unwrap! (map-get? maintenance-jobs job-id) err-not-found))
      (building-owner (unwrap! (map-get? building-ownership (get building-id job-data)) err-building-not-registered))
      (assigned-worker (get assigned-worker job-data))
    )
    (asserts! 
      (or 
        (is-eq caller building-owner)
        (is-eq (some caller) assigned-worker)
      )
      err-unauthorized
    )
    (asserts! 
      (or
        (is-eq (get status job-data) status-completed)
        (is-eq (get status job-data) status-in-progress)
      )
      err-invalid-status
    )
    
    (map-set maintenance-jobs
      job-id
      (merge job-data { status: status-disputed })
    )
    
    (map-set job-disputes
      job-id
      {
        job-id: job-id,
        submitted-by: caller,
        reason: reason,
        submitted-at: stacks-block-height,
        resolved: false
      }
    )
    
    (ok true)
  )
)

(define-public (resolve-dispute (job-id uint) (approve-completion bool))
  (let
    (
      (caller tx-sender)
      (job-data (unwrap! (map-get? maintenance-jobs job-id) err-not-found))
      (dispute-data (unwrap! (map-get? job-disputes job-id) err-not-found))
    )
    (asserts! (is-eq caller contract-owner) err-owner-only)
    (asserts! (is-eq (get status job-data) status-disputed) err-invalid-status)
    (asserts! (not (get resolved dispute-data)) err-invalid-status)
    
    (map-set job-disputes
      job-id
      (merge dispute-data { resolved: true })
    )
    
    (if approve-completion
      (map-set maintenance-jobs
        job-id
        (merge job-data { status: status-completed })
      )
      (map-set maintenance-jobs
        job-id
        (merge job-data { status: status-in-progress })
      )
    )
    
    (ok true)
  )
)

(define-public (cancel-job (job-id uint))
  (let
    (
      (caller tx-sender)
      (job-data (unwrap! (map-get? maintenance-jobs job-id) err-not-found))
      (building-owner (unwrap! (map-get? building-ownership (get building-id job-data)) err-building-not-registered))
      (building-data (unwrap! (map-get? buildings (get building-id job-data)) err-building-not-registered))
    )
    (asserts! (is-eq caller building-owner) err-unauthorized)
    (asserts! (is-eq (get status job-data) status-created) err-invalid-status)
    
    (map-set buildings
      (get building-id job-data)
      (merge building-data {
        active-jobs: (- (get active-jobs building-data) u1)
      })
    )
    
    (map-delete maintenance-jobs job-id)
    (ok true)
  )
)

;; title: fixdao-maintenance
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

