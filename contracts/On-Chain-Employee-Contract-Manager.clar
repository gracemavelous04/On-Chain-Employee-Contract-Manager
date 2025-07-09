(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_EMPLOYEE_EXISTS (err u101))
(define-constant ERR_EMPLOYEE_NOT_FOUND (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_NOT_ACTIVE (err u104))
(define-constant ERR_INSUFFICIENT_BALANCE (err u105))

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
