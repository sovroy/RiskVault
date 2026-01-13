;; title: RiskVault
;; version: 1.0.0
;; summary: Geopolitical risk oracle for tradeable synthetic instruments
;; description: Synthesizes sovereign stability and conflict metrics into tradeable
;; synthetic instruments for hedging regional instability

;; traits
;;

;; token definitions
;; Fungible token representing risk exposure units
(define-fungible-token risk-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-region (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-oracle-not-found (err u105))
(define-constant err-instrument-not-found (err u106))
(define-constant err-invalid-risk-score (err u107))
(define-constant err-position-not-found (err u108))
(define-constant err-instrument-inactive (err u109))

;; Risk score constants (0-1000 scale)
(define-constant min-risk-score u0)
(define-constant max-risk-score u1000)
(define-constant critical-risk-threshold u800)

;; data vars
;;
(define-data-var oracle-count uint u0)
(define-data-var instrument-count uint u0)
(define-data-var position-count uint u0)
(define-data-var total-collateral uint u0)

;; data maps
;;

;; Oracle data providers (authorized entities that can submit risk data)
(define-map oracles
    principal
    {
        active: bool,
        submissions: uint,
        last-update: uint
    }
)

;; Regional risk metrics
(define-map regional-metrics
    {region: (string-ascii 50)}
    {
        sovereignty-score: uint,      ;; 0-1000: higher = more stable
        conflict-intensity: uint,     ;; 0-1000: higher = more conflict
        economic-stability: uint,     ;; 0-1000: higher = more stable
        composite-risk: uint,         ;; 0-1000: higher = more risk
        last-updated: uint,
        update-count: uint
    }
)

;; Synthetic risk instruments
(define-map risk-instruments
    {instrument-id: uint}
    {
        region: (string-ascii 50),
        instrument-type: (string-ascii 20),  ;; "long-risk" or "short-risk"
        strike-risk: uint,                    ;; Risk level at creation
        collateral-required: uint,            ;; Per unit in microSTX
        active: bool,
        created-at: uint,
        maturity: uint                        ;; Block height for settlement
    }
)

;; User positions in risk instruments
(define-map positions
    {position-id: uint}
    {
        holder: principal,
        instrument-id: uint,
        units: uint,
        collateral-locked: uint,
        entry-risk: uint,
        opened-at: uint
    }
)

;; User position indices for lookups
(define-map user-positions
    {user: principal, instrument-id: uint}
    {position-id: uint}
)

;; Collateral balances
(define-map collateral-balances
    principal
    uint
)

;; public functions
;;

;; Oracle Management

;; Add authorized oracle provider
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set oracles oracle {
            active: true,
            submissions: u0,
            last-update: burn-block-height
        })
        (ok true)
    )
)

;; Remove oracle authorization
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set oracles oracle {
            active: false,
            submissions: u0,
            last-update: burn-block-height
        })
        (ok true)
    )
)

;; Submit regional risk data (oracle only)
(define-public (submit-risk-data
    (region (string-ascii 50))
    (sovereignty-score uint)
    (conflict-intensity uint)
    (economic-stability uint))
    (let
        (
            (oracle-data (unwrap! (map-get? oracles tx-sender) err-not-authorized))
            (composite-risk (calculate-composite-risk sovereignty-score conflict-intensity economic-stability))
        )
        (asserts! (get active oracle-data) err-not-authorized)
        (asserts! (<= sovereignty-score max-risk-score) err-invalid-risk-score)
        (asserts! (<= conflict-intensity max-risk-score) err-invalid-risk-score)
        (asserts! (<= economic-stability max-risk-score) err-invalid-risk-score)

        ;; Update regional metrics
        (match (map-get? regional-metrics {region: region})
            existing-metrics
            (map-set regional-metrics {region: region}
                {
                    sovereignty-score: sovereignty-score,
                    conflict-intensity: conflict-intensity,
                    economic-stability: economic-stability,
                    composite-risk: composite-risk,
                    last-updated: burn-block-height,
                    update-count: (+ (get update-count existing-metrics) u1)
                })
            (map-set regional-metrics {region: region}
                {
                    sovereignty-score: sovereignty-score,
                    conflict-intensity: conflict-intensity,
                    economic-stability: economic-stability,
                    composite-risk: composite-risk,
                    last-updated: burn-block-height,
                    update-count: u1
                })
        )

        ;; Update oracle stats
        (map-set oracles tx-sender {
            active: true,
            submissions: (+ (get submissions oracle-data) u1),
            last-update: burn-block-height
        })

        (ok composite-risk)
    )
)

