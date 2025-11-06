(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_EMPLOYEE_EXISTS (err u101))
(define-constant ERR_EMPLOYEE_NOT_FOUND (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_NOT_ACTIVE (err u104))
(define-constant ERR_INSUFFICIENT_BALANCE (err u105))

(define-constant ERR_INVALID_SCORE (err u106))
(define-constant ERR_NO_REVIEWS (err u107))

(define-constant ERR_ALREADY_LOGGED_TODAY (err u108))
(define-constant ERR_INVALID_HOURS (err u109))
(define-constant ERR_NO_TIMESHEET_ENTRY (err u110))

(define-constant ERR_INVALID_DAYS (err u111))
(define-constant ERR_INSUFFICIENT_PTO (err u112))
(define-constant ERR_LEAVE_REQUEST_NOT_FOUND (err u113))

(define-constant ERR_INVALID_SKILL_LEVEL (err u114))
(define-constant ERR_CERT_NOT_FOUND (err u115))

(define-data-var certification-counter uint u0)

(define-data-var leave-counter uint u0)

(define-data-var timesheet-counter uint u0)

(define-data-var review-counter uint u0)

(define-data-var contract-balance uint u0)

(define-map employees
  { employee: principal }
  {
    role: (string-ascii 50),
    salary: uint,
    start-block: uint,
    bonus: uint,
    is-active: bool,
    termination-block: (optional uint),
    last-payment-block: uint
  }
)

(define-map company-info
  { key: (string-ascii 20) }
  { value: (string-ascii 100) }
)

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (employee-exists (employee principal))
  (is-some (map-get? employees { employee: employee }))
)

(define-private (is-employee-active (employee principal))
  (match (map-get? employees { employee: employee })
    employee-data (get is-active employee-data)
    false
  )
)

(define-public (set-company-info (key (string-ascii 20)) (value (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (ok (map-set company-info { key: key } { value: value }))
  )
)

(define-public (hire-employee 
  (employee principal)
  (role (string-ascii 50))
  (salary uint)
  (bonus uint)
)
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (not (employee-exists employee)) ERR_EMPLOYEE_EXISTS)
    (asserts! (> salary u0) ERR_INVALID_AMOUNT)
    (ok (map-set employees
      { employee: employee }
      {
        role: role,
        salary: salary,
        start-block: stacks-block-height,
        bonus: bonus,
        is-active: true,
        termination-block: none,
        last-payment-block: stacks-block-height
      }
    ))
  )
)

(define-public (terminate-employee (employee principal))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (employee-exists employee) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (is-employee-active employee) ERR_NOT_ACTIVE)
    (ok (map-set employees
      { employee: employee }
      (merge 
        (unwrap-panic (map-get? employees { employee: employee }))
        { is-active: false, termination-block: (some stacks-block-height) }
      )
    ))
  )
)

(define-public (update-salary (employee principal) (new-salary uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (employee-exists employee) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (is-employee-active employee) ERR_NOT_ACTIVE)
    (asserts! (> new-salary u0) ERR_INVALID_AMOUNT)
    (ok (map-set employees
      { employee: employee }
      (merge 
        (unwrap-panic (map-get? employees { employee: employee }))
        { salary: new-salary }
      )
    ))
  )
)

(define-public (update-bonus (employee principal) (new-bonus uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (employee-exists employee) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (is-employee-active employee) ERR_NOT_ACTIVE)
    (ok (map-set employees
      { employee: employee }
      (merge 
        (unwrap-panic (map-get? employees { employee: employee }))
        { bonus: new-bonus }
      )
    ))
  )
)

(define-public (fund-contract (amount uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok true)
  )
)

(define-public (pay-salary (employee principal))
  (let (
    (employee-data (unwrap! (map-get? employees { employee: employee }) ERR_EMPLOYEE_NOT_FOUND))
    (salary (get salary employee-data))
    (last-payment (get last-payment-block employee-data))
    (blocks-since-payment (- stacks-block-height last-payment))
  )
    (asserts! (is-employee-active employee) ERR_NOT_ACTIVE)
    (asserts! (>= blocks-since-payment u144) ERR_INVALID_AMOUNT)
    (asserts! (>= (var-get contract-balance) salary) ERR_INSUFFICIENT_BALANCE)
    (try! (as-contract (stx-transfer? salary tx-sender employee)))
    (var-set contract-balance (- (var-get contract-balance) salary))
    (ok (map-set employees
      { employee: employee }
      (merge employee-data { last-payment-block: stacks-block-height })
    ))
  )
)

