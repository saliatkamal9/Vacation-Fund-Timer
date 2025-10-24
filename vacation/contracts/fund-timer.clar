;; Vacation Fund Timer - Smart Contract
;; Allows users to save funds for vacation with time-based withdrawals

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-VACATION-NOT-READY (err u403))
(define-constant ERR-FUND-NOT-FOUND (err u404))
(define-constant ERR-INVALID-DATE (err u405))
(define-constant MIN-CONTRIBUTION u1)
(define-constant MAX-UINT u340282366920938463463374607431768211455)

;; Data Structures
(define-map vacation-funds
  { user: principal }
  {
    balance: uint,
    target-amount: uint,
    vacation-date: uint,
    created-at: uint,
    last-contribution: uint,
    withdrawal-count: uint
  }
)

(define-map contribution-history
  { user: principal, index: uint }
  { amount: uint, timestamp: uint }
)

(define-map user-contribution-count
  { user: principal }
  { count: uint }
)

;; Read-only functions

;; Get fund details for a user
(define-read-only (get-fund-details (user principal))
  (map-get? vacation-funds { user: user })
)

;; Get remaining time until vacation (in blocks)
(define-read-only (get-time-remaining (user principal))
  (match (map-get? vacation-funds { user: user })
    fund (if (>= (get vacation-date fund) block-height)
      (ok (- (get vacation-date fund) block-height))
      (ok u0)
    )
    (err ERR-FUND-NOT-FOUND)
  )
)

;; Get progress percentage
(define-read-only (get-progress (user principal))
  (match (map-get? vacation-funds { user: user })
    fund (let ((target (get target-amount fund))
               (current (get balance fund)))
      (if (> target u0)
        (ok (/ (* current u100) target))
        (err ERR-INVALID-AMOUNT)
      )
    )
    (err ERR-FUND-NOT-FOUND)
  )
)

;; Get contribution history count
(define-read-only (get-contribution-count (user principal))
  (match (map-get? user-contribution-count { user: user })
    count (ok (get count count))
    (ok u0)
  )
)

;; Get specific contribution
(define-read-only (get-contribution (user principal) (index uint))
  (map-get? contribution-history { user: user, index: index })
)

;; Public functions

;; Create or update vacation fund
(define-public (create-fund (target-amount uint) (vacation-date uint))
  (let ((current-block block-height))
    (if (< vacation-date current-block)
      ERR-INVALID-DATE
      (if (< target-amount MIN-CONTRIBUTION)
        ERR-INVALID-AMOUNT
        (begin
          (map-set vacation-funds
            { user: tx-sender }
            {
              balance: u0,
              target-amount: target-amount,
              vacation-date: vacation-date,
              created-at: current-block,
              last-contribution: u0,
              withdrawal-count: u0
            }
          )
          (ok true)
        )
      )
    )
  )
)

;; Contribute to vacation fund
(define-public (contribute (amount uint))
  (if (< amount MIN-CONTRIBUTION)
    ERR-INVALID-AMOUNT
    (match (map-get? vacation-funds { user: tx-sender })
      fund (let ((new-balance (+ (get balance fund) amount))
                 (count (default-to u0 (get count (map-get? user-contribution-count { user: tx-sender })))))
        (if (> new-balance MAX-UINT)
          ERR-INVALID-AMOUNT
          (begin
            (map-set vacation-funds
              { user: tx-sender }
              (merge fund {
                balance: new-balance,
                last-contribution: block-height
              })
            )
            (map-set contribution-history
              { user: tx-sender, index: count }
              { amount: amount, timestamp: block-height }
            )
            (map-set user-contribution-count
              { user: tx-sender }
              { count: (+ count u1) }
            )
            (ok new-balance)
          )
        )
      )
      ERR-FUND-NOT-FOUND
    )
  )
)

;; Withdraw funds after vacation date
(define-public (withdraw (amount uint))
  (if (< amount MIN-CONTRIBUTION)
    ERR-INVALID-AMOUNT
    (match (map-get? vacation-funds { user: tx-sender })
      fund (if (< block-height (get vacation-date fund))
        ERR-VACATION-NOT-READY
        (let ((current-balance (get balance fund)))
          (if (> amount current-balance)
            ERR-INSUFFICIENT-FUNDS
            (begin
              (map-set vacation-funds
                { user: tx-sender }
                (merge fund {
                  balance: (- current-balance amount),
                  withdrawal-count: (+ (get withdrawal-count fund) u1)
                })
              )
              (ok amount)
            )
          )
        )
      )
      ERR-FUND-NOT-FOUND
    )
  )
)

;; Withdraw all funds after vacation date
(define-public (withdraw-all)
  (match (map-get? vacation-funds { user: tx-sender })
    fund (if (< block-height (get vacation-date fund))
      ERR-VACATION-NOT-READY
      (let ((amount (get balance fund)))
        (if (is-eq amount u0)
          ERR-INSUFFICIENT-FUNDS
          (begin
            (map-set vacation-funds
              { user: tx-sender }
              (merge fund {
                balance: u0,
                withdrawal-count: (+ (get withdrawal-count fund) u1)
              })
            )
            (ok amount)
          )
        )
      )
    )
    ERR-FUND-NOT-FOUND
  )
)

;; Update vacation date
(define-public (update-vacation-date (new-date uint))
  (if (< new-date block-height)
    ERR-INVALID-DATE
    (match (map-get? vacation-funds { user: tx-sender })
      fund (begin
        (map-set vacation-funds
          { user: tx-sender }
          (merge fund { vacation-date: new-date })
        )
        (ok true)
      )
      ERR-FUND-NOT-FOUND
    )
  )
)

;; Delete fund (only if balance is zero)
(define-public (delete-fund)
  (match (map-get? vacation-funds { user: tx-sender })
    fund (if (is-eq (get balance fund) u0)
      (begin
        (map-delete vacation-funds { user: tx-sender })
        (ok true)
      )
      ERR-INSUFFICIENT-FUNDS
    )
    ERR-FUND-NOT-FOUND
  )
)
