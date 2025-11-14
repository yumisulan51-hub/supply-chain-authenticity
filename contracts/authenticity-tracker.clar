;; Supply Chain Authenticity Tracker
;; A comprehensive smart contract for tracking product authenticity and preventing counterfeits

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-PRODUCT (err u103))
(define-constant ERR-MANUFACTURER-NOT-AUTHORIZED (err u104))
(define-constant ERR-PRODUCT-NOT-ACTIVE (err u105))
(define-constant ERR-INVALID-TRANSFER (err u106))
(define-constant ERR-PRODUCT-RECALLED (err u107))
(define-constant ERR-ALREADY-FLAGGED (err u108))
(define-constant ERR-INVALID-STATUS (err u109))
(define-constant ERR-CANNOT-TRANSFER-TO-SELF (err u110))

;; Status codes for products
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-TRANSFERRED u2)
(define-constant STATUS-FLAGGED u3)
(define-constant STATUS-RECALLED u4)

;; Data variables
(define-data-var contract-admin principal tx-sender)
(define-data-var total-products uint u0)
(define-data-var total-manufacturers uint u0)
(define-data-var total-transfers uint u0)
(define-data-var system-paused bool false)

;; Data structure for manufacturers
(define-map manufacturers
  principal
  {
    authorized: bool,
    company-name: (string-ascii 100),
    registration-date: uint,
    total-products-registered: uint,
    reputation-score: uint,
    country-code: (string-ascii 3)
  }
)

;; Data structure for products
(define-map products
  (string-ascii 64)
  {
    product-id: (string-ascii 64),
    manufacturer: principal,
    current-owner: principal,
    manufacturing-date: uint,
    registration-block: uint,
    product-name: (string-ascii 100),
    product-category: (string-ascii 50),
    batch-number: (string-ascii 50),
    serial-number: (string-ascii 50),
    status: uint,
    transfer-count: uint,
    last-transfer-block: uint,
    verification-count: uint,
    flagged-count: uint,
    metadata-hash: (string-ascii 64)
  }
)

;; Track transfer history
(define-map transfer-records
  { product-id: (string-ascii 64), transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-block: uint,
    transfer-timestamp: uint,
    location: (string-ascii 50),
    notes: (string-ascii 200)
  }
)

;; Track verification events
(define-map verification-log
  { product-id: (string-ascii 64), verification-index: uint }
  {
    verifier: principal,
    verification-block: uint,
    verification-result: bool,
    location: (string-ascii 50)
  }
)

;; Track flagged products
(define-map flagged-products
  { product-id: (string-ascii 64), flag-index: uint }
  {
    reporter: principal,
    flag-block: uint,
    reason: (string-ascii 200),
    resolved: bool
  }
)

;; Manufacturer statistics
(define-map manufacturer-stats
  principal
  {
    total-flagged-products: uint,
    total-recalled-products: uint,
    total-verified-products: uint
  }
)

;; Admin functions

(define-public (set-contract-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (ok (var-set contract-admin new-admin))
  )
)

(define-public (toggle-system-pause)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (ok (var-set system-paused (not (var-get system-paused))))
  )
)

;; Manufacturer management functions

(define-public (register-manufacturer (manufacturer principal) (company-name (string-ascii 100)) (country-code (string-ascii 3)))
  (let
    (
      (existing-manufacturer (map-get? manufacturers manufacturer))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (is-none existing-manufacturer) ERR-ALREADY-REGISTERED)
    (map-set manufacturers manufacturer
      {
        authorized: true,
        company-name: company-name,
        registration-date: burn-block-height,
        total-products-registered: u0,
        reputation-score: u100,
        country-code: country-code
      }
    )
    (map-set manufacturer-stats manufacturer
      {
        total-flagged-products: u0,
        total-recalled-products: u0,
        total-verified-products: u0
      }
    )
    (var-set total-manufacturers (+ (var-get total-manufacturers) u1))
    (ok true)
  )
)

