;; Science Funding DAO Smart Contract
;; A decentralized platform for community-backed scientific research funding

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-insufficient-tokens (err u106))
(define-constant err-proposal-not-approved (err u107))
(define-constant err-already-funded (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-insufficient-funds (err u110))
(define-constant err-contract-paused (err u111))
(define-constant err-invalid-milestone (err u112))
(define-constant err-milestone-completed (err u113))

;; Minimum tokens required to create a proposal
(define-constant min-tokens-for-proposal u100)

;; Voting period in blocks (approximately 10 days)
(define-constant voting-period u1440)

;; Minimum votes needed for quorum
(define-constant quorum-threshold u1000)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var contract-paused bool false)
(define-data-var voting-period-blocks uint u1440)
(define-data-var min-quorum uint u1000)

;; Proposal status types
(define-constant status-pending u0)
(define-constant status-active u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-funded u4)
(define-constant status-completed u5)
(define-constant status-cancelled u6)

;; Data Maps

;; Proposal storage
(define-map proposals
  { proposal-id: uint }
  {
    researcher: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    funding-goal: uint,
    votes-for: uint,
    votes-against: uint,
    status: uint,
    created-at: uint,
    voting-ends-at: uint,
    total-milestones: uint,
    completed-milestones: uint,
    funds-released: uint
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Member governance token balances
(define-map member-balances
  { member: principal }
  { balance: uint }
)

;; Milestone tracking
(define-map milestones
  { proposal-id: uint, milestone-id: uint }
  { 
    description: (string-ascii 256),
    funding-amount: uint,
    completed: bool,
    completed-at: uint
  }
)

;; Proposal funding records
(define-map proposal-funding
  { proposal-id: uint }
  { 
    total-allocated: uint,
    total-disbursed: uint,
    last-disbursement: uint
  }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (check-paused)
  (not (var-get contract-paused))
)

(define-private (get-member-balance (member principal))
  (default-to u0 (get balance (map-get? member-balances { member: member })))
)

(define-private (calculate-voting-power (member principal))
  (get-member-balance member)
)

(define-private (update-proposal-status (proposal-id uint) (current-height uint))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) false))
    (votes-for (get votes-for proposal))
    (votes-against (get votes-against proposal))
    (voting-ended (>= current-height (get voting-ends-at proposal)))
  )
    (if (and voting-ended (is-eq (get status proposal) status-active))
      (if (and (>= votes-for (var-get min-quorum)) (> votes-for votes-against))
        (begin
          (map-set proposals { proposal-id: proposal-id }
            (merge proposal { status: status-approved })
          )
          true
        )
        (begin
          (map-set proposals { proposal-id: proposal-id }
            (merge proposal { status: status-rejected })
          )
          true
        )
      )
      false
    )
  )
)

;; Public Functions

;; Initialize member with governance tokens
(define-public (distribute-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (let (
      (current-balance (get-member-balance recipient))
    )
      (map-set member-balances
        { member: recipient }
        { balance: (+ current-balance amount) }
      )
      (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) amount))
      (ok true)
    )
  )
)

;; Create a new research proposal
(define-public (create-proposal 
  (title (string-ascii 256))
  (description (string-ascii 1024))
  (funding-goal uint)
  (milestone-count uint)
)
  (begin
    (asserts! (check-paused) err-contract-paused)
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (>= (get-member-balance tx-sender) min-tokens-for-proposal) err-insufficient-tokens)
    (let (
      (proposal-id (+ (var-get proposal-counter) u1))
      (voting-end (+ stacks-block-height (var-get voting-period-blocks)))
    )
      (map-set proposals
        { proposal-id: proposal-id }
        {
          researcher: tx-sender,
          title: title,
          description: description,
          funding-goal: funding-goal,
          votes-for: u0,
          votes-against: u0,
          status: status-active,
          created-at: stacks-block-height,
          voting-ends-at: voting-end,
          total-milestones: milestone-count,
          completed-milestones: u0,
          funds-released: u0
        }
      )
      (map-set proposal-funding
        { proposal-id: proposal-id }
        {
          total-allocated: u0,
          total-disbursed: u0,
          last-disbursement: u0
        }
      )
      (var-set proposal-counter proposal-id)
      (ok proposal-id)
    )
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (begin
    (asserts! (check-paused) err-contract-paused)
    (let (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (voter-weight (calculate-voting-power tx-sender))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
      (asserts! (is-none existing-vote) err-already-voted)
      (asserts! (> voter-weight u0) err-insufficient-tokens)
      (asserts! (is-eq (get status proposal) status-active) err-invalid-status)
      (asserts! (< stacks-block-height (get voting-ends-at proposal)) err-voting-closed)
      
      (map-set votes
        { proposal-id: proposal-id, voter: tx-sender }
        { vote: vote-for, weight: voter-weight }
      )
      
      (if vote-for
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { votes-for: (+ (get votes-for proposal) voter-weight) })
        )
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { votes-against: (+ (get votes-against proposal) voter-weight) })
        )
      )
      
      (ok true)
    )
  )
)

;; Finalize voting and update proposal status
(define-public (finalize-proposal (proposal-id uint))
  (begin
    (asserts! (check-paused) err-contract-paused)
    (let (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    )
      (asserts! (>= stacks-block-height (get voting-ends-at proposal)) err-voting-closed)
      (asserts! (is-eq (get status proposal) status-active) err-invalid-status)
      (asserts! (update-proposal-status proposal-id stacks-block-height) err-invalid-status)
      (ok true)
    )
  )
)

