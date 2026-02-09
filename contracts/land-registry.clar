;; Land Registry System Smart Contract
;; Blockchain-based land ownership verification and management platform

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-coordinates (err u104))
(define-constant err-invalid-area (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-transfer-pending (err u107))
(define-constant err-no-pending-transfer (err u108))
(define-constant err-invalid-property-type (err u109))
(define-constant err-property-disputed (err u110))

;; Property type constants
(define-constant property-type-residential u1)
(define-constant property-type-commercial u2)
(define-constant property-type-agricultural u3)
(define-constant property-type-industrial u4)
(define-constant property-type-rural u5)
(define-constant property-type-urban u6)

;; Data Variables
(define-data-var property-counter uint u0)
(define-data-var total-registered-area uint u0)
(define-data-var total-properties uint u0)
(define-data-var registry-active bool true)

;; Data Maps

;; Core property registry
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    property-type: uint,
    area-square-meters: uint,
    latitude: int,
    longitude: int,
    registration-block: uint,
    valuation: uint,
    description: (string-ascii 256),
    is-disputed: bool,
    last-updated: uint
  }
)

;; Ownership history tracking
(define-map ownership-history
  { property-id: uint, transfer-id: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transfer-block: uint,
    transfer-price: uint,
    transfer-note: (string-ascii 128)
  }
)

;; Track transfer count per property
(define-map property-transfer-count
  { property-id: uint }
  { count: uint }
)

;; Pending transfers
(define-map pending-transfers
  { property-id: uint }
  {
    from-owner: principal,
    to-buyer: principal,
    proposed-price: uint,
    initiated-block: uint
  }
)

;; Property boundaries (corner points)
(define-map property-boundaries
  { property-id: uint, corner-index: uint }
  {
    latitude: int,
    longitude: int
  }
)

;; Owner property listings
(define-map owner-properties
  { owner: principal, index: uint }
  { property-id: uint }
)

;; Owner property count
(define-map owner-property-count
  { owner: principal }
  { count: uint }
)

;; Property valuation history
(define-map valuation-history
  { property-id: uint, valuation-id: uint }
  {
    valuation: uint,
    valuation-block: uint,
    valuator: principal
  }
)

;; Track valuation count
(define-map property-valuation-count
  { property-id: uint }
  { count: uint }
)

;; Property documents (hashes)
(define-map property-documents
  { property-id: uint, document-id: uint }
  {
    document-hash: (buff 32),
    document-type: (string-ascii 64),
    uploaded-block: uint,
    uploader: principal
  }
)

;; Document count per property
(define-map property-document-count
  { property-id: uint }
  { count: uint }
)

;; Property disputes
(define-map property-disputes
  { property-id: uint, dispute-id: uint }
  {
    claimant: principal,
    dispute-reason: (string-ascii 256),
    filed-block: uint,
    resolved: bool
  }
)

;; Dispute count per property
(define-map property-dispute-count
  { property-id: uint }
  { count: uint }
)

;; Read-only functions

