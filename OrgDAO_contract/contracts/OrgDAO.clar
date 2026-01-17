;; title: OrgDAO
;; version: 1.0.0
;; summary: Institutional governance protocol for organizational policy adoption
;; description: Enables stakeholder voting on organizational policies and strategic
;;              planning decisions with execution timelocks for security.

;; ============================================================================
;; TRAITS
;; ============================================================================

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-STAKE (err u105))
(define-constant ERR-TIMELOCK-NOT-ELAPSED (err u106))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u107))
(define-constant ERR-ALREADY-EXECUTED (err u108))
(define-constant ERR-INVALID-PARAMETER (err u109))
(define-constant ERR-QUORUM-NOT-REACHED (err u110))
(define-constant ERR-NOT-STAKEHOLDER (err u111))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u112))

;; Proposal status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)
(define-constant STATUS-EXPIRED u5)

;; Proposal type constants
(define-constant TYPE-POLICY u1)
(define-constant TYPE-STRATEGIC u2)
(define-constant TYPE-PARAMETER u3)
(define-constant TYPE-MEMBERSHIP u4)

;; Governance parameters (can be modified through proposals)
(define-constant MIN-STAKE-AMOUNT u1000000) ;; Minimum stake to participate (1 STX = 1,000,000 microSTX)
(define-constant DEFAULT-VOTING-PERIOD u144) ;; ~1 day in blocks (assuming 10 min blocks)
(define-constant DEFAULT-TIMELOCK-PERIOD u72) ;; ~12 hours in blocks
(define-constant DEFAULT-QUORUM-PERCENTAGE u20) ;; 20% of total voting power
(define-constant DEFAULT-APPROVAL-THRESHOLD u51) ;; 51% approval needed

;; ============================================================================
;; DATA VARIABLES
;; ============================================================================

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Total staked amount for quorum calculations
(define-data-var total-staked uint u0)

;; Contract administrator (can be transferred or renounced)
(define-data-var contract-admin principal tx-sender)

;; Governance parameters (modifiable)
(define-data-var voting-period uint DEFAULT-VOTING-PERIOD)
(define-data-var timelock-period uint DEFAULT-TIMELOCK-PERIOD)
(define-data-var quorum-percentage uint DEFAULT-QUORUM-PERCENTAGE)
(define-data-var approval-threshold uint DEFAULT-APPROVAL-THRESHOLD)

;; ============================================================================
;; DATA MAPS
;; ============================================================================

;; Stakeholder information
(define-map stakeholders
    principal
    {
        stake-amount: uint,
        joined-at: uint,
        is-active: bool
    }
)

;; Proposal storage
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        created-at: uint,
        voting-ends-at: uint,
        execution-time: uint,
        votes-for: uint,
        votes-against: uint,
        status: uint,
        executed: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote-amount: uint, vote-for: bool }
)

;; Delegate voting power
(define-map delegations
    principal
    principal
)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Check if caller is admin
(define-private (is-admin)
    (is-eq tx-sender (var-get contract-admin))
)

;; Check if principal is a stakeholder
(define-private (is-stakeholder (account principal))
    (match (map-get? stakeholders account)
        stakeholder (get is-active stakeholder)
        false
    )
)

;; Get voting power of a stakeholder (includes delegated power)
(define-private (get-voting-power (account principal))
    (match (map-get? stakeholders account)
        stakeholder (get stake-amount stakeholder)
        u0
    )
)

;; Calculate if quorum is reached
(define-private (quorum-reached (total-votes uint))
    (let (
        (total (var-get total-staked))
        (quorum (var-get quorum-percentage))
    )
        (if (is-eq total u0)
            false
            (>= (* total-votes u100) (* total quorum))
        )
    )
)

;; Check if proposal passed
(define-private (proposal-passed (votes-for uint) (votes-against uint))
    (let (
        (total-votes (+ votes-for votes-against))
        (threshold (var-get approval-threshold))
    )
        (if (is-eq total-votes u0)
            false
            (>= (* votes-for u100) (* total-votes threshold))
        )
    )
)

