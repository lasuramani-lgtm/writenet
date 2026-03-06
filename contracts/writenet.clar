;; WriteNet - Blockchain Writer Collaboration Hub
;; A decentralized platform for collaborative writing with shared royalty management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-percentage (err u104))
(define-constant err-not-published (err u105))
(define-constant err-already-published (err u106))
(define-constant err-insufficient-payment (err u107))
(define-constant err-no-royalties (err u108))
(define-constant err-invalid-contributor (err u109))
(define-constant err-already-contributor (err u110))
(define-constant err-percentage-overflow (err u111))
(define-constant err-not-invited (err u112))
(define-constant err-transfer-failed (err u113))

;; Data Variables
(define-data-var work-nonce uint u0)

;; Work status constants
(define-constant status-draft u1)
(define-constant status-published u2)
(define-constant status-archived u3)

;; Data Maps

;; Work structure: stores metadata for each collaborative work
(define-map works
  uint
  {
    title: (string-ascii 100),
    genre: (string-ascii 50),
    creator: principal,
    total-contributors: uint,
    status: uint,
    access-price: uint,
    total-revenue: uint,
    content-hash: (optional (buff 32)),
    created-at: uint,
    published-at: (optional uint)
  }
)

;; Contributor structure: tracks contribution percentage for each author
(define-map contributors
  { work-id: uint, contributor: principal }
  {
    percentage: uint,
    pending-royalties: uint,
    total-claimed: uint,
    joined-at: uint,
    is-active: bool
  }
)

;; Invitation structure: manages collaboration invitations
(define-map invitations
  { work-id: uint, invitee: principal }
  {
    invited-by: principal,
    percentage: uint,
    accepted: bool,
    timestamp: uint
  }
)

;; Access control: tracks who purchased access to works
(define-map access-registry
  { work-id: uint, reader: principal }
  bool
)

;; Work ownership ledger
(define-map work-ownership
  uint
  (list 20 principal)
)

;; Revenue tracking per work
(define-map revenue-ledger
  uint
  { total-sales: uint, total-distributed: uint, pending-distribution: uint }
)

;; Private Functions

;; Calculate royalty amount for a contributor
(define-private (calculate-royalty (amount uint) (percentage uint))
  (/ (* amount percentage) u100)
)

;; Verify total percentage doesn't exceed 100%
(define-private (verify-percentage-total (work-id uint) (new-percentage uint))
  (let
    (
      (current-total (get-total-percentage work-id))
    )
    (<= (+ current-total new-percentage) u100)
  )
)

;; Get total allocated percentage for a work
(define-private (get-total-percentage (work-id uint))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) u0))
      (owner-data (map-get? contributors { work-id: work-id, contributor: (get creator work-data) }))
    )
    (match owner-data
      owner-info (get percentage owner-info)
      u0
    )
  )
)

;; Public Functions

;; Create a new collaborative work
(define-public (create-work (title (string-ascii 100)) (genre (string-ascii 50)) (access-price uint) (creator-percentage uint))
  (let
    (
      (new-work-id (+ (var-get work-nonce) u1))
      (creator tx-sender)
    )
    (asserts! (<= creator-percentage u100) err-invalid-percentage)
    (asserts! (> creator-percentage u0) err-invalid-percentage)
    
    ;; Create work entry
    (map-set works new-work-id
      {
        title: title,
        genre: genre,
        creator: creator,
        total-contributors: u1,
        status: status-draft,
        access-price: access-price,
        total-revenue: u0,
        content-hash: none,
        created-at: burn-block-height,
        published-at: none
      }
    )
    
    ;; Set creator as first contributor
    (map-set contributors
      { work-id: new-work-id, contributor: creator }
      {
        percentage: creator-percentage,
        pending-royalties: u0,
        total-claimed: u0,
        joined-at: burn-block-height,
        is-active: true
      }
    )
    
    ;; Initialize revenue ledger
    (map-set revenue-ledger new-work-id
      { total-sales: u0, total-distributed: u0, pending-distribution: u0 }
    )
    
    ;; Initialize ownership list
    (map-set work-ownership new-work-id (list creator))
    
    (var-set work-nonce new-work-id)
    (ok new-work-id)
  )
)

;; Invite a contributor to a work
(define-public (invite-contributor (work-id uint) (invitee principal) (percentage uint))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (sender tx-sender)
    )
    (asserts! (is-contributor work-id sender) err-unauthorized)
    (asserts! (not (is-contributor work-id invitee)) err-already-contributor)
    (asserts! (<= percentage u100) err-invalid-percentage)
    (asserts! (> percentage u0) err-invalid-percentage)
    (asserts! (is-eq (get status work-data) status-draft) err-already-published)
    
    (map-set invitations
      { work-id: work-id, invitee: invitee }
      {
        invited-by: sender,
        percentage: percentage,
        accepted: false,
        timestamp: burn-block-height
      }
    )
    (ok true)
  )
)

