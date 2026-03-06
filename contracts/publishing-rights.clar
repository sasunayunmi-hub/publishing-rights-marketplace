;; Publishing Rights Marketplace Contract
;; A decentralized platform for tokenizing and licensing book publishing rights

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-not-for-sale (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-license-expired (err u107))
(define-constant err-invalid-parameters (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-already-listed (err u110))
(define-constant err-right-not-available (err u111))
(define-constant err-invalid-duration (err u112))

;; Platform fee (2% = 200 basis points)
(define-constant platform-fee-bps u200)
(define-constant basis-points u10000)

;; Data Variables
(define-data-var work-id-nonce uint u0)
(define-data-var right-id-nonce uint u0)
(define-data-var license-id-nonce uint u0)
(define-data-var platform-wallet principal contract-owner)

;; Data Maps

;; Literary works registry
(define-map works
  uint
  {
    author: principal,
    title: (string-ascii 100),
    isbn: (string-ascii 20),
    genre: (string-ascii 50),
    publication-year: uint,
    registered-at: uint
  }
)

;; Publishing rights tokens
(define-map publishing-rights
  uint
  {
    work-id: uint,
    owner: principal,
    right-type: (string-ascii 50),
    territory: (string-ascii 50),
    format: (string-ascii 30),
    minted-at: uint,
    is-active: bool
  }
)

;; Marketplace listings
(define-map listings
  uint
  {
    seller: principal,
    price: uint,
    listed-at: uint,
    is-active: bool
  }
)

;; Active licenses
(define-map licenses
  uint
  {
    right-id: uint,
    licensee: principal,
    start-block: uint,
    end-block: uint,
    territory: (string-ascii 50),
    format: (string-ascii 30),
    royalty-rate: uint,
    is-active: bool
  }
)

;; Work ownership tracking
(define-map work-authors
  { work-id: uint }
  { author: principal }
)

;; Rights ownership tracking
(define-map rights-owners
  { right-id: uint }
  { owner: principal }
)

;; User work counts
(define-map user-work-count
  principal
  uint
)

;; User rights counts
(define-map user-rights-count
  principal
  uint
)

;; Revenue tracking
(define-map author-earnings
  principal
  uint
)

;; Platform revenue
(define-data-var platform-revenue uint u0)

;; Read-only functions

(define-read-only (get-work (work-id uint))
  (map-get? works work-id)
)

(define-read-only (get-publishing-right (right-id uint))
  (map-get? publishing-rights right-id)
)

(define-read-only (get-listing (right-id uint))
  (map-get? listings right-id)
)

(define-read-only (get-license (license-id uint))
  (map-get? licenses license-id)
)

(define-read-only (get-work-author (work-id uint))
  (map-get? work-authors { work-id: work-id })
)

(define-read-only (get-right-owner (right-id uint))
  (map-get? rights-owners { right-id: right-id })
)

(define-read-only (get-user-work-count (user principal))
  (default-to u0 (map-get? user-work-count user))
)

(define-read-only (get-user-rights-count (user principal))
  (default-to u0 (map-get? user-rights-count user))
)

(define-read-only (get-author-earnings (author principal))
  (default-to u0 (map-get? author-earnings author))
)

(define-read-only (get-platform-revenue)
  (var-get platform-revenue)
)

(define-read-only (get-platform-wallet)
  (var-get platform-wallet)
)

(define-read-only (is-work-author (work-id uint) (user principal))
  (match (map-get? work-authors { work-id: work-id })
    entry (is-eq (get author entry) user)
    false
  )
)

(define-read-only (is-right-owner (right-id uint) (user principal))
  (match (map-get? rights-owners { right-id: right-id })
    entry (is-eq (get owner entry) user)
    false
  )
)

(define-read-only (is-license-valid (license-id uint) (current-block uint))
  (match (map-get? licenses license-id)
    license-data
      (and
        (get is-active license-data)
        (>= current-block (get start-block license-data))
        (<= current-block (get end-block license-data))
      )
    false
  )
)

(define-read-only (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-bps) basis-points)
)

(define-read-only (get-work-id-nonce)
  (var-get work-id-nonce)
)

(define-read-only (get-right-id-nonce)
  (var-get right-id-nonce)
)

(define-read-only (get-license-id-nonce)
  (var-get license-id-nonce)
)

