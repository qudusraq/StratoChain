;; StratoChain - Decentralized Aerial Trading Fleet Succession Protocol
;; A sophisticated smart contract system for managing succession protocols 
;; and resource allocation in aerial trading fleet operations on the Stacks blockchain

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-FLEET-ALREADY-AIRBORNE (err u101))
(define-constant ERR-FLEET-NOT-FOUND (err u102))
(define-constant ERR-INVALID-PILOT (err u103))
(define-constant ERR-PROTOCOL-LAUNCHED (err u104))
(define-constant ERR-INSUFFICIENT-CARGO (err u105))
(define-constant ERR-INVALID-ROUTE-DURATION (err u106))
(define-constant ERR-ZERO-FREIGHT (err u107))
(define-constant ERR-INVALID-COPILOT (err u108))
(define-constant ERR-INVALID-CARGO-TYPE (err u109))
(define-constant ERR-INVALID-FLIGHT-LOG (err u110))
(define-constant ERR-INVALID-FREIGHT-RATIO (err u111))

;; Constants for validation
(define-constant VALID-CARGO-TYPES (list 
    "LUXURY-GOODS"
    "NAVIGATION-TOOLS"
    "TRADE-GOODS"
    "AVIONICS-TECH"
    "CARGO-PODS"
    "ROUTE-CHARTS"
))

(define-constant MAX-FREIGHT-RATIO u100)
(define-constant MIN-FREIGHT-RATIO u1)
(define-constant MAX-ROUTE-DURATION u31536000) ;; 365 days in seconds
(define-constant MIN-ROUTE-DURATION u2592000) ;; 30 days in seconds

;; Data Maps - Core storage structures for StratoChain operations
(define-map stratochain-fleets
    principal
    {
        flying: bool,
        co-pilot: principal,
        last-protocol-update: uint,
        protocol-launched: bool,
        total-freight: uint
    }
)

(define-map stratochain-heirs
    { fleet-pilot: principal, heir: principal }
    {
        cargo-freight: uint,
        cargo-type: (string-ascii 14),
        flight-log: (optional (string-utf8 256))
    }
)

(define-map stratochain-pilot-records
    principal
    {
        last-landing-time: uint,
        trade-route: uint
    }
)

;; Define data variables
(define-data-var air-marshal principal tx-sender)
(define-data-var minimum-trade-route uint MIN-ROUTE-DURATION)
(define-data-var maximum-trade-route uint MAX-ROUTE-DURATION)

;; Private validation functions
(define-private (validate-flight-log (log (optional (string-utf8 256))))
    (match log
        flight-entry (and 
            (is-some log)
            (< (len flight-entry) u256)
            (> (len flight-entry) u0)
            (not (is-eq flight-entry u""))
        )
        true
    )
)

(define-private (validate-cargo-type (cargo (string-ascii 14)))
    (and
        (not (is-eq cargo ""))
        (is-some (index-of VALID-CARGO-TYPES cargo))
    )
)

(define-private (validate-freight-ratio (freight uint))
    (and 
        (>= freight MIN-FREIGHT-RATIO)
        (<= freight MAX-FREIGHT-RATIO)
    )
)

(define-private (validate-route-duration (route uint))
    (and 
        (>= route MIN-ROUTE-DURATION)
        (<= route MAX-ROUTE-DURATION)
        (> route u0)
    )
)

(define-private (sanitize-log (input (string-utf8 256)))
    (let 
        (
            (default-log u"INVALID")
        )
        (if (> (len input) u0)
            input
            default-log
        )
    )
)

(define-private (sanitize-route (route uint))
    (if (and (>= route MIN-ROUTE-DURATION) (<= route MAX-ROUTE-DURATION))
        route
        MIN-ROUTE-DURATION
    )
)

(define-private (sanitize-freight (freight uint))
    (if (and (>= freight MIN-FREIGHT-RATIO) (<= freight MAX-FREIGHT-RATIO))
        freight
        MIN-FREIGHT-RATIO
    )
)

;; Public functions - Core StratoChain functionality

;; Launch new aerial trading fleet with StratoChain protocol
(define-public (launch-fleet (co-pilot principal))
    (let
        (
            (pilot tx-sender)
        )
        (asserts! (not (is-eq co-pilot pilot)) ERR-INVALID-COPILOT)
        (asserts! (is-none (map-get? stratochain-fleets pilot)) ERR-FLEET-ALREADY-AIRBORNE)
        (ok (map-set stratochain-fleets
            pilot
            {
                flying: true,
                co-pilot: co-pilot,
                last-protocol-update: stacks-block-height,
                protocol-launched: false,
                total-freight: u0
            }
        ))
    )
)