;; Accept collaboration invitation
(define-public (accept-collaboration (work-id uint))
  (let
    (
      (invitee tx-sender)
      (invitation (unwrap! (map-get? invitations { work-id: work-id, invitee: invitee }) err-not-invited))
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (owners (unwrap! (map-get? work-ownership work-id) err-not-found))
    )
    (asserts! (not (get accepted invitation)) err-already-contributor)
    (asserts! (verify-percentage-total work-id (get percentage invitation)) err-percentage-overflow)
    
    ;; Add contributor
    (map-set contributors
      { work-id: work-id, contributor: invitee }
      {
        percentage: (get percentage invitation),
        pending-royalties: u0,
        total-claimed: u0,
        joined-at: burn-block-height,
        is-active: true
      }
    )
    
    ;; Update invitation status
    (map-set invitations
      { work-id: work-id, invitee: invitee }
      (merge invitation { accepted: true })
    )
    
    ;; Update work total contributors
    (map-set works work-id
      (merge work-data { total-contributors: (+ (get total-contributors work-data) u1) })
    )
    
    ;; Update ownership list
    (map-set work-ownership work-id (unwrap-panic (as-max-len? (append owners invitee) u20)))
    
    (ok true)
  )
)

;; Update contributor percentage (only by creator before publication)
(define-public (update-contribution (work-id uint) (contributor principal) (new-percentage uint))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (contributor-data (unwrap! (map-get? contributors { work-id: work-id, contributor: contributor }) err-invalid-contributor))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get creator work-data)) err-unauthorized)
    (asserts! (is-eq (get status work-data) status-draft) err-already-published)
    (asserts! (<= new-percentage u100) err-invalid-percentage)
    
    (map-set contributors
      { work-id: work-id, contributor: contributor }
      (merge contributor-data { percentage: new-percentage })
    )
    (ok true)
  )
)

;; Register content hash for work verification
(define-public (register-work-hash (work-id uint) (content-hash (buff 32)))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (sender tx-sender)
    )
    (asserts! (is-contributor work-id sender) err-unauthorized)
    (asserts! (is-eq (get status work-data) status-draft) err-already-published)
    
    (map-set works work-id
      (merge work-data { content-hash: (some content-hash) })
    )
    (ok true)
  )
)

;; Publish work (make available for purchase)
(define-public (publish-work (work-id uint))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get creator work-data)) err-unauthorized)
    (asserts! (is-eq (get status work-data) status-draft) err-already-published)
    
    (map-set works work-id
      (merge work-data 
        { 
          status: status-published,
          published-at: (some burn-block-height)
        }
      )
    )
    (ok true)
  )
)

;; Purchase access to a published work
(define-public (purchase-access (work-id uint))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (buyer tx-sender)
      (price (get access-price work-data))
      (revenue (unwrap! (map-get? revenue-ledger work-id) err-not-found))
    )
    (asserts! (is-eq (get status work-data) status-published) err-not-published)
    (asserts! (not (has-access work-id buyer)) err-already-exists)
    
    ;; Transfer payment to contract
    (unwrap! (stx-transfer? price buyer (as-contract tx-sender)) err-transfer-failed)
    
    ;; Grant access
    (map-set access-registry
      { work-id: work-id, reader: buyer }
      true
    )
    
    ;; Update work revenue
    (map-set works work-id
      (merge work-data { total-revenue: (+ (get total-revenue work-data) price) })
    )
    
    ;; Update revenue ledger
    (map-set revenue-ledger work-id
      (merge revenue 
        { 
          total-sales: (+ (get total-sales revenue) price),
          pending-distribution: (+ (get pending-distribution revenue) price)
        }
      )
    )
    
    (ok true)
  )
)

;; Distribute royalties to all contributors
(define-public (distribute-royalties (work-id uint))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (revenue (unwrap! (map-get? revenue-ledger work-id) err-not-found))
      (amount-to-distribute (get pending-distribution revenue))
      (owners (unwrap! (map-get? work-ownership work-id) err-not-found))
    )
    (asserts! (> amount-to-distribute u0) err-no-royalties)
    
    ;; Distribute to each contributor
    (distribute-to-contributors work-id owners amount-to-distribute)
    
    ;; Update revenue ledger
    (map-set revenue-ledger work-id
      (merge revenue
        {
          total-distributed: (+ (get total-distributed revenue) amount-to-distribute),
          pending-distribution: u0
        }
      )
    )
    
    (ok amount-to-distribute)
  )
)

