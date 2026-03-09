;; MeterFi - Blockchain Smart Meter Tokenization Contract
;; Tracks utility consumption through tokenized smart meter readings

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-meter-exists (err u102))
(define-constant err-meter-not-found (err u103))
(define-constant err-invalid-reading (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-bill-not-found (err u106))
(define-constant err-bill-already-paid (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-meter-inactive (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-reading-not-found (err u111))
(define-constant err-validator-exists (err u112))
(define-constant err-not-validator (err u113))

;; Token configuration
(define-constant token-decimals u6)
(define-constant token-symbol "MTRFI")

;; Meter status codes
(define-constant status-active u1)
(define-constant status-inactive u2)
(define-constant status-maintenance u3)

;; Utility types
(define-constant utility-electricity u1)
(define-constant utility-water u2)
(define-constant utility-gas u3)

;; Data Variables
(define-data-var total-token-supply uint u0)
(define-data-var total-meters uint u0)
(define-data-var total-readings uint u0)
(define-data-var total-bills uint u0)
(define-data-var base-rate uint u100)

;; Data Maps

;; Meter registry with comprehensive metadata
(define-map meters
    { meter-id: uint }
    {
        owner: principal,
        utility-provider: principal,
        utility-type: uint,
        location: (string-ascii 100),
        status: uint,
        registered-at: uint,
        last-reading: uint,
        total-consumption: uint
    }
)

;; Consumption readings with validation tracking
(define-map readings
    { reading-id: uint }
    {
        meter-id: uint,
        reading-value: uint,
        timestamp: uint,
        validator: principal,
        consumption-delta: uint,
        previous-reading-id: uint
    }
)

;; Token balances for consumption credits
(define-map token-balances
    { holder: principal }
    { balance: uint }
)

;; Utility bills with payment tracking
(define-map bills
    { bill-id: uint }
    {
        meter-id: uint,
        consumer: principal,
        amount-due: uint,
        period-start: uint,
        period-end: uint,
        consumption-units: uint,
        paid: bool,
        paid-at: uint
    }
)

;; Authorized validators for reading submissions
(define-map authorized-validators
    { validator: principal }
    { authorized: bool, added-at: uint }
)

;; Meter ownership mapping for quick lookups
(define-map owner-meters
    { owner: principal, meter-id: uint }
    { active: bool }
)

;; Consumption aggregation by time period
(define-map period-consumption
    { meter-id: uint, period: uint }
    { total-units: uint, reading-count: uint }
)

;; Private Functions

(define-private (get-token-balance (account principal))
    (default-to u0 
        (get balance (map-get? token-balances { holder: account }))
    )
)

(define-private (set-token-balance (account principal) (amount uint))
    (map-set token-balances { holder: account } { balance: amount })
)

(define-private (calculate-bill-amount (consumption uint) (rate uint))
    (* consumption rate)
)

(define-private (get-current-period)
    (/ stacks-block-height u144)
)

(define-private (is-valid-utility-type (utility-type uint))
    (or 
        (is-eq utility-type utility-electricity)
        (or 
            (is-eq utility-type utility-water)
            (is-eq utility-type utility-gas)
        )
    )
)

(define-private (is-valid-status (status uint))
    (or 
        (is-eq status status-active)
        (or 
            (is-eq status status-inactive)
            (is-eq status status-maintenance)
        )
    )
)

;; Public Functions - Administrative

(define-public (add-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? authorized-validators { validator: validator })) err-validator-exists)
        (ok (map-set authorized-validators 
            { validator: validator }
            { authorized: true, added-at: stacks-block-height }
        ))
    )
)

(define-public (remove-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-validators { validator: validator }))
    )
)

(define-public (set-base-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-rate u0) err-invalid-amount)
        (ok (var-set base-rate new-rate))
    )
)

;; Public Functions - Meter Management

(define-public (register-meter 
    (owner principal)
    (utility-provider principal)
    (utility-type uint)
    (location (string-ascii 100))
)
    (let
        (
            (meter-id (+ (var-get total-meters) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-utility-type utility-type) err-invalid-reading)
        (asserts! (is-none (map-get? meters { meter-id: meter-id })) err-meter-exists)
        
        (map-set meters
            { meter-id: meter-id }
            {
                owner: owner,
                utility-provider: utility-provider,
                utility-type: utility-type,
                location: location,
                status: status-active,
                registered-at: stacks-block-height,
                last-reading: u0,
                total-consumption: u0
            }
        )
        
        (map-set owner-meters
            { owner: owner, meter-id: meter-id }
            { active: true }
        )
        
        (var-set total-meters meter-id)
        (ok meter-id)
    )
)

(define-public (update-meter-status (meter-id uint) (new-status uint))
    (let
        (
            (meter (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get owner meter))) err-not-authorized)
        (asserts! (is-valid-status new-status) err-invalid-status)
        
        (ok (map-set meters
            { meter-id: meter-id }
            (merge meter { status: new-status })
        ))
    )
)

