;; NGO Payroll Management System
;; A blockchain-based payroll solution for non-profit organizations
;; Handles staff payments, volunteer compensation, and budget tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-admin (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-budget (err u103))
(define-constant err-member-exists (err u104))
(define-constant err-member-not-found (err u105))
(define-constant err-member-inactive (err u106))
(define-constant err-payment-failed (err u107))
(define-constant err-invalid-cycle (err u108))
(define-constant err-not-initialized (err u109))
(define-constant err-already-initialized (err u110))
(define-constant err-payment-not-found (err u111))
(define-constant err-invalid-role (err u112))

;; Role types
(define-constant role-staff u1)
(define-constant role-volunteer u2)
(define-constant role-contractor u3)
(define-constant role-executive u4)

;; Payment types
(define-constant payment-salary u1)
(define-constant payment-bonus u2)
(define-constant payment-reimbursement u3)
(define-constant payment-stipend u4)

;; Data Variables
(define-data-var organization-initialized bool false)
(define-data-var organization-name (string-ascii 100) "")
(define-data-var total-budget uint u0)
(define-data-var remaining-budget uint u0)
(define-data-var total-disbursed uint u0)
(define-data-var payment-cycle uint u30) ;; days
(define-data-var minimum-balance-threshold uint u1000000) ;; 1 STX in micro-STX
(define-data-var member-count uint u0)
(define-data-var payment-count uint u0)
(define-data-var active-staff-count uint u0)
(define-data-var total-payroll-obligation uint u0)

;; Data Maps

;; Admin management
(define-map admins principal bool)

;; Staff member records
(define-map staff-members
  principal
  {
    member-id: uint,
    name: (string-ascii 50),
    role: uint,
    compensation-amount: uint,
    join-block: uint,
    last-payment-block: uint,
    total-received: uint,
    is-active: bool,
    payment-frequency: uint
  }
)

;; Member ID to principal mapping
(define-map member-id-to-principal uint principal)

;; Payment history
(define-map payment-records
  uint
  {
    payment-id: uint,
    recipient: principal,
    amount: uint,
    payment-type: uint,
    payment-block: uint,
    authorized-by: principal,
    memo: (string-ascii 100)
  }
)

;; Payment tracking per member
(define-map member-payment-count principal uint)

;; Budget allocation tracking
(define-map budget-allocations
  uint  ;; fiscal period
  {
    period-start: uint,
    period-end: uint,
    allocated-amount: uint,
    spent-amount: uint
  }
)

;; Private Functions

(define-private (is-admin (caller principal))
  (default-to false (map-get? admins caller))
)

(define-private (is-contract-owner (caller principal))
  (is-eq caller contract-owner)
)

(define-private (check-admin)
  (ok (asserts! (or (is-admin tx-sender) (is-contract-owner tx-sender)) err-not-admin))
)

(define-private (check-initialized)
  (ok (asserts! (var-get organization-initialized) err-not-initialized))
)

(define-private (update-budget-tracking (amount uint))
  (if (>= (var-get remaining-budget) amount)
    (begin
      (var-set remaining-budget (- (var-get remaining-budget) amount))
      (var-set total-disbursed (+ (var-get total-disbursed) amount))
      (ok true)
    )
    err-insufficient-budget
  )
)

(define-private (record-payment (recipient principal) (amount uint) (payment-type uint) (memo (string-ascii 100)))
  (if (> amount u0)
    (let
      (
        (new-payment-id (+ (var-get payment-count) u1))
      )
      (map-set payment-records
        new-payment-id
        {
          payment-id: new-payment-id,
          recipient: recipient,
          amount: amount,
          payment-type: payment-type,
          payment-block: stacks-block-height,
          authorized-by: tx-sender,
          memo: memo
        }
      )
      (var-set payment-count new-payment-id)
      (map-set member-payment-count
        recipient
        (+ (default-to u0 (map-get? member-payment-count recipient)) u1)
      )
      (ok new-payment-id)
    )
    err-invalid-amount
  )
)

(define-private (update-member-payment-info (member principal) (amount uint))
  (match (map-get? staff-members member)
    member-data
    (begin
      (map-set staff-members
        member
        (merge member-data {
          last-payment-block: stacks-block-height,
          total-received: (+ (get total-received member-data) amount)
        })
      )
      (ok true)
    )
    err-member-not-found
  )
)

(define-private (validate-payment-amount (amount uint))
  (and (> amount u0) (<= amount (var-get remaining-budget)))
)