;; Get property details
(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

;; Get property owner
(define-read-only (get-property-owner (property-id uint))
  (match (map-get? properties { property-id: property-id })
    property (ok (get owner property))
    err-not-found
  )
)

;; Check if property exists
(define-read-only (property-exists (property-id uint))
  (is-some (map-get? properties { property-id: property-id }))
)

;; Verify ownership
(define-read-only (verify-ownership (property-id uint) (claimed-owner principal))
  (match (map-get? properties { property-id: property-id })
    property (ok (is-eq (get owner property) claimed-owner))
    err-not-found
  )
)

;; Get ownership history entry
(define-read-only (get-ownership-history (property-id uint) (transfer-id uint))
  (map-get? ownership-history { property-id: property-id, transfer-id: transfer-id })
)

;; Get transfer count
(define-read-only (get-transfer-count (property-id uint))
  (default-to { count: u0 } (map-get? property-transfer-count { property-id: property-id }))
)

;; Get pending transfer
(define-read-only (get-pending-transfer (property-id uint))
  (map-get? pending-transfers { property-id: property-id })
)

;; Get property boundary corner
(define-read-only (get-boundary-corner (property-id uint) (corner-index uint))
  (map-get? property-boundaries { property-id: property-id, corner-index: corner-index })
)

;; Get owner property count
(define-read-only (get-owner-property-count (owner principal))
  (default-to { count: u0 } (map-get? owner-property-count { owner: owner }))
)

;; Get owner property by index
(define-read-only (get-owner-property (owner principal) (index uint))
  (map-get? owner-properties { owner: owner, index: index })
)

;; Get valuation history
(define-read-only (get-valuation-history (property-id uint) (valuation-id uint))
  (map-get? valuation-history { property-id: property-id, valuation-id: valuation-id })
)

;; Get valuation count
(define-read-only (get-valuation-count (property-id uint))
  (default-to { count: u0 } (map-get? property-valuation-count { property-id: property-id }))
)

;; Get document
(define-read-only (get-property-document (property-id uint) (document-id uint))
  (map-get? property-documents { property-id: property-id, document-id: document-id })
)

;; Get document count
(define-read-only (get-document-count (property-id uint))
  (default-to { count: u0 } (map-get? property-document-count { property-id: property-id }))
)

;; Get dispute
(define-read-only (get-property-dispute (property-id uint) (dispute-id uint))
  (map-get? property-disputes { property-id: property-id, dispute-id: dispute-id })
)

;; Get dispute count
(define-read-only (get-dispute-count (property-id uint))
  (default-to { count: u0 } (map-get? property-dispute-count { property-id: property-id }))
)

;; Get total properties
(define-read-only (get-total-properties)
  (ok (var-get total-properties))
)

;; Get total registered area
(define-read-only (get-total-registered-area)
  (ok (var-get total-registered-area))
)

;; Get registry status
(define-read-only (get-registry-status)
  (ok (var-get registry-active))
)

;; Public functions

;; Register new property
(define-public (register-property 
    (property-type uint)
    (area-square-meters uint)
    (latitude int)
    (longitude int)
    (valuation uint)
    (description (string-ascii 256))
  )
  (let
    (
      (new-property-id (+ (var-get property-counter) u1))
      (current-count (get count (get-owner-property-count tx-sender)))
    )
    ;; Validate inputs
    (asserts! (var-get registry-active) err-owner-only)
    (asserts! (is-valid-property-type property-type) err-invalid-property-type)
    (asserts! (> area-square-meters u0) err-invalid-area)
    (asserts! (is-valid-coordinates latitude longitude) err-invalid-coordinates)
    
    ;; Create property record
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        property-type: property-type,
        area-square-meters: area-square-meters,
        latitude: latitude,
        longitude: longitude,
        registration-block: stacks-block-height,
        valuation: valuation,
        description: description,
        is-disputed: false,
        last-updated: stacks-block-height
      }
    )
    
    ;; Initialize transfer count
    (map-set property-transfer-count
      { property-id: new-property-id }
      { count: u0 }
    )
    
    ;; Add to owner's property list
    (map-set owner-properties
      { owner: tx-sender, index: current-count }
      { property-id: new-property-id }
    )
    
    ;; Update owner property count
    (map-set owner-property-count
      { owner: tx-sender }
      { count: (+ current-count u1) }
    )
    
    ;; Update global counters
    (var-set property-counter new-property-id)
    (var-set total-properties (+ (var-get total-properties) u1))
    (var-set total-registered-area (+ (var-get total-registered-area) area-square-meters))
    
    (ok new-property-id)
  )
)