(define-public (pay-bonus (employee principal))
  (let (
    (employee-data (unwrap! (map-get? employees { employee: employee }) ERR_EMPLOYEE_NOT_FOUND))
    (bonus (get bonus employee-data))
  )
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-employee-active employee) ERR_NOT_ACTIVE)
    (asserts! (> bonus u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (var-get contract-balance) bonus) ERR_INSUFFICIENT_BALANCE)
    (try! (as-contract (stx-transfer? bonus tx-sender employee)))
    (var-set contract-balance (- (var-get contract-balance) bonus))
    (ok true)
  )
)

(define-read-only (get-employee-info (employee principal))
  (map-get? employees { employee: employee })
)

(define-read-only (get-company-info (key (string-ascii 20)))
  (map-get? company-info { key: key })
)

(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

(define-read-only (get-contract-owner)
  CONTRACT_OWNER
)

(define-read-only (calculate-tenure (employee principal))
  (match (map-get? employees { employee: employee })
    employee-data 
    (let (
      (start-block (get start-block employee-data))
      (end-block (match (get termination-block employee-data)
        term-block term-block
        stacks-block-height
      ))
    )
      (some (- end-block start-block))
    )
    none
  )
)

(define-map performance-reviews
  { review-id: uint }
  {
    employee: principal,
    reviewer: principal,
    score: uint,
    period: (string-ascii 20),
    review-block: uint,
    notes: (string-ascii 200)
  }
)

(define-map employee-review-history
  { employee: principal }
  { review-ids: (list 50 uint) }
)

(define-public (record-performance-review
  (employee principal)
  (score uint)
  (period (string-ascii 20))
  (notes (string-ascii 200))
)
  (let (
    (review-id (+ (var-get review-counter) u1))
    (current-history (default-to { review-ids: (list) } 
      (map-get? employee-review-history { employee: employee })))
    (updated-ids (unwrap! (as-max-len? 
      (append (get review-ids current-history) review-id) u50) ERR_NO_REVIEWS))
  )
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (employee-exists employee) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (is-employee-active employee) ERR_NOT_ACTIVE)
    (asserts! (and (>= score u1) (<= score u10)) ERR_INVALID_SCORE)
    (map-set performance-reviews
      { review-id: review-id }
      {
        employee: employee,
        reviewer: tx-sender,
        score: score,
        period: period,
        review-block: stacks-block-height,
        notes: notes
      }
    )
    (map-set employee-review-history
      { employee: employee }
      { review-ids: updated-ids }
    )
    (var-set review-counter review-id)
    (ok review-id)
  )
)

(define-read-only (get-performance-review (review-id uint))
  (map-get? performance-reviews { review-id: review-id })
)

(define-read-only (get-employee-reviews (employee principal))
  (map-get? employee-review-history { employee: employee })
)

(define-read-only (calculate-average-score (employee principal))
  (match (map-get? employee-review-history { employee: employee })
    history-data
    (let (
      (review-ids (get review-ids history-data))
      (total-reviews (len review-ids))
    )
      (if (> total-reviews u0)
        (some (/ (fold calculate-score-sum review-ids u0) total-reviews))
        none
      )
    )
    none
  )
)

(define-private (calculate-score-sum (review-id uint) (acc uint))
  (match (map-get? performance-reviews { review-id: review-id })
    review-data (+ acc (get score review-data))
    acc
  )
)


(define-map daily-timesheets
  { timesheet-id: uint }
  {
    employee: principal,
    work-date: uint,
    hours-worked: uint,
    overtime-hours: uint,
    logged-block: uint,
    notes: (string-ascii 100)
  }
)

(define-map employee-timesheet-history
  { employee: principal }
  { timesheet-ids: (list 200 uint) }
)

(define-map daily-work-tracker
  { employee: principal, work-date: uint }
  { timesheet-id: uint }
)

