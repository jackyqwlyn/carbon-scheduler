;; title: carbon-scheduler
;; version: 1.0.0
;; summary: Automated scheduled carbon credit purchases and retirement activities
;; description: This contract enables users to schedule periodic carbon credit purchases
;;              and automatic retirement of credits to offset carbon emissions.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-schedule (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-schedule-not-due (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-paused (err u108))

;; Minimum interval between purchases (in blocks, ~10 minutes)
(define-constant min-purchase-interval u100)

;; data vars
;;
(define-data-var contract-paused bool false)
(define-data-var schedule-counter uint u0)
(define-data-var total-credits-purchased uint u0)
(define-data-var total-credits-retired uint u0)

;; data maps
;;

;; Schedule structure: user -> schedule-id -> schedule details
(define-map schedules
    { user: principal, schedule-id: uint }
    {
        active: bool,
        purchase-amount: uint,          ;; Amount of STX to spend per purchase
        interval-blocks: uint,          ;; Blocks between purchases
        last-purchase-block: uint,      ;; Last executed block
        total-purchases: uint,          ;; Total purchases made
        auto-retire: bool,              ;; Whether to automatically retire credits
        beneficiary: (optional principal) ;; Optional beneficiary for retirement
    }
)

;; User's carbon credit balance
(define-map carbon-balances
    { user: principal }
    { balance: uint }
)

;; Retirement records
(define-map retirement-records
    { user: principal, retirement-id: uint }
    {
        amount: uint,
        block-height: uint,
        beneficiary: (optional principal),
        memo: (string-ascii 256)
    }
)

;; Counter for retirement IDs per user
(define-map retirement-counters
    { user: principal }
    { count: uint }
)

;; public functions
;;

;; Create a new scheduled purchase plan
(define-public (create-schedule (purchase-amount uint) (interval-blocks uint) (auto-retire bool) (beneficiary (optional principal)))
    (let
        (
            (caller tx-sender)
            (schedule-id (+ (var-get schedule-counter) u1))
        )
        ;; Validations
        (asserts! (not (var-get contract-paused)) err-paused)
        (asserts! (> purchase-amount u0) err-invalid-amount)
        (asserts! (>= interval-blocks min-purchase-interval) err-invalid-schedule)

        ;; Create the schedule
        (map-set schedules
            { user: caller, schedule-id: schedule-id }
            {
                active: true,
                purchase-amount: purchase-amount,
                interval-blocks: interval-blocks,
                last-purchase-block: stacks-block-height,
                total-purchases: u0,
                auto-retire: auto-retire,
                beneficiary: beneficiary
            }
        )

        ;; Update counter
        (var-set schedule-counter schedule-id)

        (ok schedule-id)
    )
)

;; Execute a scheduled purchase (can be called by anyone when due)
(define-public (execute-schedule (user principal) (schedule-id uint))
    (let
        (
            (schedule (unwrap! (map-get? schedules { user: user, schedule-id: schedule-id }) err-not-found))
            (blocks-since-last (- stacks-block-height (get last-purchase-block schedule)))
            (credits-to-add (get purchase-amount schedule))
        )
        ;; Validations
        (asserts! (not (var-get contract-paused)) err-paused)
        (asserts! (get active schedule) err-unauthorized)
        (asserts! (>= blocks-since-last (get interval-blocks schedule)) err-schedule-not-due)

        ;; Simulate carbon credit purchase (in production, this would interact with a credit token)
        ;; For now, we'll just add to the user's balance
        (unwrap-panic (add-carbon-credits user credits-to-add))

        ;; Update schedule
        (map-set schedules
            { user: user, schedule-id: schedule-id }
            (merge schedule {
                last-purchase-block: stacks-block-height,
                total-purchases: (+ (get total-purchases schedule) u1)
            })
        )

        ;; Update global counter
        (var-set total-credits-purchased (+ (var-get total-credits-purchased) credits-to-add))

        ;; Auto-retire if enabled
        (if (get auto-retire schedule)
            (try! (retire-credits-internal user credits-to-add (get beneficiary schedule) "Automated retirement"))
            u0
        )

        (ok true)
    )
)

;; Manually retire carbon credits
(define-public (retire-credits (amount uint) (beneficiary (optional principal)) (memo (string-ascii 256)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-paused)
        (asserts! (> amount u0) err-invalid-amount)

        (retire-credits-internal caller amount beneficiary memo)
    )
)

;; Update an existing schedule
(define-public (update-schedule (schedule-id uint) (active bool) (purchase-amount uint) (interval-blocks uint) (auto-retire bool) (beneficiary (optional principal)))
    (let
        (
            (caller tx-sender)
            (existing-schedule (unwrap! (map-get? schedules { user: caller, schedule-id: schedule-id }) err-not-found))
        )
        ;; Validations
        (asserts! (> purchase-amount u0) err-invalid-amount)
        (asserts! (>= interval-blocks min-purchase-interval) err-invalid-schedule)

        ;; Update schedule
        (map-set schedules
            { user: caller, schedule-id: schedule-id }
            (merge existing-schedule {
                active: active,
                purchase-amount: purchase-amount,
                interval-blocks: interval-blocks,
                auto-retire: auto-retire,
                beneficiary: beneficiary
            })
        )

        (ok true)
    )
)

;; Cancel/deactivate a schedule
(define-public (cancel-schedule (schedule-id uint))
    (let
        (
            (caller tx-sender)
            (existing-schedule (unwrap! (map-get? schedules { user: caller, schedule-id: schedule-id }) err-not-found))
        )
        (map-set schedules
            { user: caller, schedule-id: schedule-id }
            (merge existing-schedule { active: false })
        )

        (ok true)
    )
)

;; Admin function to pause/unpause contract
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused paused)
        (ok true)
    )
)