;; Assign fleet heir with comprehensive input validation
(define-public (assign-heir (heir principal) (freight uint) (cargo (string-ascii 14)) (log (optional (string-utf8 256))))
    (let
        (
            (pilot tx-sender)
            (fleet-data (unwrap! (map-get? stratochain-fleets pilot) ERR-FLEET-NOT-FOUND))
            (current-heir-data (map-get? stratochain-heirs { fleet-pilot: pilot, heir: heir }))
            (current-freight (default-to u0 (get cargo-freight current-heir-data)))
            (sanitized-freight (sanitize-freight freight))
            (is-valid-freight (validate-freight-ratio sanitized-freight))
        )
        (asserts! (not (is-eq heir pilot)) ERR-INVALID-PILOT)
        (asserts! (not (get protocol-launched fleet-data)) ERR-PROTOCOL-LAUNCHED)
        (asserts! is-valid-freight ERR-ZERO-FREIGHT)
        (asserts! (validate-cargo-type cargo) ERR-INVALID-CARGO-TYPE)
        (asserts! (validate-flight-log log) ERR-INVALID-FLIGHT-LOG)
        (asserts! (<= (- (+ (get total-freight fleet-data) sanitized-freight) current-freight) MAX-FREIGHT-RATIO) ERR-INVALID-FREIGHT-RATIO)
        
        ;; Update total freight in fleet
        (map-set stratochain-fleets
            pilot
            (merge fleet-data { 
                total-freight: (- (+ (get total-freight fleet-data) sanitized-freight) current-freight), 
                last-protocol-update: stacks-block-height
            })
        )
        
        ;; Set heir data
        (ok (map-set stratochain-heirs
            { fleet-pilot: pilot, heir: heir }
            {
                cargo-freight: sanitized-freight,
                cargo-type: cargo,
                flight-log: log
            }
        ))
    )
)

;; Submit landing report with enhanced route validation
(define-public (submit-landing-report (optional-route (optional uint)))
    (let
        (
            (pilot tx-sender)
            (current-time stacks-block-height)
            (raw-route (match optional-route
                route route
                (var-get minimum-trade-route)
            ))
            (sanitized-route (sanitize-route raw-route))
        )
        (asserts! (validate-route-duration sanitized-route) ERR-INVALID-ROUTE-DURATION)
        
        (ok (map-set stratochain-pilot-records
            pilot
            {
                last-landing-time: current-time,
                trade-route: sanitized-route
            }
        ))
    )
)

;; Execute StratoChain succession protocol
(define-public (execute-succession-protocol (fleet-pilot principal))
    (let
        (
            (copilot tx-sender)
            (fleet-data (unwrap! (map-get? stratochain-fleets fleet-pilot) ERR-FLEET-NOT-FOUND))
            (records-data (unwrap! (map-get? stratochain-pilot-records fleet-pilot) ERR-FLEET-NOT-FOUND))
        )
        (asserts! (is-eq copilot (get co-pilot fleet-data)) ERR-ACCESS-DENIED)
        (asserts! (get flying fleet-data) ERR-ACCESS-DENIED)
        (asserts! (not (get protocol-launched fleet-data)) ERR-PROTOCOL-LAUNCHED)
        (asserts! (> stacks-block-height (+ (get last-landing-time records-data) (get trade-route records-data))) ERR-ACCESS-DENIED)
        (asserts! (> (get total-freight fleet-data) u0) ERR-INVALID-PILOT)
        
        (ok (map-set stratochain-fleets
            fleet-pilot
            (merge fleet-data { 
                protocol-launched: true,
                flying: false,
                last-protocol-update: stacks-block-height
            })
        ))
    )
)

;; Ground fleet from StratoChain network
(define-public (ground-fleet)
    (let
        (
            (pilot tx-sender)
            (fleet-data (unwrap! (map-get? stratochain-fleets pilot) ERR-FLEET-NOT-FOUND))
        )
        (asserts! (not (get protocol-launched fleet-data)) ERR-PROTOCOL-LAUNCHED)
        (ok (map-set stratochain-fleets
            pilot
            (merge fleet-data { 
                flying: false,
                last-protocol-update: stacks-block-height
            })
        ))
    )
)

;; Update co-pilot in StratoChain system
(define-public (update-co-pilot (new-copilot principal))
    (let
        (
            (pilot tx-sender)
            (fleet-data (unwrap! (map-get? stratochain-fleets pilot) ERR-FLEET-NOT-FOUND))
        )
        (asserts! (not (is-eq new-copilot pilot)) ERR-INVALID-COPILOT)
        (asserts! (not (get protocol-launched fleet-data)) ERR-PROTOCOL-LAUNCHED)
        (ok (map-set stratochain-fleets
            pilot
            (merge fleet-data { 
                co-pilot: new-copilot,
                last-protocol-update: stacks-block-height
            })
        ))
    )
)

;; Read-only functions - StratoChain data access

;; Get fleet details from StratoChain registry
(define-read-only (get-fleet (pilot principal))
    (map-get? stratochain-fleets pilot)
)

;; Get heir details from StratoChain system
(define-read-only (get-heir (fleet-pilot principal) (heir principal))
    (map-get? stratochain-heirs { fleet-pilot: fleet-pilot, heir: heir })
)

;; Check if fleet is flying in StratoChain network
(define-read-only (is-fleet-flying (pilot principal))
    (match (map-get? stratochain-fleets pilot)
        fleet-data (and (get flying fleet-data) (not (get protocol-launched fleet-data)))
        false
    )
)

;; Get pilot records from StratoChain monitoring
(define-read-only (get-pilot-records (pilot principal))
    (map-get? stratochain-pilot-records pilot)
)

;; Get valid cargo types supported by StratoChain
(define-read-only (get-valid-cargo-types)
    VALID-CARGO-TYPES
)

;; Calculate time since last landing
(define-private (time-since-last-landing (pilot principal))
    (match (map-get? stratochain-pilot-records pilot)
        records-data (- stacks-block-height  (get last-landing-time records-data))
        u0
    )
)