;; Fund the DAO treasury
(define-public (fund-treasury (amount uint))
  (begin
    (asserts! (check-paused) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Disburse funds to approved proposal
(define-public (disburse-funds (proposal-id uint))
  (begin
    (asserts! (check-paused) err-contract-paused)
    (let (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (funding-info (unwrap! (map-get? proposal-funding { proposal-id: proposal-id }) err-not-found))
      (funding-goal (get funding-goal proposal))
    )
      (asserts! (is-eq (get status proposal) status-approved) err-proposal-not-approved)
      (asserts! (>= (var-get treasury-balance) funding-goal) err-insufficient-funds)
      (asserts! (is-eq (get total-disbursed funding-info) u0) err-already-funded)
      
      (try! (as-contract (stx-transfer? funding-goal tx-sender (get researcher proposal))))
      
      (var-set treasury-balance (- (var-get treasury-balance) funding-goal))
      
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: status-funded, funds-released: funding-goal })
      )
      
      (map-set proposal-funding
        { proposal-id: proposal-id }
        (merge funding-info { 
          total-allocated: funding-goal,
          total-disbursed: funding-goal,
          last-disbursement: stacks-block-height
        })
      )
      
      (ok true)
    )
  )
)

;; Add milestone to proposal
(define-public (add-milestone (proposal-id uint) (milestone-id uint) (description (string-ascii 256)) (funding-amount uint))
  (begin
    (asserts! (check-paused) err-contract-paused)
    (let (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    )
      (asserts! (is-eq tx-sender (get researcher proposal)) err-unauthorized)
      (asserts! (or (is-eq (get status proposal) status-active) (is-eq (get status proposal) status-pending)) err-invalid-status)
      (asserts! (<= milestone-id (get total-milestones proposal)) err-invalid-milestone)
      
      (map-set milestones
        { proposal-id: proposal-id, milestone-id: milestone-id }
        {
          description: description,
          funding-amount: funding-amount,
          completed: false,
          completed-at: u0
        }
      )
      (ok true)
    )
  )
)

;; Complete a milestone
(define-public (complete-milestone (proposal-id uint) (milestone-id uint))
  (begin
    (asserts! (check-paused) err-contract-paused)
    (let (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id }) err-not-found))
    )
      (asserts! (is-eq tx-sender (get researcher proposal)) err-unauthorized)
      (asserts! (is-eq (get status proposal) status-funded) err-invalid-status)
      (asserts! (not (get completed milestone)) err-milestone-completed)
      
      (map-set milestones
        { proposal-id: proposal-id, milestone-id: milestone-id }
        (merge milestone { completed: true, completed-at: stacks-block-height })
      )
      
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { completed-milestones: (+ (get completed-milestones proposal) u1) })
      )
      
      ;; Mark as completed if all milestones are done
      (if (is-eq (+ (get completed-milestones proposal) u1) (get total-milestones proposal))
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { status: status-completed })
        )
        true
      )
      
      (ok true)
    )
  )
)

;; Cancel a proposal (only by researcher before voting ends)
(define-public (cancel-proposal (proposal-id uint))
  (begin
    (asserts! (check-paused) err-contract-paused)
    (let (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    )
      (asserts! (is-eq tx-sender (get researcher proposal)) err-unauthorized)
      (asserts! (is-eq (get status proposal) status-active) err-invalid-status)
      
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: status-cancelled })
      )
      (ok true)
    )
  )
)

;; Admin: Pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin: Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Admin: Update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-amount)
    (var-set voting-period-blocks new-period)
    (ok true)
  )
)

;; Admin: Update minimum quorum
(define-public (set-min-quorum (new-quorum uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-quorum u0) err-invalid-amount)
    (var-set min-quorum new-quorum)
    (ok true)
  )
)

;; Read-only Functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

;; Get member token balance
(define-read-only (get-balance (member principal))
  (ok (get-member-balance member))
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

;; Get total tokens distributed
(define-read-only (get-total-tokens)
  (ok (var-get total-tokens-distributed))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Get voting period
(define-read-only (get-voting-period)
  (ok (var-get voting-period-blocks))
)

;; Get minimum quorum
(define-read-only (get-quorum)
  (ok (var-get min-quorum))
)

;; Get milestone information
(define-read-only (get-milestone (proposal-id uint) (milestone-id uint))
  (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id })
)

;; Get proposal funding info
(define-read-only (get-funding-info (proposal-id uint))
  (map-get? proposal-funding { proposal-id: proposal-id })
)

;; Check if address has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
  (ok (get status (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found)))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (ok (and (is-eq (get status proposal) status-active) (< stacks-block-height (get voting-ends-at proposal))))
    err-not-found
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Calculate proposal result without finalizing
(define-read-only (calculate-result (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
      (let (
        (votes-for (get votes-for proposal))
        (votes-against (get votes-against proposal))
      )
        (ok {
          would-pass: (and (>= votes-for (var-get min-quorum)) (> votes-for votes-against)),
          votes-for: votes-for,
          votes-against: votes-against,
          quorum-met: (>= votes-for (var-get min-quorum))
        })
      )
    err-not-found
  )
)

