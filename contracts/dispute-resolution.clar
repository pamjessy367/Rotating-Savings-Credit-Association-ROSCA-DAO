(define-constant err-not-member (err u300))
(define-constant err-already-voted (err u301))
(define-constant err-dispute-closed (err u302))
(define-constant err-invalid-dispute (err u303))
(define-constant err-voting-ended (err u304))

(define-data-var dispute-counter uint u0)
(define-data-var voting-period uint u1008)

(define-map disputes uint {
    raised-by: principal,
    accused: principal,
    dispute-type: (string-ascii 50),
    description: (string-ascii 200),
    votes-for: uint,
    votes-against: uint,
    created-block: uint,
    resolved: bool,
    resolution: (string-ascii 20)
})

(define-map dispute-votes { dispute-id: uint, voter: principal } bool)

(define-map member-registry principal bool)

(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes dispute-id)
)

(define-read-only (has-voted (dispute-id uint) (voter principal))
    (is-some (map-get? dispute-votes { dispute-id: dispute-id, voter: voter }))
)

(define-read-only (is-voting-active (dispute-id uint))
    (match (map-get? disputes dispute-id)
        dispute-data (let
            ((blocks-passed (- stacks-block-height (get created-block dispute-data))))
            (and (< blocks-passed (var-get voting-period)) (not (get resolved dispute-data)))
        )
        false
    )
)

(define-public (register-member)
    (begin
        (map-set member-registry tx-sender true)
        (ok true)
    )
)

(define-public (raise-dispute (accused principal) (dispute-type (string-ascii 50)) (description (string-ascii 200)))
    (let
        ((dispute-id (+ (var-get dispute-counter) u1)))
        (asserts! (default-to false (map-get? member-registry tx-sender)) err-not-member)
        (map-set disputes dispute-id {
            raised-by: tx-sender,
            accused: accused,
            dispute-type: dispute-type,
            description: description,
            votes-for: u0,
            votes-against: u0,
            created-block: stacks-block-height,
            resolved: false,
            resolution: ""
        })
        (var-set dispute-counter dispute-id)
        (ok dispute-id)
    )
)

(define-public (vote-on-dispute (dispute-id uint) (support bool))
    (let
        ((dispute-data (unwrap! (map-get? disputes dispute-id) err-invalid-dispute)))
        (asserts! (default-to false (map-get? member-registry tx-sender)) err-not-member)
        (asserts! (is-none (map-get? dispute-votes { dispute-id: dispute-id, voter: tx-sender })) err-already-voted)
        (asserts! (is-voting-active dispute-id) err-voting-ended)
        (map-set dispute-votes { dispute-id: dispute-id, voter: tx-sender } true)
        (map-set disputes dispute-id (merge dispute-data {
            votes-for: (if support (+ (get votes-for dispute-data) u1) (get votes-for dispute-data)),
            votes-against: (if support (get votes-against dispute-data) (+ (get votes-against dispute-data) u1))
        }))
        (ok true)
    )
)

(define-public (resolve-dispute (dispute-id uint))
    (let
        ((dispute-data (unwrap! (map-get? disputes dispute-id) err-invalid-dispute)))
        (asserts! (not (is-voting-active dispute-id)) err-voting-ended)
        (asserts! (not (get resolved dispute-data)) err-dispute-closed)
        (let
            ((resolution-outcome (if (> (get votes-for dispute-data) (get votes-against dispute-data)) "upheld" "dismissed")))
            (map-set disputes dispute-id (merge dispute-data {
                resolved: true,
                resolution: resolution-outcome
            }))
            (ok resolution-outcome)
        )
    )
)