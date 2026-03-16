;; Wedding Budget & Contribution Smart Contract
;; A transparent system for managing wedding finances with family contributions and expense tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-budget-exceeded (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-event-closed (err u108))
(define-constant err-invalid-category (err u109))

;; Data Variables
(define-data-var wedding-event-name (string-ascii 100) "")
(define-data-var wedding-date uint u0)
(define-data-var total-budget uint u0)
(define-data-var total-contributions uint u0)
(define-data-var total-expenses uint u0)
(define-data-var event-status (string-ascii 20) "active")
(define-data-var next-contributor-id uint u1)
(define-data-var next-expense-id uint u1)
(define-data-var organizer-one principal contract-owner)
(define-data-var organizer-two principal contract-owner)

;; Data Maps

;; Contributor information
(define-map contributors
  { contributor-id: uint }
  {
    wallet: principal,
    name: (string-ascii 50),
    total-contributed: uint,
    pledge-amount: uint,
    contribution-count: uint,
    registered-at: uint
  }
)

;; Reverse lookup for contributor ID by wallet
(define-map contributor-wallet-to-id
  { wallet: principal }
  { contributor-id: uint }
)

;; Individual contribution records
(define-map contribution-records
  { contributor-id: uint, contribution-index: uint }
  {
    amount: uint,
    timestamp: uint,
    note: (string-ascii 100)
  }
)

;; Expense records
(define-map expenses
  { expense-id: uint }
  {
    description: (string-ascii 200),
    category: (string-ascii 50),
    amount: uint,
    vendor: (string-ascii 100),
    recorded-by: principal,
    timestamp: uint,
    paid: bool
  }
)

;; Category budgets
(define-map category-budgets
  { category: (string-ascii 50) }
  {
    allocated: uint,
    spent: uint
  }
)

;; Authorized spenders
(define-map authorized-spenders
  { spender: principal }
  { authorized: bool }
)

;; Private Functions

(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-organizer)
  (or 
    (is-eq tx-sender (var-get organizer-one))
    (is-eq tx-sender (var-get organizer-two))
  )
)

(define-private (is-authorized-spender)
  (default-to false (get authorized (map-get? authorized-spenders { spender: tx-sender })))
)

(define-private (event-is-active)
  (is-eq (var-get event-status) "active")
)

;; Read-Only Functions

(define-read-only (get-wedding-info)
  {
    event-name: (var-get wedding-event-name),
    wedding-date: (var-get wedding-date),
    total-budget: (var-get total-budget),
    total-contributions: (var-get total-contributions),
    total-expenses: (var-get total-expenses),
    remaining-budget: (- (var-get total-contributions) (var-get total-expenses)),
    status: (var-get event-status),
    organizer-one: (var-get organizer-one),
    organizer-two: (var-get organizer-two)
  }
)

(define-read-only (get-contributor (contributor-id uint))
  (map-get? contributors { contributor-id: contributor-id })
)

(define-read-only (get-contributor-by-wallet (wallet principal))
  (match (map-get? contributor-wallet-to-id { wallet: wallet })
    contributor-data (map-get? contributors { contributor-id: (get contributor-id contributor-data) })
    none
  )
)

(define-read-only (get-contribution-record (contributor-id uint) (contribution-index uint))
  (map-get? contribution-records { contributor-id: contributor-id, contribution-index: contribution-index })
)

(define-read-only (get-expense (expense-id uint))
  (map-get? expenses { expense-id: expense-id })
)

(define-read-only (get-category-budget (category (string-ascii 50)))
  (map-get? category-budgets { category: category })
)

(define-read-only (get-total-contributors)
  (- (var-get next-contributor-id) u1)
)

(define-read-only (get-total-expenses-count)
  (- (var-get next-expense-id) u1)
)

(define-read-only (is-spender-authorized (spender principal))
  (default-to false (get authorized (map-get? authorized-spenders { spender: spender })))
)

(define-read-only (get-remaining-budget)
  (- (var-get total-contributions) (var-get total-expenses))
)

(define-read-only (get-category-remaining (category (string-ascii 50)))
  (match (map-get? category-budgets { category: category })
    budget-data (- (get allocated budget-data) (get spent budget-data))
    u0
  )
)

;; Public Functions

;; Initialize wedding event
(define-public (initialize-wedding 
    (event-name (string-ascii 100))
    (date uint)
    (budget uint)
    (second-organizer principal)
  )
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (> budget u0) err-invalid-amount)
    (var-set wedding-event-name event-name)
    (var-set wedding-date date)
    (var-set total-budget budget)
    (var-set organizer-two second-organizer)
    (map-set authorized-spenders { spender: contract-owner } { authorized: true })
    (map-set authorized-spenders { spender: second-organizer } { authorized: true })
    (ok true)
  )
)

;; Register as a contributor
(define-public (register-contributor (name (string-ascii 50)) (pledge uint))
  (let
    (
      (contributor-id (var-get next-contributor-id))
      (existing (map-get? contributor-wallet-to-id { wallet: tx-sender }))
    )
    (asserts! (is-none existing) err-already-exists)
    (asserts! (event-is-active) err-event-closed)
    (map-set contributors
      { contributor-id: contributor-id }
      {
        wallet: tx-sender,
        name: name,
        total-contributed: u0,
        pledge-amount: pledge,
        contribution-count: u0,
        registered-at: burn-block-height
      }
    )
    (map-set contributor-wallet-to-id
      { wallet: tx-sender }
      { contributor-id: contributor-id }
    )
    (var-set next-contributor-id (+ contributor-id u1))
    (ok contributor-id)
  )
)

