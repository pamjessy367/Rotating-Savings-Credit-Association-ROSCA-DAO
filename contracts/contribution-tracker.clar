(define-constant err-not-authorized (err u400))
(define-constant err-invalid-round (err u401))
(define-constant err-grace-expired (err u402))

(define-data-var grace-period-blocks uint u72)
(define-data-var round-length-blocks uint u144)

(define-map round-contributions { member: principal, round: uint } {
    deadline-block: uint,
    grace-deadline-block: uint,
    contributed: bool,
    contribution-block: uint,
    on-time: bool
})

(define-map member-stats principal {
    total-rounds: uint,
    on-time-contributions: uint,
    grace-period-contributions: uint,
    missed-contributions: uint,
    current-streak: uint,
    best-streak: uint
})

(define-read-only (get-member-status (member principal) (round uint))
    (map-get? round-contributions { member: member, round: round })
)

(define-read-only (get-member-statistics (member principal))
    (map-get? member-stats member)
)

(define-read-only (is-within-grace-period (member principal) (round uint))
    (match (map-get? round-contributions { member: member, round: round })
        record (and 
            (< stacks-block-height (get grace-deadline-block record))
            (not (get contributed record)))
        false
    )
)

(define-read-only (calculate-punctuality-score (member principal))
    (match (map-get? member-stats member)
        stats (if (> (get total-rounds stats) u0)
            (/ (* (get on-time-contributions stats) u100) (get total-rounds stats))
            u100)
        u100
    )
)

(define-public (initialize-round-tracking (member principal) (round uint) (start-block uint))
    (let
        ((deadline (+ start-block (var-get round-length-blocks)))
         (grace-end (+ deadline (var-get grace-period-blocks))))
        (map-set round-contributions { member: member, round: round } {
            deadline-block: deadline,
            grace-deadline-block: grace-end,
            contributed: false,
            contribution-block: u0,
            on-time: false
        })
        (ok true)
    )
)

(define-public (record-contribution (member principal) (round uint))
    (let
        ((record (unwrap! (map-get? round-contributions { member: member, round: round }) err-invalid-round))
         (current-stats (default-to { total-rounds: u0, on-time-contributions: u0, grace-period-contributions: u0, 
                                       missed-contributions: u0, current-streak: u0, best-streak: u0 }
                         (map-get? member-stats member)))
         (is-on-time (< stacks-block-height (get deadline-block record)))
         (new-streak (if is-on-time (+ (get current-streak current-stats) u1) u0)))
        (asserts! (not (get contributed record)) err-not-authorized)
        (asserts! (< stacks-block-height (get grace-deadline-block record)) err-grace-expired)
        (map-set round-contributions { member: member, round: round } (merge record {
            contributed: true,
            contribution-block: stacks-block-height,
            on-time: is-on-time
        }))
        (map-set member-stats member {
            total-rounds: (+ (get total-rounds current-stats) u1),
            on-time-contributions: (if is-on-time (+ (get on-time-contributions current-stats) u1) 
                                     (get on-time-contributions current-stats)),
            grace-period-contributions: (if (not is-on-time) (+ (get grace-period-contributions current-stats) u1)
                                          (get grace-period-contributions current-stats)),
            missed-contributions: (get missed-contributions current-stats),
            current-streak: new-streak,
            best-streak: (if (> new-streak (get best-streak current-stats)) new-streak (get best-streak current-stats))
        })
        (ok is-on-time)
    )
)