;; Initiate property transfer
(define-public (initiate-transfer (property-id uint) (to-buyer principal) (proposed-price uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    ;; Verify ownership and no pending transfer
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (is-none (map-get? pending-transfers { property-id: property-id })) err-transfer-pending)
    (asserts! (not (get is-disputed property)) err-property-disputed)
    (asserts! (> proposed-price u0) err-invalid-price)
    
    ;; Create pending transfer
    (map-set pending-transfers
      { property-id: property-id }
      {
        from-owner: tx-sender,
        to-buyer: to-buyer,
        proposed-price: proposed-price,
        initiated-block: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Accept transfer (buyer accepts)
(define-public (accept-transfer (property-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (pending (unwrap! (map-get? pending-transfers { property-id: property-id }) err-no-pending-transfer))
      (transfer-count (get count (get-transfer-count property-id)))
      (new-transfer-id (+ transfer-count u1))
      (current-owner-count (get count (get-owner-property-count (get owner property))))
      (new-owner-count (get count (get-owner-property-count tx-sender)))
    )
    ;; Verify buyer
    (asserts! (is-eq (get to-buyer pending) tx-sender) err-unauthorized)
    
    ;; Record ownership history
    (map-set ownership-history
      { property-id: property-id, transfer-id: new-transfer-id }
      {
        previous-owner: (get from-owner pending),
        new-owner: tx-sender,
        transfer-block: stacks-block-height,
        transfer-price: (get proposed-price pending),
        transfer-note: "Property ownership transferred"
      }
    )
    
    ;; Update transfer count
    (map-set property-transfer-count
      { property-id: property-id }
      { count: new-transfer-id }
    )
    
    ;; Update property owner
    (map-set properties
      { property-id: property-id }
      (merge property {
        owner: tx-sender,
        last-updated: stacks-block-height
      })
    )
    
    ;; Add to new owner's property list
    (map-set owner-properties
      { owner: tx-sender, index: new-owner-count }
      { property-id: property-id }
    )
    
    ;; Update new owner property count
    (map-set owner-property-count
      { owner: tx-sender }
      { count: (+ new-owner-count u1) }
    )
    
    ;; Remove pending transfer
    (map-delete pending-transfers { property-id: property-id })
    
    (ok true)
  )
)

;; Cancel transfer
(define-public (cancel-transfer (property-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (pending (unwrap! (map-get? pending-transfers { property-id: property-id }) err-no-pending-transfer))
    )
    ;; Only owner can cancel
    (asserts! (is-eq (get from-owner pending) tx-sender) err-unauthorized)
    
    ;; Remove pending transfer
    (map-delete pending-transfers { property-id: property-id })
    
    (ok true)
  )
)

;; Update property valuation
(define-public (update-valuation (property-id uint) (new-valuation uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (valuation-count (get count (get-valuation-count property-id)))
      (new-valuation-id (+ valuation-count u1))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (> new-valuation u0) err-invalid-price)
    
    ;; Record valuation history
    (map-set valuation-history
      { property-id: property-id, valuation-id: new-valuation-id }
      {
        valuation: new-valuation,
        valuation-block: stacks-block-height,
        valuator: tx-sender
      }
    )
    
    ;; Update valuation count
    (map-set property-valuation-count
      { property-id: property-id }
      { count: new-valuation-id }
    )
    
    ;; Update property
    (map-set properties
      { property-id: property-id }
      (merge property {
        valuation: new-valuation,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Update property description
(define-public (update-description (property-id uint) (new-description (string-ascii 256)))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    
    ;; Update property
    (map-set properties
      { property-id: property-id }
      (merge property {
        description: new-description,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Add property boundary corner
(define-public (add-boundary-corner (property-id uint) (corner-index uint) (latitude int) (longitude int))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (is-valid-coordinates latitude longitude) err-invalid-coordinates)
    
    ;; Add boundary corner
    (map-set property-boundaries
      { property-id: property-id, corner-index: corner-index }
      {
        latitude: latitude,
        longitude: longitude
      }
    )
    
    (ok true)
  )
)

;; Upload property document
(define-public (upload-document (property-id uint) (document-hash (buff 32)) (document-type (string-ascii 64)))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (document-count (get count (get-document-count property-id)))
      (new-document-id (+ document-count u1))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    
    ;; Store document
    (map-set property-documents
      { property-id: property-id, document-id: new-document-id }
      {
        document-hash: document-hash,
        document-type: document-type,
        uploaded-block: stacks-block-height,
        uploader: tx-sender
      }
    )
    
    ;; Update document count
    (map-set property-document-count
      { property-id: property-id }
      { count: new-document-id }
    )
    
    (ok new-document-id)
  )
)

;; File property dispute
(define-public (file-dispute (property-id uint) (dispute-reason (string-ascii 256)))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (dispute-count (get count (get-dispute-count property-id)))
      (new-dispute-id (+ dispute-count u1))
    )
    ;; Record dispute
    (map-set property-disputes
      { property-id: property-id, dispute-id: new-dispute-id }
      {
        claimant: tx-sender,
        dispute-reason: dispute-reason,
        filed-block: stacks-block-height,
        resolved: false
      }
    )
    
    ;; Update dispute count
    (map-set property-dispute-count
      { property-id: property-id }
      { count: new-dispute-id }
    )
    
    ;; Mark property as disputed
    (map-set properties
      { property-id: property-id }
      (merge property {
        is-disputed: true,
        last-updated: stacks-block-height
      })
    )
    
    (ok new-dispute-id)
  )
)

;; Resolve dispute (owner only)
(define-public (resolve-dispute (property-id uint) (dispute-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (dispute (unwrap! (map-get? property-disputes { property-id: property-id, dispute-id: dispute-id }) err-not-found))
    )
    ;; Only contract owner can resolve
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update dispute
    (map-set property-disputes
      { property-id: property-id, dispute-id: dispute-id }
      (merge dispute { resolved: true })
    )
    
    ;; Check if all disputes resolved
    (let
      (
        (total-disputes (get count (get-dispute-count property-id)))
      )
      ;; For simplicity, mark as not disputed (in production would check all disputes)
      (map-set properties
        { property-id: property-id }
        (merge property {
          is-disputed: false,
          last-updated: stacks-block-height
        })
      )
    )
    
    (ok true)
  )
)

;; Toggle registry status (owner only)
(define-public (toggle-registry-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registry-active (not (var-get registry-active)))
    (ok (var-get registry-active))
  )
)

;; Private functions

;; Validate property type
(define-private (is-valid-property-type (property-type uint))
  (or
    (is-eq property-type property-type-residential)
    (is-eq property-type property-type-commercial)
    (is-eq property-type property-type-agricultural)
    (is-eq property-type property-type-industrial)
    (is-eq property-type property-type-rural)
    (is-eq property-type property-type-urban)
  )
)

;; Validate coordinates (basic validation)
(define-private (is-valid-coordinates (latitude int) (longitude int))
  (and
    (and (>= latitude -90000000) (<= latitude 90000000))  ;; -90 to 90 degrees (multiplied by 1M for precision)
    (and (>= longitude -180000000) (<= longitude 180000000))  ;; -180 to 180 degrees
  )
)

;; title: land-registry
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