;; Instrument Management

;; Create a new risk instrument
(define-public (create-instrument
    (region (string-ascii 50))
    (instrument-type (string-ascii 20))
    (collateral-required uint)
    (maturity-blocks uint))
    (let
        (
            (instrument-id (+ (var-get instrument-count) u1))
            (metrics (unwrap! (map-get? regional-metrics {region: region}) err-invalid-region))
            (strike-risk (get composite-risk metrics))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> collateral-required u0) err-invalid-amount)
        (asserts! (or (is-eq instrument-type "long-risk") (is-eq instrument-type "short-risk")) err-invalid-amount)

        (map-set risk-instruments {instrument-id: instrument-id}
            {
                region: region,
                instrument-type: instrument-type,
                strike-risk: strike-risk,
                collateral-required: collateral-required,
                active: true,
                created-at: burn-block-height,
                maturity: (+ burn-block-height maturity-blocks)
            })

        (var-set instrument-count instrument-id)
        (ok instrument-id)
    )
)

;; Deactivate an instrument
(define-public (deactivate-instrument (instrument-id uint))
    (let
        (
            (instrument (unwrap! (map-get? risk-instruments {instrument-id: instrument-id}) err-instrument-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set risk-instruments {instrument-id: instrument-id}
            (merge instrument {active: false})))
    )
)

;; Position Management

;; Deposit collateral
(define-public (deposit-collateral (amount uint))
    (let
        (
            (current-balance (default-to u0 (map-get? collateral-balances tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set collateral-balances tx-sender (+ current-balance amount))
        (var-set total-collateral (+ (var-get total-collateral) amount))
        (ok (+ current-balance amount))
    )
)

;; Withdraw collateral
(define-public (withdraw-collateral (amount uint))
    (let
        (
            (current-balance (default-to u0 (map-get? collateral-balances tx-sender)))
        )
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set collateral-balances tx-sender (- current-balance amount))
        (var-set total-collateral (- (var-get total-collateral) amount))
        (ok (- current-balance amount))
    )
)

;; Open a position in a risk instrument
(define-public (open-position (instrument-id uint) (units uint))
    (let
        (
            (instrument (unwrap! (map-get? risk-instruments {instrument-id: instrument-id}) err-instrument-not-found))
            (collateral-needed (* units (get collateral-required instrument)))
            (user-balance (default-to u0 (map-get? collateral-balances tx-sender)))
            (position-id (+ (var-get position-count) u1))
            (current-metrics (unwrap! (map-get? regional-metrics {region: (get region instrument)}) err-invalid-region))
        )
        (asserts! (get active instrument) err-instrument-inactive)
        (asserts! (> units u0) err-invalid-amount)
        (asserts! (>= user-balance collateral-needed) err-insufficient-balance)

        ;; Lock collateral
        (map-set collateral-balances tx-sender (- user-balance collateral-needed))

        ;; Create position
        (map-set positions {position-id: position-id}
            {
                holder: tx-sender,
                instrument-id: instrument-id,
                units: units,
                collateral-locked: collateral-needed,
                entry-risk: (get composite-risk current-metrics),
                opened-at: burn-block-height
            })

        ;; Create user position index
        (map-set user-positions {user: tx-sender, instrument-id: instrument-id}
            {position-id: position-id})

        (var-set position-count position-id)

        ;; Mint risk tokens
        (try! (ft-mint? risk-token units tx-sender))

        (ok position-id)
    )
)

;; Close a position and settle
(define-public (close-position (position-id uint))
    (let
        (
            (position (unwrap! (map-get? positions {position-id: position-id}) err-position-not-found))
            (instrument (unwrap! (map-get? risk-instruments {instrument-id: (get instrument-id position)}) err-instrument-not-found))
            (current-metrics (unwrap! (map-get? regional-metrics {region: (get region instrument)}) err-invalid-region))
            (payout (calculate-payout
                (get instrument-type instrument)
                (get entry-risk position)
                (get composite-risk current-metrics)
                (get collateral-locked position)))
            (user-balance (default-to u0 (map-get? collateral-balances (get holder position))))
        )
        (asserts! (is-eq tx-sender (get holder position)) err-not-authorized)

        ;; Burn risk tokens
        (try! (ft-burn? risk-token (get units position) tx-sender))

        ;; Return collateral plus/minus payout
        (map-set collateral-balances (get holder position) (+ user-balance payout))

        ;; Remove position
        (map-delete positions {position-id: position-id})
        (map-delete user-positions {user: tx-sender, instrument-id: (get instrument-id position)})

        (ok payout)
    )
)

;; read only functions
;;

;; Get oracle info
(define-read-only (get-oracle (oracle principal))
    (ok (map-get? oracles oracle))
)

;; Get regional risk metrics
(define-read-only (get-regional-metrics (region (string-ascii 50)))
    (ok (map-get? regional-metrics {region: region}))
)

;; Get instrument details
(define-read-only (get-instrument (instrument-id uint))
    (ok (map-get? risk-instruments {instrument-id: instrument-id}))
)

;; Get position details
(define-read-only (get-position (position-id uint))
    (ok (map-get? positions {position-id: position-id}))
)

;; Get user's position for an instrument
(define-read-only (get-user-position (user principal) (instrument-id uint))
    (match (map-get? user-positions {user: user, instrument-id: instrument-id})
        position-ref (ok (map-get? positions {position-id: (get position-id position-ref)}))
        (ok none)
    )
)

;; Get collateral balance
(define-read-only (get-collateral-balance (user principal))
    (ok (default-to u0 (map-get? collateral-balances user)))
)

;; Get risk token balance
(define-read-only (get-risk-token-balance (user principal))
    (ok (ft-get-balance risk-token user))
)

;; Get contract stats
(define-read-only (get-contract-stats)
    (ok {
        oracle-count: (var-get oracle-count),
        instrument-count: (var-get instrument-count),
        position-count: (var-get position-count),
        total-collateral: (var-get total-collateral)
    })
)

;; Check if region risk is critical
(define-read-only (is-critical-risk (region (string-ascii 50)))
    (match (map-get? regional-metrics {region: region})
        metrics (ok (>= (get composite-risk metrics) critical-risk-threshold))
        (ok false)
    )
)

;; private functions
;;

;; Calculate composite risk score from individual metrics
(define-private (calculate-composite-risk
    (sovereignty-score uint)
    (conflict-intensity uint)
    (economic-stability uint))
    (let
        (
            ;; Inverse of stability scores and add conflict
            (risk-from-sovereignty (- max-risk-score sovereignty-score))
            (risk-from-economy (- max-risk-score economic-stability))
            (risk-from-conflict conflict-intensity)
            ;; Weighted average: 30% sovereignty, 40% conflict, 30% economy
            (weighted-risk (/ (+ (* risk-from-sovereignty u30)
                                 (* risk-from-conflict u40)
                                 (* risk-from-economy u30)) u100))
        )
        weighted-risk
    )
)

;; Calculate payout for a position based on risk movement
(define-private (calculate-payout
    (instrument-type (string-ascii 20))
    (entry-risk uint)
    (current-risk uint)
    (collateral uint))
    (let
        (
            (risk-delta (if (>= current-risk entry-risk)
                           (- current-risk entry-risk)
                           u0))
            (risk-decrease (if (< current-risk entry-risk)
                              (- entry-risk current-risk)
                              u0))
        )
        (if (is-eq instrument-type "long-risk")
            ;; Long risk: profit when risk increases
            (if (> risk-delta u0)
                (+ collateral (/ (* collateral risk-delta) max-risk-score))
                (if (> risk-decrease u0)
                    (- collateral (/ (* collateral risk-decrease) max-risk-score))
                    collateral))
            ;; Short risk: profit when risk decreases
            (if (> risk-decrease u0)
                (+ collateral (/ (* collateral risk-decrease) max-risk-score))
                (if (> risk-delta u0)
                    (- collateral (/ (* collateral risk-delta) max-risk-score))
                    collateral))
        )
    )
)