(define-public (revoke-manufacturer (manufacturer principal))
  (let
    (
      (manufacturer-data (unwrap! (map-get? manufacturers manufacturer) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (map-set manufacturers manufacturer
      (merge manufacturer-data { authorized: false })
    )
    (ok true)
  )
)

(define-public (update-manufacturer-reputation (manufacturer principal) (new-score uint))
  (let
    (
      (manufacturer-data (unwrap! (map-get? manufacturers manufacturer) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (map-set manufacturers manufacturer
      (merge manufacturer-data { reputation-score: new-score })
    )
    (ok true)
  )
)

;; Product registration and management

(define-public (register-product 
    (product-id (string-ascii 64))
    (product-name (string-ascii 100))
    (product-category (string-ascii 50))
    (batch-number (string-ascii 50))
    (serial-number (string-ascii 50))
    (manufacturing-date uint)
    (metadata-hash (string-ascii 64))
  )
  (let
    (
      (manufacturer-data (unwrap! (map-get? manufacturers tx-sender) ERR-MANUFACTURER-NOT-AUTHORIZED))
      (existing-product (map-get? products product-id))
    )
    (asserts! (not (var-get system-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (get authorized manufacturer-data) ERR-MANUFACTURER-NOT-AUTHORIZED)
    (asserts! (is-none existing-product) ERR-ALREADY-REGISTERED)
    
    (map-set products product-id
      {
        product-id: product-id,
        manufacturer: tx-sender,
        current-owner: tx-sender,
        manufacturing-date: manufacturing-date,
        registration-block: burn-block-height,
        product-name: product-name,
        product-category: product-category,
        batch-number: batch-number,
        serial-number: serial-number,
        status: STATUS-ACTIVE,
        transfer-count: u0,
        last-transfer-block: burn-block-height,
        verification-count: u0,
        flagged-count: u0,
        metadata-hash: metadata-hash
      }
    )
    
    (map-set manufacturers tx-sender
      (merge manufacturer-data 
        { total-products-registered: (+ (get total-products-registered manufacturer-data) u1) }
      )
    )
    
    (var-set total-products (+ (var-get total-products) u1))
    (ok true)
  )
)

(define-public (transfer-product 
    (product-id (string-ascii 64))
    (new-owner principal)
    (location (string-ascii 50))
    (notes (string-ascii 200))
  )
  (let
    (
      (product-data (unwrap! (map-get? products product-id) ERR-NOT-FOUND))
      (current-transfer-count (get transfer-count product-data))
    )
    (asserts! (not (var-get system-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq tx-sender (get current-owner product-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq tx-sender new-owner)) ERR-CANNOT-TRANSFER-TO-SELF)
    (asserts! (is-eq (get status product-data) STATUS-ACTIVE) ERR-PRODUCT-NOT-ACTIVE)
    
    (map-set transfer-records
      { product-id: product-id, transfer-index: current-transfer-count }
      {
        from-owner: tx-sender,
        to-owner: new-owner,
        transfer-block: burn-block-height,
        transfer-timestamp: burn-block-height,
        location: location,
        notes: notes
      }
    )
    
    (map-set products product-id
      (merge product-data
        {
          current-owner: new-owner,
          status: STATUS-TRANSFERRED,
          transfer-count: (+ current-transfer-count u1),
          last-transfer-block: burn-block-height
        }
      )
    )
    
    (var-set total-transfers (+ (var-get total-transfers) u1))
    (ok true)
  )
)

(define-public (verify-product (product-id (string-ascii 64)) (location (string-ascii 50)))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) ERR-NOT-FOUND))
      (current-verification-count (get verification-count product-data))
      (is-genuine (and 
        (is-eq (get status product-data) STATUS-ACTIVE)
        (or (is-eq (get status product-data) STATUS-TRANSFERRED) (is-eq (get status product-data) STATUS-ACTIVE))
      ))
    )
    (map-set verification-log
      { product-id: product-id, verification-index: current-verification-count }
      {
        verifier: tx-sender,
        verification-block: burn-block-height,
        verification-result: is-genuine,
        location: location
      }
    )
    
    (map-set products product-id
      (merge product-data
        { verification-count: (+ current-verification-count u1) }
      )
    )
    
    (ok is-genuine)
  )
)

(define-public (flag-product-suspicious (product-id (string-ascii 64)) (reason (string-ascii 200)))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) ERR-NOT-FOUND))
      (current-flag-count (get flagged-count product-data))
      (manufacturer (get manufacturer product-data))
      (manufacturer-statistics (unwrap! (map-get? manufacturer-stats manufacturer) ERR-NOT-FOUND))
    )
    (map-set flagged-products
      { product-id: product-id, flag-index: current-flag-count }
      {
        reporter: tx-sender,
        flag-block: burn-block-height,
        reason: reason,
        resolved: false
      }
    )
    
    (map-set products product-id
      (merge product-data
        {
          status: STATUS-FLAGGED,
          flagged-count: (+ current-flag-count u1)
        }
      )
    )
    
    (map-set manufacturer-stats manufacturer
      (merge manufacturer-statistics
        { total-flagged-products: (+ (get total-flagged-products manufacturer-statistics) u1) }
      )
    )
    
    (ok true)
  )
)

