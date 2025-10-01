# 💼 On-Chain Employee Contract Manager

A comprehensive Clarity smart contract for managing employee contracts on the Stacks blockchain. Define roles, salaries, start dates, bonuses, and termination terms with complete on-chain transparency.

## 🚀 Features

- **Employee Management**: Hire, terminate, and update employee information
- **Salary Processing**: Automated salary payments with block-based timing
- **Bonus System**: Flexible bonus allocation and distribution
- **Contract Funding**: Secure funding mechanism for payroll
- **Tenure Tracking**: Calculate employee tenure automatically
- **Company Information**: Store and manage company metadata

## 📋 Contract Functions

### 👔 Employee Management

#### `hire-employee`
```clarity
(hire-employee employee-principal role salary bonus)
```
Hire a new employee with defined role, salary, and bonus structure.

#### `terminate-employee`
```clarity
(terminate-employee employee-principal)
```
Terminate an active employee contract.

#### `update-salary`
```clarity
(update-salary employee-principal new-salary)
```
Update an employee's salary amount.

#### `update-bonus`
```clarity
(update-bonus employee-principal new-bonus)
```
Update an employee's bonus amount.

### 💰 Payment Functions

#### `fund-contract`
```clarity
(fund-contract amount)
```
Fund the contract with STX for payroll processing.

#### `pay-salary`
```clarity
(pay-salary employee-principal)
```
Process salary payment (minimum 144 blocks between payments).

#### `pay-bonus`
```clarity
(pay-bonus employee-principal)
```
Distribute bonus payment to employee.

### 🏢 Company Functions

#### `set-company-info`
```clarity
(set-company-info key value)
```
Store company information and metadata.

### 📊 Read-Only Functions

#### `get-employee-info`
```clarity
(get-employee-info employee-principal)
```
Retrieve complete employee information.

#### `get-company-info`
```clarity
(get-company-info key)
```
Get stored company information.

#### `get-contract-balance`
```clarity
(get-contract-balance)
```
Check current contract STX balance.

#### `calculate-tenure`
```clarity
(calculate-tenure employee-principal)
```
Calculate employee tenure in blocks.

## 🛠️ Usage Example

```clarity
;; Set company information
(contract-call? .contract set-company-info "name" "Tech Corp Inc")

;; Hire an employee
(contract-call? .contract hire-employee 'SP1ABC... "Software Engineer" u100000 u10000)

;; Fund the contract
(contract-call? .contract fund-contract u1000000)

;; Pay employee salary
(contract-call? .contract pay-salary 'SP1ABC...)

;; Update employee salary
(contract-call? .contract update-salary 'SP1ABC... u120000)

;; Terminate employee
(contract-call? .contract terminate-employee 'SP1ABC...)
```

## 🔒 Security Features

- **Owner-only functions**: Critical operations restricted to contract owner
- **Input validation**: Comprehensive parameter checking
- **Balance verification**: Ensures sufficient funds before payments
- **Active status checks**: Prevents operations on terminated employees

## 📈 Deployment

1. Deploy using Clarinet:
```bash
clarinet deploy
```

2. Initialize company information:
```bash
clarinet console
> (contract-call? .contract set-company-info "name" "Your Company")
```

3. Fund the contract:
```bash
> (contract-call? .contract fund-contract u1000000)
```

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📝 Error Codes

- `u100`: Unauthorized access
- `u101`: Employee already exists
- `u102`: Employee not found
- `u103`: Invalid amount
- `u104`: Employee not active
- `u105`: Insufficient contract balance

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is open source and available under the MIT License.