(define-private (calculate-member-payroll-obligation (member principal))
  (match (map-get? staff-members member)
    member-data
    (if (get is-active member-data)
      (get compensation-amount member-data)
      u0
    )
    u0
  )
)

;; Public Functions

;; Initialize the organization
(define-public (initialize-organization (org-name (string-ascii 100)) (initial-budget uint))
  (begin
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (asserts! (not (var-get organization-initialized)) err-already-initialized)
    (asserts! (> initial-budget u0) err-invalid-amount)
    (var-set organization-initialized true)
    (var-set organization-name org-name)
    (var-set total-budget initial-budget)
    (var-set remaining-budget initial-budget)
    (map-set admins contract-owner true)
    (ok true)
  )
)

;; Admin management
(define-public (add-admin (new-admin principal))
  (begin
    (try! (check-initialized))
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (map-set admins new-admin true)
    (ok true)
  )
)

(define-public (remove-admin (admin principal))
  (begin
    (try! (check-initialized))
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (asserts! (not (is-eq admin contract-owner)) err-owner-only)
    (map-delete admins admin)
    (ok true)
  )
)

;; Budget management
(define-public (add-budget (additional-amount uint))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (asserts! (> additional-amount u0) err-invalid-amount)
    (var-set total-budget (+ (var-get total-budget) additional-amount))
    (var-set remaining-budget (+ (var-get remaining-budget) additional-amount))
    (ok true)
  )
)

(define-public (update-payment-cycle (new-cycle uint))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (asserts! (and (>= new-cycle u7) (<= new-cycle u90)) err-invalid-cycle)
    (var-set payment-cycle new-cycle)
    (ok true)
  )
)

(define-public (set-minimum-balance-threshold (threshold uint))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (var-set minimum-balance-threshold threshold)
    (ok true)
  )
)

;; Staff member registration
(define-public (register-staff-member 
  (member principal) 
  (name (string-ascii 50)) 
  (role uint) 
  (compensation uint)
  (frequency uint))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (asserts! (is-none (map-get? staff-members member)) err-member-exists)
    (asserts! (> compensation u0) err-invalid-amount)
    (asserts! (or (is-eq role role-staff) 
                  (is-eq role role-volunteer) 
                  (is-eq role role-contractor)
                  (is-eq role role-executive)) err-invalid-role)
    (let
      (
        (new-member-id (+ (var-get member-count) u1))
      )
      (map-set staff-members
        member
        {
          member-id: new-member-id,
          name: name,
          role: role,
          compensation-amount: compensation,
          join-block: stacks-block-height,
          last-payment-block: u0,
          total-received: u0,
          is-active: true,
          payment-frequency: frequency
        }
      )
      (map-set member-id-to-principal new-member-id member)
      (var-set member-count new-member-id)
      (var-set active-staff-count (+ (var-get active-staff-count) u1))
      (var-set total-payroll-obligation (+ (var-get total-payroll-obligation) compensation))
      (ok new-member-id)
    )
  )
)

(define-public (update-member-compensation (member principal) (new-compensation uint))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (asserts! (> new-compensation u0) err-invalid-amount)
    (match (map-get? staff-members member)
      member-data
      (let
        (
          (old-compensation (get compensation-amount member-data))
        )
        (map-set staff-members
          member
          (merge member-data { compensation-amount: new-compensation })
        )
        (var-set total-payroll-obligation 
          (+ (- (var-get total-payroll-obligation) old-compensation) new-compensation))
        (ok true)
      )
      err-member-not-found
    )
  )
)

(define-public (deactivate-member (member principal))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (match (map-get? staff-members member)
      member-data
      (begin
        (asserts! (get is-active member-data) err-member-inactive)
        (map-set staff-members
          member
          (merge member-data { is-active: false })
        )
        (var-set active-staff-count (- (var-get active-staff-count) u1))
        (var-set total-payroll-obligation 
          (- (var-get total-payroll-obligation) (get compensation-amount member-data)))
        (ok true)
      )
      err-member-not-found
    )
  )
)

(define-public (reactivate-member (member principal))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (match (map-get? staff-members member)
      member-data
      (begin
        (asserts! (not (get is-active member-data)) err-member-exists)
        (map-set staff-members
          member
          (merge member-data { is-active: true })
        )
        (var-set active-staff-count (+ (var-get active-staff-count) u1))
        (var-set total-payroll-obligation 
          (+ (var-get total-payroll-obligation) (get compensation-amount member-data)))
        (ok true)
      )
      err-member-not-found
    )
  )
)