(define-public (log-daily-hours
  (work-date uint)
  (hours-worked uint)
  (overtime-hours uint)
  (notes (string-ascii 100))
)
  (let (
    (timesheet-id (+ (var-get timesheet-counter) u1))
    (current-history (default-to { timesheet-ids: (list) }
      (map-get? employee-timesheet-history { employee: tx-sender })))
    (updated-ids (unwrap! (as-max-len?
      (append (get timesheet-ids current-history) timesheet-id) u200) ERR_NO_TIMESHEET_ENTRY))
  )
    (asserts! (employee-exists tx-sender) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (is-employee-active tx-sender) ERR_NOT_ACTIVE)
    (asserts! (and (>= hours-worked u1) (<= hours-worked u24)) ERR_INVALID_HOURS)
    (asserts! (<= overtime-hours u12) ERR_INVALID_HOURS)
    (asserts! (is-none (map-get? daily-work-tracker { employee: tx-sender, work-date: work-date })) ERR_ALREADY_LOGGED_TODAY)
    (map-set daily-timesheets
      { timesheet-id: timesheet-id }
      {
        employee: tx-sender,
        work-date: work-date,
        hours-worked: hours-worked,
        overtime-hours: overtime-hours,
        logged-block: stacks-block-height,
        notes: notes
      }
    )
    (map-set employee-timesheet-history
      { employee: tx-sender }
      { timesheet-ids: updated-ids }
    )
    (map-set daily-work-tracker
      { employee: tx-sender, work-date: work-date }
      { timesheet-id: timesheet-id }
    )
    (var-set timesheet-counter timesheet-id)
    (ok timesheet-id)
  )
)

(define-read-only (get-timesheet-entry (timesheet-id uint))
  (map-get? daily-timesheets { timesheet-id: timesheet-id })
)

(define-read-only (get-employee-timesheets (employee principal))
  (map-get? employee-timesheet-history { employee: employee })
)

(define-read-only (get-daily-work-entry (employee principal) (work-date uint))
  (match (map-get? daily-work-tracker { employee: employee, work-date: work-date })
    tracker-data (get-timesheet-entry (get timesheet-id tracker-data))
    none
  )
)

(define-map employee-pto-balance
  { employee: principal }
  { 
    accrued-days: uint,
    used-days: uint,
    annual-allowance: uint
  }
)

(define-map leave-requests
  { request-id: uint }
  {
    employee: principal,
    start-date: uint,
    end-date: uint,
    days-requested: uint,
    status: (string-ascii 10),
    request-block: uint,
    approved-by: (optional principal),
    approval-block: (optional uint)
  }
)

(define-map employee-leave-history
  { employee: principal }
  { request-ids: (list 100 uint) }
)

(define-private (calculate-accrued-pto (employee principal))
  (match (get-employee-info employee)
    emp-data
    (let ((tenure-blocks (default-to u0 (calculate-tenure employee))))
      (/ (* tenure-blocks u20) u52560))
    u0
  )
)

(define-public (initialize-pto (employee principal) (annual-allowance uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (employee-exists employee) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (and (> annual-allowance u0) (<= annual-allowance u365)) ERR_INVALID_DAYS)
    (ok (map-set employee-pto-balance
      { employee: employee }
      { accrued-days: annual-allowance, used-days: u0, annual-allowance: annual-allowance }
    ))
  )
)

(define-public (request-leave (start-date uint) (end-date uint) (days-requested uint))
  (let (
    (request-id (+ (var-get leave-counter) u1))
    (pto-data (unwrap! (map-get? employee-pto-balance { employee: tx-sender }) ERR_EMPLOYEE_NOT_FOUND))
    (available-days (- (get accrued-days pto-data) (get used-days pto-data)))
    (current-history (default-to { request-ids: (list) }
      (map-get? employee-leave-history { employee: tx-sender })))
    (updated-ids (unwrap! (as-max-len? (append (get request-ids current-history) request-id) u100) ERR_INVALID_DAYS))
  )
    (asserts! (employee-exists tx-sender) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (is-employee-active tx-sender) ERR_NOT_ACTIVE)
    (asserts! (and (> days-requested u0) (<= days-requested u90)) ERR_INVALID_DAYS)
    (asserts! (>= available-days days-requested) ERR_INSUFFICIENT_PTO)
    (asserts! (< start-date end-date) ERR_INVALID_DAYS)
    (map-set leave-requests { request-id: request-id }
      { employee: tx-sender, start-date: start-date, end-date: end-date,
        days-requested: days-requested, status: "pending", request-block: stacks-block-height,
        approved-by: none, approval-block: none })
    (map-set employee-leave-history { employee: tx-sender } { request-ids: updated-ids })
    (var-set leave-counter request-id)
    (ok request-id)
  )
)

