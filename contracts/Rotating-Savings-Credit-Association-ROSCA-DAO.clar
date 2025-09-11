(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-not-active (err u104))
(define-constant err-already-received (err u105))
(define-constant err-not-turn (err u106))
(define-constant err-cycle-not-complete (err u107))

(define-data-var rosca-active bool false)
(define-data-var contribution-amount uint u0)
(define-data-var max-members uint u0)
(define-data-var current-round uint u0)
(define-data-var current-recipient uint u0)
(define-data-var cycle-start-block uint u0)
(define-data-var round-duration uint u144)

(define-map members principal {
    index: uint,
    contributed: bool,
    has-received: bool,
    join-block: uint
})

(define-map member-list uint principal)
(define-data-var member-count uint u0)
(define-data-var total-pool uint u0)

(define-read-only (get-rosca-info)
    {
        active: (var-get rosca-active),
        contribution: (var-get contribution-amount),
        max-members: (var-get max-members),
        current-round: (var-get current-round),
        current-recipient: (var-get current-recipient),
        member-count: (var-get member-count),
        total-pool: (var-get total-pool),
        cycle-start: (var-get cycle-start-block),
        round-duration: (var-get round-duration)
    }
)

(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

(define-read-only (get-member-by-index (index uint))
    (map-get? member-list index)
)

(define-read-only (get-current-recipient)
    (map-get? member-list (var-get current-recipient))
)

(define-public (initialize-rosca (contribution uint) (max-participants uint) (duration uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (var-get rosca-active)) err-already-member)
        (var-set contribution-amount contribution)
        (var-set max-members max-participants)
        (var-set round-duration duration)
        (var-set rosca-active true)
        (var-set cycle-start-block stacks-block-height)
        (ok true)
    )
)

(define-public (join-rosca)
    (let
        (
            (member-index (+ (var-get member-count) u1))
        )
        (asserts! (var-get rosca-active) err-not-active)
        (asserts! (is-none (map-get? members tx-sender)) err-already-member)
        (asserts! (< (var-get member-count) (var-get max-members)) err-insufficient-funds)
        
        (try! (stx-transfer? (var-get contribution-amount) tx-sender (as-contract tx-sender)))
        
        (map-set members tx-sender {
            index: member-index,
            contributed: true,
            has-received: false,
            join-block: stacks-block-height
        })
        (map-set member-list member-index tx-sender)
        (var-set member-count member-index)
        (var-set total-pool (+ (var-get total-pool) (var-get contribution-amount)))
        (ok member-index)
    )
)

(define-public (contribute-round)
    (let
        (
            (member-data (unwrap! (map-get? members tx-sender) err-not-member))
        )
        (asserts! (var-get rosca-active) err-not-active)
        (asserts! (not (get contributed member-data)) err-already-member)
        
        (try! (stx-transfer? (var-get contribution-amount) tx-sender (as-contract tx-sender)))
        
        (map-set members tx-sender (merge member-data { contributed: true }))
        (var-set total-pool (+ (var-get total-pool) (var-get contribution-amount)))
        (ok true)
    )
)

(define-public (claim-payout)
    (let
        (
            (member-data (unwrap! (map-get? members tx-sender) err-not-member))
            (current-round-num (var-get current-round))
            (member-index (get index member-data))
            (expected-recipient (+ (mod current-round-num (var-get member-count)) u1))
        )
        (asserts! (var-get rosca-active) err-not-active)
        (asserts! (not (get has-received member-data)) err-already-received)
        (asserts! (is-eq member-index expected-recipient) err-not-turn)
        (asserts! (>= (var-get member-count) (var-get max-members)) err-cycle-not-complete)
        
        (let
            (
                (payout-amount (* (var-get contribution-amount) (var-get member-count)))
            )
            (try! (as-contract (stx-transfer? payout-amount tx-sender tx-sender)))
            (map-set members tx-sender (merge member-data { has-received: true }))
            (var-set current-recipient expected-recipient)
            (var-set total-pool (- (var-get total-pool) payout-amount))
            (ok payout-amount)
        )
    )
)

(define-public (advance-round)
    (let
        (
            (blocks-passed (- stacks-block-height (var-get cycle-start-block)))
            (rounds-passed (/ blocks-passed (var-get round-duration)))
        )
        (asserts! (var-get rosca-active) err-not-active)
        (asserts! (>= (var-get member-count) (var-get max-members)) err-cycle-not-complete)
        
        (if (> rounds-passed (var-get current-round))
            (begin
                (var-set current-round rounds-passed)
                (ok rounds-passed)
            )
            (ok (var-get current-round))
        )
    )
)

(define-public (emergency-withdraw)
    (let
        (
            (member-data (unwrap! (map-get? members tx-sender) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set rosca-active false)
        (as-contract (stx-transfer? (stx-get-balance tx-sender) tx-sender contract-owner))
    )
)

(define-read-only (get-contract-balance)
    (stx-get-balance (as-contract tx-sender))
)