;; Payment processing
(define-public (process-salary-payment (member principal) (memo (string-ascii 100)))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (match (map-get? staff-members member)
      member-data
      (let
        (
          (payment-amount (get compensation-amount member-data))
        )
        (asserts! (get is-active member-data) err-member-inactive)
        (asserts! (validate-payment-amount payment-amount) err-insufficient-budget)
        (try! (update-budget-tracking payment-amount))
        (try! (update-member-payment-info member payment-amount))
        (try! (record-payment member payment-amount payment-salary memo))
        (ok payment-amount)
      )
      err-member-not-found
    )
  )
)

(define-public (issue-bonus (member principal) (bonus-amount uint) (memo (string-ascii 100)))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (asserts! (is-some (map-get? staff-members member)) err-member-not-found)
    (asserts! (validate-payment-amount bonus-amount) err-insufficient-budget)
    (try! (update-budget-tracking bonus-amount))
    (try! (update-member-payment-info member bonus-amount))
    (try! (record-payment member bonus-amount payment-bonus memo))
    (ok bonus-amount)
  )
)

(define-public (reimburse-expense (member principal) (expense-amount uint) (memo (string-ascii 100)))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (asserts! (is-some (map-get? staff-members member)) err-member-not-found)
    (asserts! (validate-payment-amount expense-amount) err-insufficient-budget)
    (try! (update-budget-tracking expense-amount))
    (try! (update-member-payment-info member expense-amount))
    (try! (record-payment member expense-amount payment-reimbursement memo))
    (ok expense-amount)
  )
)

(define-public (process-stipend-payment (member principal) (stipend-amount uint) (memo (string-ascii 100)))
  (begin
    (try! (check-initialized))
    (try! (check-admin))
    (asserts! (is-some (map-get? staff-members member)) err-member-not-found)
    (asserts! (validate-payment-amount stipend-amount) err-insufficient-budget)
    (try! (update-budget-tracking stipend-amount))
    (try! (update-member-payment-info member stipend-amount))
    (try! (record-payment member stipend-amount payment-stipend memo))
    (ok stipend-amount)
  )
)

;; Read-only functions

(define-read-only (get-organization-info)
  {
    initialized: (var-get organization-initialized),
    name: (var-get organization-name),
    total-budget: (var-get total-budget),
    remaining-budget: (var-get remaining-budget),
    total-disbursed: (var-get total-disbursed),
    payment-cycle: (var-get payment-cycle),
    member-count: (var-get member-count),
    active-staff-count: (var-get active-staff-count),
    total-payroll-obligation: (var-get total-payroll-obligation)
  }
)

(define-read-only (get-staff-member (member principal))
  (map-get? staff-members member)
)

(define-read-only (get-member-by-id (member-id uint))
  (match (map-get? member-id-to-principal member-id)
    member-principal
    (map-get? staff-members member-principal)
    none
  )
)

(define-read-only (get-payment-record (payment-id uint))
  (map-get? payment-records payment-id)
)

(define-read-only (get-member-payment-count (member principal))
  (default-to u0 (map-get? member-payment-count member))
)

(define-read-only (is-member-active (member principal))
  (match (map-get? staff-members member)
    member-data
    (get is-active member-data)
    false
  )
)

(define-read-only (check-is-admin (user principal))
  (is-admin user)
)

(define-read-only (get-budget-status)
  {
    total-budget: (var-get total-budget),
    remaining-budget: (var-get remaining-budget),
    total-disbursed: (var-get total-disbursed),
    utilization-percentage: (if (> (var-get total-budget) u0)
      (/ (* (var-get total-disbursed) u100) (var-get total-budget))
      u0
    )
  }
)

(define-read-only (get-total-payments)
  (var-get payment-count)
)

(define-read-only (can-process-payment (amount uint))
  (and 
    (> amount u0)
    (<= amount (var-get remaining-budget))
    (>= (- (var-get remaining-budget) amount) (var-get minimum-balance-threshold))
  )
)

(define-read-only (get-member-details-extended (member principal))
  (match (map-get? staff-members member)
    member-data
    (some {
      member-info: member-data,
      payment-count: (default-to u0 (map-get? member-payment-count member)),
      blocks-since-last-payment: (if (> (get last-payment-block member-data) u0)
        (- stacks-block-height (get last-payment-block member-data))
        u0
      )
    })
    none
  )
)

;; title: payroll-manager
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