(define-public (transfer-meter-ownership (meter-id uint) (new-owner principal))
    (let
        (
            (meter (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
        )
        (asserts! (is-eq tx-sender (get owner meter)) err-not-authorized)
        
        (map-delete owner-meters { owner: (get owner meter), meter-id: meter-id })
        
        (map-set owner-meters
            { owner: new-owner, meter-id: meter-id }
            { active: true }
        )
        
        (ok (map-set meters
            { meter-id: meter-id }
            (merge meter { owner: new-owner })
        ))
    )
)

;; Public Functions - Reading Submission

(define-public (submit-reading (meter-id uint) (reading-value uint))
    (let
        (
            (meter (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
            (reading-id (+ (var-get total-readings) u1))
            (last-reading-value (get last-reading meter))
            (consumption-delta (if (> reading-value last-reading-value) 
                (- reading-value last-reading-value) 
                u0
            ))
            (validator-record (unwrap! (map-get? authorized-validators { validator: tx-sender }) err-not-validator))
            (current-period (get-current-period))
        )
        (asserts! (get authorized validator-record) err-not-authorized)
        (asserts! (is-eq (get status meter) status-active) err-meter-inactive)
        (asserts! (>= reading-value last-reading-value) err-invalid-reading)
        
        (map-set readings
            { reading-id: reading-id }
            {
                meter-id: meter-id,
                reading-value: reading-value,
                timestamp: stacks-block-height,
                validator: tx-sender,
                consumption-delta: consumption-delta,
                previous-reading-id: (if (is-eq last-reading-value u0) u0 (- reading-id u1))
            }
        )
        
        (map-set meters
            { meter-id: meter-id }
            (merge meter {
                last-reading: reading-value,
                total-consumption: (+ (get total-consumption meter) consumption-delta)
            })
        )
        
        (let
            (
                (period-data (default-to 
                    { total-units: u0, reading-count: u0 }
                    (map-get? period-consumption { meter-id: meter-id, period: current-period })
                ))
            )
            (map-set period-consumption
                { meter-id: meter-id, period: current-period }
                {
                    total-units: (+ (get total-units period-data) consumption-delta),
                    reading-count: (+ (get reading-count period-data) u1)
                }
            )
        )
        
        (var-set total-readings reading-id)
        (ok reading-id)
    )
)

;; Public Functions - Token Management

(define-public (mint-consumption-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        
        (let
            (
                (current-balance (get-token-balance recipient))
            )
            (set-token-balance recipient (+ current-balance amount))
            (var-set total-token-supply (+ (var-get total-token-supply) amount))
            (ok amount)
        )
    )
)

(define-public (transfer-tokens (recipient principal) (amount uint))
    (let
        (
            (sender-balance (get-token-balance tx-sender))
            (recipient-balance (get-token-balance recipient))
        )
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        
        (set-token-balance tx-sender (- sender-balance amount))
        (set-token-balance recipient (+ recipient-balance amount))
        (ok amount)
    )
)

(define-public (burn-tokens (amount uint))
    (let
        (
            (sender-balance (get-token-balance tx-sender))
        )
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        
        (set-token-balance tx-sender (- sender-balance amount))
        (var-set total-token-supply (- (var-get total-token-supply) amount))
        (ok amount)
    )
)

;; Public Functions - Billing

(define-public (generate-bill 
    (meter-id uint)
    (period-start uint)
    (period-end uint)
    (consumption-units uint)
)
    (let
        (
            (meter (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
            (bill-id (+ (var-get total-bills) u1))
            (amount-due (calculate-bill-amount consumption-units (var-get base-rate)))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get utility-provider meter))) err-not-authorized)
        (asserts! (> consumption-units u0) err-invalid-amount)
        (asserts! (< period-start period-end) err-invalid-reading)
        
        (map-set bills
            { bill-id: bill-id }
            {
                meter-id: meter-id,
                consumer: (get owner meter),
                amount-due: amount-due,
                period-start: period-start,
                period-end: period-end,
                consumption-units: consumption-units,
                paid: false,
                paid-at: u0
            }
        )
        
        (var-set total-bills bill-id)
        (ok bill-id)
    )
)

(define-public (pay-bill (bill-id uint))
    (let
        (
            (bill (unwrap! (map-get? bills { bill-id: bill-id }) err-bill-not-found))
            (payer-balance (get-token-balance tx-sender))
        )
        (asserts! (is-eq tx-sender (get consumer bill)) err-not-authorized)
        (asserts! (not (get paid bill)) err-bill-already-paid)
        (asserts! (>= payer-balance (get amount-due bill)) err-insufficient-balance)
        
        (try! (burn-tokens (get amount-due bill)))
        
        (ok (map-set bills
            { bill-id: bill-id }
            (merge bill { paid: true, paid-at: stacks-block-height })
        ))
    )
)

;; Read-only Functions

(define-read-only (get-meter-info (meter-id uint))
    (map-get? meters { meter-id: meter-id })
)

(define-read-only (get-reading-info (reading-id uint))
    (map-get? readings { reading-id: reading-id })
)

(define-read-only (get-bill-info (bill-id uint))
    (map-get? bills { bill-id: bill-id })
)

(define-read-only (get-balance (account principal))
    (ok (get-token-balance account))
)

(define-read-only (get-total-supply)
    (ok (var-get total-token-supply))
)

(define-read-only (get-total-meters)
    (ok (var-get total-meters))
)

(define-read-only (get-total-readings)
    (ok (var-get total-readings))
)

(define-read-only (get-total-bills)
    (ok (var-get total-bills))
)

(define-read-only (get-base-rate)
    (ok (var-get base-rate))
)

(define-read-only (is-validator (validator principal))
    (match (map-get? authorized-validators { validator: validator })
        record (ok (get authorized record))
        (ok false)
    )
)

(define-read-only (get-period-consumption (meter-id uint) (period uint))
    (map-get? period-consumption { meter-id: meter-id, period: period })
)

(define-read-only (is-meter-owner (owner principal) (meter-id uint))
    (match (map-get? owner-meters { owner: owner, meter-id: meter-id })
        record (ok (get active record))
        (ok false)
    )
)

(define-read-only (get-token-info)
    (ok {
        symbol: token-symbol,
        decimals: token-decimals,
        total-supply: (var-get total-token-supply)
    })
)

(define-read-only (calculate-consumption-cost (consumption-units uint))
    (ok (calculate-bill-amount consumption-units (var-get base-rate)))
)