(define-public (recall-product (product-id (string-ascii 64)))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) ERR-NOT-FOUND))
      (manufacturer (get manufacturer product-data))
      (manufacturer-statistics (unwrap! (map-get? manufacturer-stats manufacturer) ERR-NOT-FOUND))
    )
    (asserts! (or 
      (is-eq tx-sender (var-get contract-admin))
      (is-eq tx-sender manufacturer)
    ) ERR-NOT-AUTHORIZED)
    
    (map-set products product-id
      (merge product-data { status: STATUS-RECALLED })
    )
    
    (map-set manufacturer-stats manufacturer
      (merge manufacturer-statistics
        { total-recalled-products: (+ (get total-recalled-products manufacturer-statistics) u1) }
      )
    )
    
    (ok true)
  )
)

(define-public (resolve-flag (product-id (string-ascii 64)) (flag-index uint) (resolution bool))
  (let
    (
      (product-data (unwrap! (map-get? products product-id) ERR-NOT-FOUND))
      (flag-data (unwrap! (map-get? flagged-products { product-id: product-id, flag-index: flag-index }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    
    (map-set flagged-products
      { product-id: product-id, flag-index: flag-index }
      (merge flag-data { resolved: true })
    )
    
    (if resolution
      (map-set products product-id
        (merge product-data { status: STATUS-ACTIVE })
      )
      (map-set products product-id
        (merge product-data { status: STATUS-RECALLED })
      )
    )
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-contract-admin)
  (ok (var-get contract-admin))
)

(define-read-only (get-system-status)
  (ok {
    total-products: (var-get total-products),
    total-manufacturers: (var-get total-manufacturers),
    total-transfers: (var-get total-transfers),
    system-paused: (var-get system-paused)
  })
)

(define-read-only (get-manufacturer (manufacturer principal))
  (ok (map-get? manufacturers manufacturer))
)

(define-read-only (get-manufacturer-stats (manufacturer principal))
  (ok (map-get? manufacturer-stats manufacturer))
)

(define-read-only (get-product-details (product-id (string-ascii 64)))
  (ok (map-get? products product-id))
)

(define-read-only (get-transfer-record (product-id (string-ascii 64)) (transfer-index uint))
  (ok (map-get? transfer-records { product-id: product-id, transfer-index: transfer-index }))
)

(define-read-only (get-verification-record (product-id (string-ascii 64)) (verification-index uint))
  (ok (map-get? verification-log { product-id: product-id, verification-index: verification-index }))
)

(define-read-only (get-flag-record (product-id (string-ascii 64)) (flag-index uint))
  (ok (map-get? flagged-products { product-id: product-id, flag-index: flag-index }))
)

(define-read-only (is-product-genuine (product-id (string-ascii 64)))
  (match (map-get? products product-id)
    product-data (ok (and
      (or (is-eq (get status product-data) STATUS-ACTIVE) (is-eq (get status product-data) STATUS-TRANSFERRED))
      (> (get registration-block product-data) u0)
    ))
    (ok false)
  )
)

(define-read-only (get-product-current-owner (product-id (string-ascii 64)))
  (match (map-get? products product-id)
    product-data (ok (some (get current-owner product-data)))
    (ok none)
  )
)

(define-read-only (get-product-manufacturer (product-id (string-ascii 64)))
  (match (map-get? products product-id)
    product-data (ok (some (get manufacturer product-data)))
    (ok none)
  )
)

(define-read-only (get-product-status (product-id (string-ascii 64)))
  (match (map-get? products product-id)
    product-data (ok (some (get status product-data)))
    (ok none)
  )
)

(define-read-only (get-transfer-count (product-id (string-ascii 64)))
  (match (map-get? products product-id)
    product-data (ok (some (get transfer-count product-data)))
    (ok none)
  )
)

(define-read-only (get-verification-count (product-id (string-ascii 64)))
  (match (map-get? products product-id)
    product-data (ok (some (get verification-count product-data)))
    (ok none)
  )
)

(define-read-only (is-manufacturer-authorized (manufacturer principal))
  (match (map-get? manufacturers manufacturer)
    manufacturer-data (ok (get authorized manufacturer-data))
    (ok false)
  )
)

(define-read-only (get-total-products)
  (ok (var-get total-products))
)

(define-read-only (get-total-manufacturers)
  (ok (var-get total-manufacturers))
)

(define-read-only (get-total-transfers)
  (ok (var-get total-transfers))
)

;; title: authenticity-tracker
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

