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