(define-public (approve-leave (request-id uint))
  (let ((leave-data (unwrap! (map-get? leave-requests { request-id: request-id }) ERR_LEAVE_REQUEST_NOT_FOUND))
        (employee (get employee leave-data))
        (days (get days-requested leave-data))
        (pto-data (unwrap! (map-get? employee-pto-balance { employee: employee }) ERR_EMPLOYEE_NOT_FOUND)))
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status leave-data) "pending") ERR_NOT_ACTIVE)
    (map-set leave-requests { request-id: request-id }
      (merge leave-data { status: "approved", approved-by: (some tx-sender),
        approval-block: (some stacks-block-height) }))
    (ok (map-set employee-pto-balance { employee: employee }
      (merge pto-data { used-days: (+ (get used-days pto-data) days) })))
  )
)

(define-public (deny-leave (request-id uint))
  (let ((leave-data (unwrap! (map-get? leave-requests { request-id: request-id }) ERR_LEAVE_REQUEST_NOT_FOUND)))
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status leave-data) "pending") ERR_NOT_ACTIVE)
    (ok (map-set leave-requests { request-id: request-id }
      (merge leave-data { status: "denied", approved-by: (some tx-sender),
        approval-block: (some stacks-block-height) })))
  )
)

(define-read-only (get-pto-balance (employee principal))
  (map-get? employee-pto-balance { employee: employee })
)

(define-read-only (get-leave-request (request-id uint))
  (map-get? leave-requests { request-id: request-id })
)

(define-read-only (get-employee-leave-history (employee principal))
  (map-get? employee-leave-history { employee: employee })
)

(define-map employee-certifications
  { cert-id: uint }
  {
    employee: principal,
    skill-name: (string-ascii 50),
    certification-type: (string-ascii 30),
    skill-level: uint,
    issuer: principal,
    expiry-block: (optional uint),
    issued-block: uint,
    verification-url: (string-ascii 100)
  }
)

(define-map employee-cert-history
  { employee: principal }
  { cert-ids: (list 100 uint) }
)

(define-map skill-endorsements
  { employee: principal, skill-name: (string-ascii 50) }
  { endorsement-count: uint, endorsers: (list 20 principal) }
)

(define-public (record-certification
  (employee principal)
  (skill-name (string-ascii 50))
  (certification-type (string-ascii 30))
  (skill-level uint)
  (expiry-block (optional uint))
  (verification-url (string-ascii 100))
)
  (let (
    (cert-id (+ (var-get certification-counter) u1))
    (current-history (default-to { cert-ids: (list) }
      (map-get? employee-cert-history { employee: employee })))
    (updated-ids (unwrap! (as-max-len? (append (get cert-ids current-history) cert-id) u100) ERR_CERT_NOT_FOUND))
  )
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (employee-exists employee) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (and (>= skill-level u1) (<= skill-level u5)) ERR_INVALID_SKILL_LEVEL)
    (map-set employee-certifications { cert-id: cert-id }
      { employee: employee, skill-name: skill-name, certification-type: certification-type,
        skill-level: skill-level, issuer: tx-sender, expiry-block: expiry-block,
        issued-block: stacks-block-height, verification-url: verification-url })
    (map-set employee-cert-history { employee: employee } { cert-ids: updated-ids })
    (var-set certification-counter cert-id)
    (ok cert-id)
  )
)

(define-public (endorse-skill (employee principal) (skill-name (string-ascii 50)))
  (let (
    (endorsement-data (default-to { endorsement-count: u0, endorsers: (list) }
      (map-get? skill-endorsements { employee: employee, skill-name: skill-name })))
    (updated-endorsers (unwrap! (as-max-len? 
      (append (get endorsers endorsement-data) tx-sender) u20) ERR_INVALID_SKILL_LEVEL))
  )
    (asserts! (employee-exists employee) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (is-employee-active employee) ERR_NOT_ACTIVE)
    (ok (map-set skill-endorsements { employee: employee, skill-name: skill-name }
      { endorsement-count: (+ (get endorsement-count endorsement-data) u1), endorsers: updated-endorsers }))
  )
)

(define-read-only (get-certification (cert-id uint))
  (map-get? employee-certifications { cert-id: cert-id })
)

(define-read-only (get-employee-certifications (employee principal))
  (map-get? employee-cert-history { employee: employee })
)

(define-read-only (get-skill-endorsements (employee principal) (skill-name (string-ascii 50)))
  (map-get? skill-endorsements { employee: employee, skill-name: skill-name })
)