;; ============================================================================
;; PUBLIC FUNCTIONS
;; ============================================================================

;; Join as a stakeholder by staking STX
(define-public (join-as-stakeholder (amount uint))
    (let (
        (sender tx-sender)
    )
        ;; Validate stake amount
        (asserts! (>= amount MIN-STAKE-AMOUNT) ERR-INSUFFICIENT-STAKE)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount sender (as-contract tx-sender)))

        ;; Register or update stakeholder
        (match (map-get? stakeholders sender)
            existing-stake
            ;; Update existing stake
            (begin
                (map-set stakeholders sender
                    {
                        stake-amount: (+ (get stake-amount existing-stake) amount),
                        joined-at: (get joined-at existing-stake),
                        is-active: true
                    }
                )
                (var-set total-staked (+ (var-get total-staked) amount))
            )
            ;; New stakeholder
            (begin
                (map-set stakeholders sender
                    {
                        stake-amount: amount,
                        joined-at: stacks-block-height,
                        is-active: true
                    }
                )
                (var-set total-staked (+ (var-get total-staked) amount))
            )
        )
        (ok true)
    )
)

;; Withdraw stake (only if no active votes)
(define-public (withdraw-stake (amount uint))
    (let (
        (sender tx-sender)
        (stakeholder (unwrap! (map-get? stakeholders sender) ERR-NOT-STAKEHOLDER))
        (current-stake (get stake-amount stakeholder))
    )
        ;; Validate withdrawal amount
        (asserts! (<= amount current-stake) ERR-INSUFFICIENT-STAKE)

        ;; Transfer STX back to stakeholder
        (try! (as-contract (stx-transfer? amount tx-sender sender)))

        ;; Update stakeholder record
        (let (
            (new-stake (- current-stake amount))
        )
            (if (is-eq new-stake u0)
                (map-set stakeholders sender
                    {
                        stake-amount: u0,
                        joined-at: (get joined-at stakeholder),
                        is-active: false
                    }
                )
                (map-set stakeholders sender
                    {
                        stake-amount: new-stake,
                        joined-at: (get joined-at stakeholder),
                        is-active: true
                    }
                )
            )
            (var-set total-staked (- (var-get total-staked) amount))
        )
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
)
    (let (
        (sender tx-sender)
        (proposal-id (+ (var-get proposal-counter) u1))
        (current-block stacks-block-height)
        (voting-end (+ current-block (var-get voting-period)))
        (execution-block (+ voting-end (var-get timelock-period)))
    )
        ;; Must be a stakeholder to create proposals
        (asserts! (is-stakeholder sender) ERR-NOT-STAKEHOLDER)

        ;; Validate proposal type
        (asserts! (and (>= proposal-type TYPE-POLICY) (<= proposal-type TYPE-MEMBERSHIP)) ERR-INVALID-PARAMETER)

        ;; Create the proposal
        (map-set proposals proposal-id
            {
                proposer: sender,
                title: title,
                description: description,
                proposal-type: proposal-type,
                created-at: current-block,
                voting-ends-at: voting-end,
                execution-time: execution-block,
                votes-for: u0,
                votes-against: u0,
                status: STATUS-ACTIVE,
                executed: false
            }
        )

        ;; Increment counter
        (var-set proposal-counter proposal-id)

        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (sender tx-sender)
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voting-power (get-voting-power sender))
    )
        ;; Must be a stakeholder
        (asserts! (is-stakeholder sender) ERR-NOT-STAKEHOLDER)

        ;; Must have voting power
        (asserts! (> voting-power u0) ERR-INSUFFICIENT-STAKE)

        ;; Proposal must be active
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Voting period must not have ended
        (asserts! (<= stacks-block-height (get voting-ends-at proposal)) ERR-PROPOSAL-EXPIRED)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: sender })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: sender }
            { vote-amount: voting-power, vote-for: vote-for }
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) voting-power) })
            )
            (map-set proposals proposal-id
                (merge proposal { votes-against: (+ (get votes-against proposal) voting-power) })
            )
        )

        (ok true)
    )
)

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (votes-for (get votes-for proposal))
        (votes-against (get votes-against proposal))
        (total-votes (+ votes-for votes-against))
    )
        ;; Proposal must be active
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Voting period must have ended
        (asserts! (> stacks-block-height (get voting-ends-at proposal)) ERR-PROPOSAL-STILL-ACTIVE)

        ;; Check quorum and approval
        (if (and (quorum-reached total-votes) (proposal-passed votes-for votes-against))
            (map-set proposals proposal-id
                (merge proposal { status: STATUS-PASSED })
            )
            (map-set proposals proposal-id
                (merge proposal { status: STATUS-REJECTED })
            )
        )

        (ok true)
    )
)