;; Helper function to distribute to contributors
(define-private (distribute-to-contributors (work-id uint) (contributors-list (list 20 principal)) (total-amount uint))
  (fold distribute-to-single-contributor contributors-list { work-id: work-id, amount: total-amount })
)

(define-private (distribute-to-single-contributor (contributor principal) (context { work-id: uint, amount: uint }))
  (let
    (
      (work-id (get work-id context))
      (total-amount (get amount context))
      (contributor-data (unwrap-panic (map-get? contributors { work-id: work-id, contributor: contributor })))
      (royalty-share (calculate-royalty total-amount (get percentage contributor-data)))
    )
    (map-set contributors
      { work-id: work-id, contributor: contributor }
      (merge contributor-data
        { pending-royalties: (+ (get pending-royalties contributor-data) royalty-share) }
      )
    )
    context
  )
)

;; Claim pending royalties
(define-public (claim-royalties (work-id uint))
  (let
    (
      (claimer tx-sender)
      (contributor-data (unwrap! (map-get? contributors { work-id: work-id, contributor: claimer }) err-invalid-contributor))
      (pending (get pending-royalties contributor-data))
    )
    (asserts! (> pending u0) err-no-royalties)
    
    ;; Transfer royalties from contract to contributor
    (unwrap! (as-contract (stx-transfer? pending tx-sender claimer)) err-transfer-failed)
    
    ;; Update contributor data
    (map-set contributors
      { work-id: work-id, contributor: claimer }
      (merge contributor-data
        {
          pending-royalties: u0,
          total-claimed: (+ (get total-claimed contributor-data) pending)
        }
      )
    )
    
    (ok pending)
  )
)

;; Archive a work (remove from active listings)
(define-public (archive-work (work-id uint))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get creator work-data)) err-unauthorized)
    
    (map-set works work-id
      (merge work-data { status: status-archived })
    )
    (ok true)
  )
)

;; Transfer work creator role (requires majority approval in real implementation)
(define-public (transfer-creator-role (work-id uint) (new-creator principal))
  (let
    (
      (work-data (unwrap! (map-get? works work-id) err-not-found))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get creator work-data)) err-unauthorized)
    (asserts! (is-contributor work-id new-creator) err-invalid-contributor)
    
    (map-set works work-id
      (merge work-data { creator: new-creator })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get work details
(define-read-only (get-work-details (work-id uint))
  (ok (unwrap! (map-get? works work-id) err-not-found))
)

;; Get contributor share information
(define-read-only (get-contributor-share (work-id uint) (contributor principal))
  (ok (unwrap! (map-get? contributors { work-id: work-id, contributor: contributor }) err-invalid-contributor))
)

;; Check if address is a contributor
(define-read-only (is-contributor (work-id uint) (address principal))
  (match (map-get? contributors { work-id: work-id, contributor: address })
    contributor-data (get is-active contributor-data)
    false
  )
)

;; Check if user has access to work
(define-read-only (has-access (work-id uint) (reader principal))
  (default-to false (map-get? access-registry { work-id: work-id, reader: reader }))
)

;; Get pending royalties for a contributor
(define-read-only (get-pending-royalties (work-id uint) (contributor principal))
  (match (map-get? contributors { work-id: work-id, contributor: contributor })
    contributor-data (ok (get pending-royalties contributor-data))
    err-invalid-contributor
  )
)

;; Get total revenue for a work
(define-read-only (get-total-revenue (work-id uint))
  (match (map-get? works work-id)
    work-data (ok (get total-revenue work-data))
    err-not-found
  )
)

;; Get work status
(define-read-only (get-work-status (work-id uint))
  (match (map-get? works work-id)
    work-data (ok (get status work-data))
    err-not-found
  )
)

;; Get revenue ledger for a work
(define-read-only (get-revenue-ledger (work-id uint))
  (ok (unwrap! (map-get? revenue-ledger work-id) err-not-found))
)

;; Get invitation details
(define-read-only (get-invitation (work-id uint) (invitee principal))
  (ok (unwrap! (map-get? invitations { work-id: work-id, invitee: invitee }) err-not-found))
)

;; Get current work nonce
(define-read-only (get-work-count)
  (ok (var-get work-nonce))
)

;; Get list of work owners
(define-read-only (get-work-owners (work-id uint))
  (ok (unwrap! (map-get? work-ownership work-id) err-not-found))
)

;; title: writenet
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

