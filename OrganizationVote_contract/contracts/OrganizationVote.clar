
;; title: OrganizationVote
;; version: 1.0.0
;; summary: Institutional governance platform for internal policy adoption and strategic planning
;; description: Smart contract for managing organizational voting on policies and strategic decisions

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_VOTING_CLOSED (err u102))
(define-constant ERR_ALREADY_VOTED (err u103))
(define-constant ERR_INVALID_MEMBER (err u104))
(define-constant ERR_PROPOSAL_ACTIVE (err u105))
(define-constant ERR_INSUFFICIENT_VOTES (err u106))

;; Voting durations (in blocks)
(define-constant VOTING_DURATION u1008) ;; ~1 week at 10 min/block
(define-constant MIN_VOTES_FOR_QUORUM u3)

;; data vars
(define-data-var next-proposal-id uint u1)
(define-data-var organization-name (string-ascii 100) "")

;; data maps

;; Organization members with voting rights
(define-map organization-members principal bool)

;; Proposals mapping
(define-map proposals
  uint
  {
    id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    proposal-type: (string-ascii 50) ;; "policy", "strategic", "operational"
  }
)

;; Track individual votes to prevent double voting
(define-map votes { proposal-id: uint, voter: principal } bool)

;; public functions

;; Initialize the organization (only once by contract owner)
(define-public (initialize-organization (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq (var-get organization-name) "") ERR_UNAUTHORIZED)
    (var-set organization-name name)
    (map-set organization-members CONTRACT_OWNER true)
    (ok true)
  )
)

;; Add a new organization member (only by contract owner)
(define-public (add-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set organization-members member true)
    (ok true)
  )
)

;; Remove an organization member (only by contract owner)
(define-public (remove-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-delete organization-members member)
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type (string-ascii 50))
)
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (start-block block-height)
      (end-block (+ block-height VOTING_DURATION))
    )
    (asserts! (default-to false (map-get? organization-members tx-sender)) ERR_INVALID_MEMBER)

    ;; Create the proposal
    (map-set proposals proposal-id {
      id: proposal-id,
      title: title,
      description: description,
      proposer: tx-sender,
      start-block: start-block,
      end-block: end-block,
      votes-for: u0,
      votes-against: u0,
      executed: false,
      proposal-type: proposal-type
    })

    ;; Increment proposal counter
    (var-set next-proposal-id (+ proposal-id u1))

    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (has-voted (default-to false (map-get? votes { proposal-id: proposal-id, voter: tx-sender })))
    )
    (asserts! (default-to false (map-get? organization-members tx-sender)) ERR_INVALID_MEMBER)
    (asserts! (not has-voted) ERR_ALREADY_VOTED)
    (asserts! (<= block-height (get end-block proposal)) ERR_VOTING_CLOSED)

    ;; Record the vote
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } true)

    ;; Update vote counts
    (if vote-for
      (map-set proposals proposal-id (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
      (map-set proposals proposal-id (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
    )

    (ok true)
  )
)

;; Execute a proposal (can be called by any member after voting period ends)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
    )
    (asserts! (default-to false (map-get? organization-members tx-sender)) ERR_INVALID_MEMBER)
    (asserts! (> block-height (get end-block proposal)) ERR_VOTING_CLOSED)
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_ACTIVE)
    (asserts! (>= total-votes MIN_VOTES_FOR_QUORUM) ERR_INSUFFICIENT_VOTES)

    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal { executed: true }))

    (ok {
      proposal-id: proposal-id,
      passed: (> (get votes-for proposal) (get votes-against proposal)),
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal)
    })
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Check if a user is a member
(define-read-only (is-member (user principal))
  (default-to false (map-get? organization-members user))
)

;; Check if a user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (default-to false (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (- (var-get next-proposal-id) u1)
)

;; Get organization name
(define-read-only (get-organization-name)
  (var-get organization-name)
)

;; Check if proposal voting is active
(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
      (<= block-height (get end-block proposal))
      (>= block-height (get start-block proposal))
    )
    false
  )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      id: (get id proposal),
      title: (get title proposal),
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
      passed: (> (get votes-for proposal) (get votes-against proposal)),
      executed: (get executed proposal),
      voting-ended: (> block-height (get end-block proposal))
    })
    ERR_PROPOSAL_NOT_FOUND
  )
)

;; private functions
;;
