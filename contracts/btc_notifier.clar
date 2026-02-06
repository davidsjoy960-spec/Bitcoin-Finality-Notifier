(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-threshold (err u101))
(define-constant err-block-not-found (err u102))
(define-constant err-already-registered (err u103))
(define-constant err-monitoring-disabled (err u104))
(define-constant err-no-threshold (err u105))

(define-data-var finality-threshold-1 uint u6)
(define-data-var finality-threshold-2 uint u12)
(define-data-var finality-threshold-3 uint u100)
(define-data-var monitoring-enabled bool true)

(define-map tracked-blocks
    uint
    {
        stacks-height: uint,
        btc-height: uint,
        timestamp: uint,
        notified-t1: bool,
        notified-t2: bool,
        notified-t3: bool
    }
)

(define-map finality-events
    uint
    {
        btc-block: uint,
        stacks-block: uint,
        threshold-level: uint,
        confirmations: uint,
        event-height: uint
    }
)

(define-data-var event-counter uint u0)
(define-data-var total-blocks-tracked uint u0)
(define-data-var total-finality-notifications uint u0)

(define-read-only (get-finality-threshold (level uint))
    (ok (if (is-eq level u1)
        (var-get finality-threshold-1)
        (if (is-eq level u2)
            (var-get finality-threshold-2)
            (if (is-eq level u3)
                (var-get finality-threshold-3)
                u0))))
)

(define-read-only (get-all-thresholds)
    (ok {
        threshold-1: (var-get finality-threshold-1),
        threshold-2: (var-get finality-threshold-2),
        threshold-3: (var-get finality-threshold-3)
    })
)

(define-read-only (get-tracked-block (stacks-height uint))
    (ok (map-get? tracked-blocks stacks-height))
)

(define-read-only (get-finality-event (event-id uint))
    (ok (map-get? finality-events event-id))
)

(define-read-only (get-monitoring-status)
    (ok (var-get monitoring-enabled))
)

(define-read-only (get-stats)
    (ok {
        total-blocks: (var-get total-blocks-tracked),
        total-notifications: (var-get total-finality-notifications),
        event-count: (var-get event-counter),
        monitoring: (var-get monitoring-enabled)
    })
)

(define-read-only (check-finality-status (stacks-height uint))
    (let (
        (block-data (unwrap! (map-get? tracked-blocks stacks-height) err-block-not-found))
        (current-btc-height (unwrap-panic (get-block-info? burnchain-block-height stacks-height)))
        (btc-block (get btc-height block-data))
        (confirmations (if (>= current-btc-height btc-block)
                          (- current-btc-height btc-block)
                          u0))
        (t1 (var-get finality-threshold-1))
        (t2 (var-get finality-threshold-2))
        (t3 (var-get finality-threshold-3))
    )
    (ok {
        stacks-height: stacks-height,
        btc-height: btc-block,
        confirmations: confirmations,
        finalized-t1: (>= confirmations t1),
        finalized-t2: (>= confirmations t2),
        finalized-t3: (>= confirmations t3),
        notified-t1: (get notified-t1 block-data),
        notified-t2: (get notified-t2 block-data),
        notified-t3: (get notified-t3 block-data)
    }))
)

(define-public (register-block (stacks-height uint) (btc-height uint))
    (let (
        (existing-block (map-get? tracked-blocks stacks-height))
    )
    (asserts! (var-get monitoring-enabled) err-monitoring-disabled)
    (asserts! (is-none existing-block) err-already-registered)
    (map-set tracked-blocks stacks-height {
        stacks-height: stacks-height,
        btc-height: btc-height,
        timestamp: stacks-block-height,
        notified-t1: false,
        notified-t2: false,
        notified-t3: false
    })
    (var-set total-blocks-tracked (+ (var-get total-blocks-tracked) u1))
    (print {
        event: "block-registered",
        stacks-height: stacks-height,
        btc-height: btc-height
    })
    (ok true))
)