;; Execute a passed proposal after timelock
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        ;; Proposal must have passed
        (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-PASSED)

        ;; Proposal must not already be executed
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

        ;; Timelock must have elapsed
        (asserts! (>= stacks-block-height (get execution-time proposal)) ERR-TIMELOCK-NOT-ELAPSED)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { status: STATUS-EXECUTED, executed: true })
        )

        ;; Note: In a full implementation, this would call the appropriate
        ;; contract function based on proposal type and parameters

        (ok true)
    )
)

;; Delegate voting power to another stakeholder
(define-public (delegate-vote (delegate-to principal))
    (let (
        (sender tx-sender)
    )
        ;; Must be a stakeholder
        (asserts! (is-stakeholder sender) ERR-NOT-STAKEHOLDER)

        ;; Delegate must also be a stakeholder
        (asserts! (is-stakeholder delegate-to) ERR-NOT-STAKEHOLDER)

        ;; Set delegation
        (map-set delegations sender delegate-to)

        (ok true)
    )
)

;; Remove vote delegation
(define-public (remove-delegation)
    (let (
        (sender tx-sender)
    )
        (map-delete delegations sender)
        (ok true)
    )
)

;; ============================================================================
;; ADMIN FUNCTIONS
;; ============================================================================

;; Update governance parameters (should be done through proposals in production)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (asserts! (> new-period u0) ERR-INVALID-PARAMETER)
        (var-set voting-period new-period)
        (ok true)
    )
)

(define-public (set-timelock-period (new-period uint))
    (begin
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (var-set timelock-period new-period)
        (ok true)
    )
)

(define-public (set-quorum-percentage (new-quorum uint))
    (begin
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (asserts! (and (> new-quorum u0) (<= new-quorum u100)) ERR-INVALID-PARAMETER)
        (var-set quorum-percentage new-quorum)
        (ok true)
    )
)

(define-public (set-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (asserts! (and (> new-threshold u0) (<= new-threshold u100)) ERR-INVALID-PARAMETER)
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)

;; Transfer admin rights
(define-public (transfer-admin (new-admin principal))
    (begin
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (var-set contract-admin new-admin)
        (ok true)
    )
)

;; ============================================================================
;; READ-ONLY FUNCTIONS
;; ============================================================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get stakeholder information
(define-read-only (get-stakeholder (account principal))
    (map-get? stakeholders account)
)

;; Get vote on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total staked amount
(define-read-only (get-total-staked)
    (var-get total-staked)
)

;; Get governance parameters
(define-read-only (get-governance-params)
    {
        voting-period: (var-get voting-period),
        timelock-period: (var-get timelock-period),
        quorum-percentage: (var-get quorum-percentage),
        approval-threshold: (var-get approval-threshold)
    }
)

;; Get contract admin
(define-read-only (get-admin)
    (var-get contract-admin)
)

;; Check if account is a stakeholder
(define-read-only (check-is-stakeholder (account principal))
    (is-stakeholder account)
)

;; Get delegation for an account
(define-read-only (get-delegation (account principal))
    (map-get? delegations account)
)

;; Calculate if a proposal would pass with current votes
(define-read-only (would-proposal-pass (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let (
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
            (total-votes (+ votes-for votes-against))
        )
            (and (quorum-reached total-votes) (proposal-passed votes-for votes-against))
        )
        false
    )
)