;; Make a contribution
(define-public (contribute (amount uint) (note (string-ascii 100)))
  (let
    (
      (contributor-lookup (map-get? contributor-wallet-to-id { wallet: tx-sender }))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (event-is-active) err-event-closed)
    (asserts! (is-some contributor-lookup) err-not-found)
    (let
      (
        (contributor-id (get contributor-id (unwrap-panic contributor-lookup)))
        (contributor-data (unwrap-panic (map-get? contributors { contributor-id: contributor-id })))
        (new-total (+ (get total-contributed contributor-data) amount))
        (contribution-index (get contribution-count contributor-data))
      )
      ;; Record the contribution
      (map-set contribution-records
        { contributor-id: contributor-id, contribution-index: contribution-index }
        {
          amount: amount,
          timestamp: burn-block-height,
          note: note
        }
      )
      ;; Update contributor data
      (map-set contributors
        { contributor-id: contributor-id }
        (merge contributor-data {
          total-contributed: new-total,
          contribution-count: (+ contribution-index u1)
        })
      )
      ;; Update total contributions
      (var-set total-contributions (+ (var-get total-contributions) amount))
      (ok true)
    )
  )
)

;; Update pledge amount
(define-public (update-pledge (new-pledge uint))
  (let
    (
      (contributor-lookup (map-get? contributor-wallet-to-id { wallet: tx-sender }))
    )
    (asserts! (is-some contributor-lookup) err-not-found)
    (let
      (
        (contributor-id (get contributor-id (unwrap-panic contributor-lookup)))
        (contributor-data (unwrap-panic (map-get? contributors { contributor-id: contributor-id })))
      )
      (map-set contributors
        { contributor-id: contributor-id }
        (merge contributor-data { pledge-amount: new-pledge })
      )
      (ok true)
    )
  )
)

;; Record an expense
(define-public (record-expense
    (description (string-ascii 200))
    (category (string-ascii 50))
    (amount uint)
    (vendor (string-ascii 100))
  )
  (let
    (
      (expense-id (var-get next-expense-id))
      (category-data (map-get? category-budgets { category: category }))
    )
    (asserts! (or (is-organizer) (is-authorized-spender)) err-unauthorized)
    (asserts! (event-is-active) err-event-closed)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= (+ (var-get total-expenses) amount) (var-get total-contributions)) err-insufficient-funds)
    
    ;; Check category budget if it exists
    (if (is-some category-data)
      (let
        (
          (budget-info (unwrap-panic category-data))
          (new-spent (+ (get spent budget-info) amount))
        )
        (asserts! (<= new-spent (get allocated budget-info)) err-budget-exceeded)
        (map-set category-budgets
          { category: category }
          (merge budget-info { spent: new-spent })
        )
        true
      )
      true
    )
    
    ;; Record the expense
    (map-set expenses
      { expense-id: expense-id }
      {
        description: description,
        category: category,
        amount: amount,
        vendor: vendor,
        recorded-by: tx-sender,
        timestamp: burn-block-height,
        paid: false
      }
    )
    
    ;; Update totals
    (var-set total-expenses (+ (var-get total-expenses) amount))
    (var-set next-expense-id (+ expense-id u1))
    (ok expense-id)
  )
)

;; Mark expense as paid
(define-public (mark-expense-paid (expense-id uint))
  (let
    (
      (expense-data (map-get? expenses { expense-id: expense-id }))
    )
    (asserts! (or (is-organizer) (is-authorized-spender)) err-unauthorized)
    (asserts! (is-some expense-data) err-not-found)
    (map-set expenses
      { expense-id: expense-id }
      (merge (unwrap-panic expense-data) { paid: true })
    )
    (ok true)
  )
)

;; Set category budget
(define-public (set-category-budget (category (string-ascii 50)) (allocated uint))
  (begin
    (asserts! (is-organizer) err-unauthorized)
    (asserts! (> allocated u0) err-invalid-amount)
    (let
      (
        (existing (map-get? category-budgets { category: category }))
      )
      (map-set category-budgets
        { category: category }
        {
          allocated: allocated,
          spent: (if (is-some existing) (get spent (unwrap-panic existing)) u0)
        }
      )
      (ok true)
    )
  )
)

;; Authorize spender
(define-public (authorize-spender (spender principal))
  (begin
    (asserts! (is-organizer) err-unauthorized)
    (map-set authorized-spenders
      { spender: spender }
      { authorized: true }
    )
    (ok true)
  )
)

;; Revoke spender authorization
(define-public (revoke-spender (spender principal))
  (begin
    (asserts! (is-organizer) err-unauthorized)
    (map-set authorized-spenders
      { spender: spender }
      { authorized: false }
    )
    (ok true)
  )
)

;; Update event status
(define-public (update-event-status (new-status (string-ascii 20)))
  (begin
    (asserts! (is-organizer) err-unauthorized)
    (var-set event-status new-status)
    (ok true)
  )
)

;; Close the event
(define-public (close-event)
  (begin
    (asserts! (is-organizer) err-unauthorized)
    (var-set event-status "closed")
    (ok true)
  )
)

;; Reopen the event
(define-public (reopen-event)
  (begin
    (asserts! (is-organizer) err-unauthorized)
    (var-set event-status "active")
    (ok true)
  )
)

;; title: wedding-budget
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