;; read only functions
;;

;; Get schedule details
(define-read-only (get-schedule (user principal) (schedule-id uint))
    (map-get? schedules { user: user, schedule-id: schedule-id })
)

;; Check if a schedule is due for execution
(define-read-only (is-schedule-due (user principal) (schedule-id uint))
    (match (map-get? schedules { user: user, schedule-id: schedule-id })
        schedule
        (let
            (
                (blocks-since-last (- stacks-block-height (get last-purchase-block schedule)))
            )
            (ok (and
                (get active schedule)
                (>= blocks-since-last (get interval-blocks schedule))
            ))
        )
        err-not-found
    )
)

;; Get carbon credit balance
(define-read-only (get-carbon-balance (user principal))
    (default-to
        { balance: u0 }
        (map-get? carbon-balances { user: user })
    )
)

;; Get retirement record
(define-read-only (get-retirement-record (user principal) (retirement-id uint))
    (map-get? retirement-records { user: user, retirement-id: retirement-id })
)

;; Get total retirement count for a user
(define-read-only (get-retirement-count (user principal))
    (default-to
        { count: u0 }
        (map-get? retirement-counters { user: user })
    )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-credits-purchased: (var-get total-credits-purchased),
        total-credits-retired: (var-get total-credits-retired),
        schedule-counter: (var-get schedule-counter),
        paused: (var-get contract-paused)
    })
)

;; Get contract status
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; private functions
;;

;; Internal function to add carbon credits to a user's balance
(define-private (add-carbon-credits (user principal) (amount uint))
    (let
        (
            (current-balance (get balance (get-carbon-balance user)))
            (new-balance (+ current-balance amount))
        )
        (map-set carbon-balances
            { user: user }
            { balance: new-balance }
        )
        (ok true)
    )
)

;; Internal function to retire credits
(define-private (retire-credits-internal (user principal) (amount uint) (beneficiary (optional principal)) (memo (string-ascii 256)))
    (let
        (
            (current-balance (get balance (get-carbon-balance user)))
            (retirement-count (get count (get-retirement-count user)))
            (new-retirement-id (+ retirement-count u1))
        )
        ;; Check sufficient balance
        (asserts! (>= current-balance amount) err-insufficient-balance)

        ;; Deduct from balance
        (map-set carbon-balances
            { user: user }
            { balance: (- current-balance amount) }
        )

        ;; Record retirement
        (map-set retirement-records
            { user: user, retirement-id: new-retirement-id }
            {
                amount: amount,
                block-height: stacks-block-height,
                beneficiary: beneficiary,
                memo: memo
            }
        )

        ;; Update retirement counter
        (map-set retirement-counters
            { user: user }
            { count: new-retirement-id }
        )

        ;; Update global counter
        (var-set total-credits-retired (+ (var-get total-credits-retired) amount))

        (ok new-retirement-id)
    )
)