(define-public (check-and-notify-finality (stacks-height uint))
    (let (
        (block-data (unwrap! (map-get? tracked-blocks stacks-height) err-block-not-found))
        (current-btc-height (unwrap-panic (get-block-info? burnchain-block-height stacks-height)))
        (btc-block (get btc-height block-data))
        (confirmations (if (>= current-btc-height btc-block)
                          (- current-btc-height btc-block)
                          u0))
        (t1 (var-get finality-threshold-1))
        (t2 (var-get finality-threshold-2))
        (t3 (var-get finality-threshold-3))
        (notified-t1 (get notified-t1 block-data))
        (notified-t2 (get notified-t2 block-data))
        (notified-t3 (get notified-t3 block-data))
        (should-notify-t3 (and (>= confirmations t3) (not notified-t3)))
        (should-notify-t2 (and (>= confirmations t2) (not notified-t2)))
        (should-notify-t1 (and (>= confirmations t1) (not notified-t1)))
        (updated-data-t3 (if should-notify-t3
                            (merge block-data { notified-t3: true })
                            block-data))
        (updated-data-t2 (if should-notify-t2
                            (merge updated-data-t3 { notified-t2: true })
                            updated-data-t3))
        (updated-data-t1 (if should-notify-t1
                            (merge updated-data-t2 { notified-t1: true })
                            updated-data-t2))
    )
    (asserts! (var-get monitoring-enabled) err-monitoring-disabled)
    (if should-notify-t3
        (unwrap-panic (emit-finality-event stacks-height btc-block u3 confirmations))
        u0)
    (if should-notify-t2
        (unwrap-panic (emit-finality-event stacks-height btc-block u2 confirmations))
        u0)
    (if should-notify-t1
        (unwrap-panic (emit-finality-event stacks-height btc-block u1 confirmations))
        u0)
    (map-set tracked-blocks stacks-height updated-data-t1)
    (ok (or should-notify-t1 (or should-notify-t2 should-notify-t3))))
)

(define-private (emit-finality-event 
    (stacks-height uint) 
    (btc-block uint) 
    (threshold-level uint) 
    (confirmations uint))
    (let (
        (event-id (var-get event-counter))
    )
    (map-set finality-events event-id {
        btc-block: btc-block,
        stacks-block: stacks-height,
        threshold-level: threshold-level,
        confirmations: confirmations,
        event-height: stacks-block-height
    })
    (var-set event-counter (+ event-id u1))
    (var-set total-finality-notifications (+ (var-get total-finality-notifications) u1))
    (print {
        event: "finality-reached",
        stacks-height: stacks-height,
        btc-block: btc-block,
        threshold-level: threshold-level,
        confirmations: confirmations,
        event-id: event-id
    })
    (ok event-id))
)

(define-public (set-finality-threshold (level uint) (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-threshold u0) err-invalid-threshold)
        (asserts! (or (is-eq level u1) (is-eq level u2) (is-eq level u3)) err-no-threshold)
        (if (is-eq level u1)
            (var-set finality-threshold-1 new-threshold)
            (if (is-eq level u2)
                (var-set finality-threshold-2 new-threshold)
                (var-set finality-threshold-3 new-threshold)))
        (print {
            event: "threshold-updated",
            level: level,
            new-value: new-threshold
        })
        (ok true))
)

(define-public (toggle-monitoring)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set monitoring-enabled (not (var-get monitoring-enabled)))
        (print {
            event: "monitoring-toggled",
            enabled: (var-get monitoring-enabled)
        })
        (ok (var-get monitoring-enabled)))
)

(define-public (batch-check-finality (heights (list 50 uint)))
    (begin
        (asserts! (var-get monitoring-enabled) err-monitoring-disabled)
        (ok (map check-finality-for-height heights)))
)

(define-private (check-finality-for-height (height uint))
    (match (check-and-notify-finality height)
        success true
        error false)
)