(define-constant err-unauthorized (err u200))
(define-constant err-invalid-score (err u201))
(define-constant max-trust-score u1000)

(define-map member-reputation principal {
    trust-score: uint,
    total-cycles: uint,
    completed-cycles: uint,
    missed-contributions: uint,
    on-time-claims: uint,
    last-updated: uint
})

(define-map cycle-participation principal {
    cycle-id: uint,
    joined-block: uint,
    contribution-count: uint,
    claimed-payout: bool,
    cycle-completed: bool
})

(define-data-var current-cycle-id uint u1)

(define-read-only (get-member-reputation (member principal))
    (map-get? member-reputation member)
)

(define-read-only (get-trust-score (member principal))
    (default-to u0 (get trust-score (map-get? member-reputation member)))
)

(define-read-only (calculate-reliability-ratio (member principal))
    (let
        (
            (rep (map-get? member-reputation member))
        )
        (if (is-some rep)
            (let
                (
                    (data (unwrap-panic rep))
                    (total (get total-cycles data))
                    (completed (get completed-cycles data))
                )
                (if (> total u0)
                    (/ (* completed u100) total)
                    u0
                )
            )
            u0
        )
    )
)

(define-public (initialize-member-reputation (member principal))
    (begin
        (asserts! (is-none (map-get? member-reputation member)) err-invalid-score)
        (map-set member-reputation member {
            trust-score: u500,
            total-cycles: u0,
            completed-cycles: u0,
            missed-contributions: u0,
            on-time-claims: u0,
            last-updated: stacks-block-height
        })
        (ok true)
    )
)

(define-public (update-contribution-score (member principal) (contributed bool))
    (let
        (
            (current-rep (default-to {
                trust-score: u500,
                total-cycles: u0,
                completed-cycles: u0,
                missed-contributions: u0,
                on-time-claims: u0,
                last-updated: u0
            } (map-get? member-reputation member)))
            (score-change (if contributed u10 (- u20)))
            (new-score (if contributed 
                (let ((increased-score (+ (get trust-score current-rep) score-change)))
                    (if (> increased-score max-trust-score) max-trust-score increased-score))
                (if (>= (get trust-score current-rep) u20) 
                    (- (get trust-score current-rep) u20) 
                    u0)))
        )
        (map-set member-reputation member (merge current-rep {
            trust-score: new-score,
            missed-contributions: (if contributed 
                (get missed-contributions current-rep)
                (+ (get missed-contributions current-rep) u1)),
            last-updated: stacks-block-height
        }))
        (ok new-score)
    )
)
