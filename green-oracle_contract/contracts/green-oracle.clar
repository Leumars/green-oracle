;; title: green-oracle
;; version: 1.0.0
;; summary: A decentralized oracle for carbon credit price feeds and market data
;; description: This contract provides reliable price feeds and market data for carbon credit trading platforms.
;;              It supports multiple carbon credit types, oracle management, and price update mechanisms.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_PRICE (err u101))
(define-constant ERR_INVALID_ORACLE (err u102))
(define-constant ERR_ORACLE_EXISTS (err u103))
(define-constant ERR_ORACLE_NOT_FOUND (err u104))
(define-constant ERR_STALE_PRICE (err u105))
(define-constant ERR_INVALID_CARBON_TYPE (err u106))

;; Maximum age of price data in blocks (approximately 24 hours assuming 10 min blocks)
(define-constant MAX_PRICE_AGE u144)

;; data vars
;;
(define-data-var contract-paused bool false)

;; data maps
;;

;; Map of authorized oracle addresses
(define-map authorized-oracles
    principal
    {
        active: bool,
        added-at: uint,
        total-updates: uint
    }
)

;; Carbon credit price data
;; carbon-type examples: "VCS", "GS", "CAR", "ACR" (different carbon credit standards)
(define-map carbon-prices
    (string-ascii 20)  ;; carbon-type identifier
    {
        price: uint,           ;; price in micro-USD (1 USD = 1,000,000 micro-USD)
        last-update: uint,     ;; block height of last update
        oracle: principal,     ;; oracle that provided the update
        volume-24h: uint       ;; 24-hour trading volume in micro-USD
    }
)

;; Price history tracking (last 10 updates per carbon type)
(define-map price-history
    {carbon-type: (string-ascii 20), index: uint}
    {
        price: uint,
        timestamp: uint,
        oracle: principal
    }
)

;; Track history index for each carbon type
(define-map history-index
    (string-ascii 20)
    uint
)

;; public functions
;;

;; Add a new authorized oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? authorized-oracles oracle)) ERR_ORACLE_EXISTS)
        (ok (map-set authorized-oracles oracle {
            active: true,
            added-at: stacks-block-height,
            total-updates: u0
        }))
    )
)

;; Remove an authorized oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? authorized-oracles oracle)) ERR_ORACLE_NOT_FOUND)
        (ok (map-delete authorized-oracles oracle))
    )
)

;; Update oracle status (activate/deactivate)
(define-public (update-oracle-status (oracle principal) (active bool))
    (let
        (
            (oracle-data (unwrap! (map-get? authorized-oracles oracle) ERR_ORACLE_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (map-set authorized-oracles oracle (merge oracle-data {active: active})))
    )
)

;; Update carbon credit price
(define-public (update-price
    (carbon-type (string-ascii 20))
    (price uint)
    (volume-24h uint))
    (let
        (
            (oracle-data (unwrap! (map-get? authorized-oracles tx-sender) ERR_UNAUTHORIZED))
            (current-index (default-to u0 (map-get? history-index carbon-type)))
            (next-index (mod (+ current-index u1) u10))
        )
        (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
        (asserts! (get active oracle-data) ERR_UNAUTHORIZED)
        (asserts! (> price u0) ERR_INVALID_PRICE)

        ;; Update current price
        (map-set carbon-prices carbon-type {
            price: price,
            last-update: stacks-block-height,
            oracle: tx-sender,
            volume-24h: volume-24h
        })

        ;; Store in price history
        (map-set price-history
            {carbon-type: carbon-type, index: next-index}
            {
                price: price,
                timestamp: stacks-block-height,
                oracle: tx-sender
            }
        )

        ;; Update history index
        (map-set history-index carbon-type next-index)

        ;; Update oracle stats
        (map-set authorized-oracles tx-sender
            (merge oracle-data {total-updates: (+ (get total-updates oracle-data) u1)})
        )

        (ok true)
    )
)

;; Emergency pause function
(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set contract-paused true))
    )
)

;; Resume contract
(define-public (resume-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set contract-paused false))
    )
)

;; read only functions
;;

;; Get current price for a carbon credit type
(define-read-only (get-price (carbon-type (string-ascii 20)))
    (ok (map-get? carbon-prices carbon-type))
)

;; Get price with freshness check
(define-read-only (get-fresh-price (carbon-type (string-ascii 20)))
    (let
        (
            (price-data (unwrap! (map-get? carbon-prices carbon-type) ERR_INVALID_CARBON_TYPE))
        )
        (asserts! (<= (- stacks-block-height (get last-update price-data)) MAX_PRICE_AGE) ERR_STALE_PRICE)
        (ok price-data)
    )
)

;; Get oracle information
(define-read-only (get-oracle-info (oracle principal))
    (ok (map-get? authorized-oracles oracle))
)

;; Check if oracle is authorized and active
(define-read-only (is-oracle-active (oracle principal))
    (match (map-get? authorized-oracles oracle)
        oracle-data (ok (get active oracle-data))
        (ok false)
    )
)

;; Get price history entry
(define-read-only (get-price-history (carbon-type (string-ascii 20)) (index uint))
    (ok (map-get? price-history {carbon-type: carbon-type, index: index}))
)

;; Get current history index for a carbon type
(define-read-only (get-history-index (carbon-type (string-ascii 20)))
    (ok (default-to u0 (map-get? history-index carbon-type)))
)

;; Check if contract is paused
(define-read-only (is-paused)
    (ok (var-get contract-paused))
)

;; Get contract owner
(define-read-only (get-owner)
    (ok CONTRACT_OWNER)
)

;; Get the last N price entries for manual average calculation
;; Returns a tuple with sum and count for client-side processing
(define-read-only (get-price-data-for-average (carbon-type (string-ascii 20)) (num-entries uint))
    (let
        (
            (entries (if (> num-entries u10) u10 num-entries))
            (current-idx (default-to u0 (map-get? history-index carbon-type)))
            (entry-0 (map-get? price-history {carbon-type: carbon-type, index: (mod current-idx u10)}))
            (entry-1 (map-get? price-history {carbon-type: carbon-type, index: (mod (if (> current-idx u0) (- current-idx u1) u9) u10)}))
            (entry-2 (map-get? price-history {carbon-type: carbon-type, index: (mod (if (> current-idx u1) (- current-idx u2) u8) u10)}))
            (entry-3 (map-get? price-history {carbon-type: carbon-type, index: (mod (if (> current-idx u2) (- current-idx u3) u7) u10)}))
            (entry-4 (map-get? price-history {carbon-type: carbon-type, index: (mod (if (> current-idx u3) (- current-idx u4) u6) u10)}))
        )
        (ok {
            entry-0: entry-0,
            entry-1: entry-1,
            entry-2: entry-2,
            entry-3: entry-3,
            entry-4: entry-4
        })
    )
)

;; private functions
;;