;; Public functions

;; Register a new literary work
(define-public (register-work 
  (title (string-ascii 100))
  (isbn (string-ascii 20))
  (genre (string-ascii 50))
  (publication-year uint)
)
  (let
    (
      (new-work-id (var-get work-id-nonce))
      (author tx-sender)
    )
    (asserts! (> (len title) u0) err-invalid-parameters)
    (asserts! (> (len isbn) u0) err-invalid-parameters)
    
    (map-set works new-work-id
      {
        author: author,
        title: title,
        isbn: isbn,
        genre: genre,
        publication-year: publication-year,
        registered-at: stacks-block-height
      }
    )
    
    (map-set work-authors { work-id: new-work-id } { author: author })
    
    (map-set user-work-count author
      (+ (get-user-work-count author) u1)
    )
    
    (var-set work-id-nonce (+ new-work-id u1))
    (ok new-work-id)
  )
)

;; Mint a new publishing right for a work
(define-public (mint-publishing-right
  (work-id uint)
  (right-type (string-ascii 50))
  (territory (string-ascii 50))
  (format (string-ascii 30))
)
  (let
    (
      (new-right-id (var-get right-id-nonce))
      (minter tx-sender)
    )
    (asserts! (is-work-author work-id minter) err-unauthorized)
    (asserts! (> (len right-type) u0) err-invalid-parameters)
    (asserts! (> (len territory) u0) err-invalid-parameters)
    (asserts! (> (len format) u0) err-invalid-parameters)
    
    (map-set publishing-rights new-right-id
      {
        work-id: work-id,
        owner: minter,
        right-type: right-type,
        territory: territory,
        format: format,
        minted-at: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set rights-owners { right-id: new-right-id } { owner: minter })
    
    (map-set user-rights-count minter
      (+ (get-user-rights-count minter) u1)
    )
    
    (var-set right-id-nonce (+ new-right-id u1))
    (ok new-right-id)
  )
)

;; List a publishing right for sale
(define-public (list-right-for-sale
  (right-id uint)
  (price uint)
)
  (let
    (
      (seller tx-sender)
      (right-data (unwrap! (map-get? publishing-rights right-id) err-not-found))
    )
    (asserts! (is-right-owner right-id seller) err-unauthorized)
    (asserts! (get is-active right-data) err-right-not-available)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (is-none (map-get? listings right-id)) err-already-listed)
    
    (map-set listings right-id
      {
        seller: seller,
        price: price,
        listed-at: stacks-block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Remove listing
(define-public (delist-right (right-id uint))
  (let
    (
      (seller tx-sender)
      (listing-data (unwrap! (map-get? listings right-id) err-not-found))
    )
    (asserts! (is-eq (get seller listing-data) seller) err-unauthorized)
    (map-delete listings right-id)
    (ok true)
  )
)

;; Purchase a listed publishing right
(define-public (purchase-right (right-id uint))
  (let
    (
      (buyer tx-sender)
      (listing-data (unwrap! (map-get? listings right-id) err-not-for-sale))
      (right-data (unwrap! (map-get? publishing-rights right-id) err-not-found))
      (seller (get seller listing-data))
      (price (get price listing-data))
      (platform-fee (calculate-platform-fee price))
      (seller-proceeds (- price platform-fee))
    )
    (asserts! (get is-active listing-data) err-not-for-sale)
    (asserts! (get is-active right-data) err-right-not-available)
    (asserts! (not (is-eq buyer seller)) err-unauthorized)
    
    ;; Transfer payment to seller
    (unwrap! (stx-transfer? seller-proceeds buyer seller) err-transfer-failed)
    
    ;; Transfer platform fee
    (unwrap! (stx-transfer? platform-fee buyer (var-get platform-wallet)) err-transfer-failed)
    
    ;; Update ownership
    (map-set publishing-rights right-id
      (merge right-data { owner: buyer })
    )
    
    (map-set rights-owners { right-id: right-id } { owner: buyer })
    
    ;; Update counts
    (map-set user-rights-count seller
      (- (get-user-rights-count seller) u1)
    )
    (map-set user-rights-count buyer
      (+ (get-user-rights-count buyer) u1)
    )
    
    ;; Track earnings
    (map-set author-earnings seller
      (+ (get-author-earnings seller) seller-proceeds)
    )
    
    ;; Update platform revenue
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    
    ;; Remove listing
    (map-delete listings right-id)
    
    (ok true)
  )
)

;; Transfer a publishing right directly
(define-public (transfer-right
  (right-id uint)
  (recipient principal)
)
  (let
    (
      (sender tx-sender)
      (right-data (unwrap! (map-get? publishing-rights right-id) err-not-found))
    )
    (asserts! (is-right-owner right-id sender) err-unauthorized)
    (asserts! (get is-active right-data) err-right-not-available)
    (asserts! (not (is-eq sender recipient)) err-invalid-parameters)
    
    ;; Remove any existing listing
    (map-delete listings right-id)
    
    ;; Update ownership
    (map-set publishing-rights right-id
      (merge right-data { owner: recipient })
    )
    
    (map-set rights-owners { right-id: right-id } { owner: recipient })
    
    ;; Update counts
    (map-set user-rights-count sender
      (- (get-user-rights-count sender) u1)
    )
    (map-set user-rights-count recipient
      (+ (get-user-rights-count recipient) u1)
    )
    
    (ok true)
  )
)

;; Create a license for a publishing right
(define-public (create-license
  (right-id uint)
  (licensee principal)
  (duration-blocks uint)
  (royalty-rate uint)
)
  (let
    (
      (licensor tx-sender)
      (new-license-id (var-get license-id-nonce))
      (right-data (unwrap! (map-get? publishing-rights right-id) err-not-found))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration-blocks))
    )
    (asserts! (is-right-owner right-id licensor) err-unauthorized)
    (asserts! (get is-active right-data) err-right-not-available)
    (asserts! (> duration-blocks u0) err-invalid-duration)
    (asserts! (<= royalty-rate u10000) err-invalid-parameters)
    (asserts! (not (is-eq licensor licensee)) err-invalid-parameters)
    
    (map-set licenses new-license-id
      {
        right-id: right-id,
        licensee: licensee,
        start-block: start-block,
        end-block: end-block,
        territory: (get territory right-data),
        format: (get format right-data),
        royalty-rate: royalty-rate,
        is-active: true
      }
    )
    
    (var-set license-id-nonce (+ new-license-id u1))
    (ok new-license-id)
  )
)

;; Revoke a license
(define-public (revoke-license (license-id uint))
  (let
    (
      (revoker tx-sender)
      (license-data (unwrap! (map-get? licenses license-id) err-not-found))
      (right-id (get right-id license-data))
    )
    (asserts! (is-right-owner right-id revoker) err-unauthorized)
    (asserts! (get is-active license-data) err-not-found)
    
    (map-set licenses license-id
      (merge license-data { is-active: false })
    )
    (ok true)
  )
)

;; Update work metadata (author only)
(define-public (update-work-metadata
  (work-id uint)
  (title (string-ascii 100))
  (genre (string-ascii 50))
)
  (let
    (
      (updater tx-sender)
      (work-data (unwrap! (map-get? works work-id) err-not-found))
    )
    (asserts! (is-work-author work-id updater) err-unauthorized)
    (asserts! (> (len title) u0) err-invalid-parameters)
    
    (map-set works work-id
      (merge work-data {
        title: title,
        genre: genre
      })
    )
    (ok true)
  )
)

;; Deactivate a publishing right
(define-public (deactivate-right (right-id uint))
  (let
    (
      (owner tx-sender)
      (right-data (unwrap! (map-get? publishing-rights right-id) err-not-found))
    )
    (asserts! (is-right-owner right-id owner) err-unauthorized)
    (asserts! (get is-active right-data) err-right-not-available)
    
    ;; Remove any listing
    (map-delete listings right-id)
    
    (map-set publishing-rights right-id
      (merge right-data { is-active: false })
    )
    (ok true)
  )
)

;; Admin function to update platform wallet
(define-public (set-platform-wallet (new-wallet principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-wallet new-wallet)
    (ok true)
  )
)

;; Withdraw platform revenue (admin only)
(define-public (withdraw-platform-revenue (amount uint))
  (let
    (
      (current-revenue (var-get platform-revenue))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount current-revenue) err-insufficient-funds)
    
    (var-set platform-revenue (- current-revenue amount))
    (ok true)
  )
)

;; title: publishing-rights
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

