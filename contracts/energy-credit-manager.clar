;; Energy Credit Manager
;; A P2P renewable energy accounting contract without cross-contract calls
;; Features:
;; - Producer onboarding with deposits and adjustable slash-rate
;; - Cycle snapshots for subscriber power
;; - Producers pledge targets per cycle, record generation, and finalize (with slashing)
;; - Subscribers manage tiers and price-per-credit
;; - On-demand credit claim per cycle using global generation totals

(define-constant ERR-NOT-OWNER u100)
(define-constant ERR-ALREADY-PRODUCER u101)
(define-constant ERR-NOT-PRODUCER u102)
(define-constant ERR-PRODUCER-INACTIVE u103)
(define-constant ERR-INVALID-AMOUNT u104)
(define-constant ERR-CYCLE-NOT-LOCKED u105)
(define-constant ERR-ALREADY-FINALIZED u106)
(define-constant ERR-NO-SNAPSHOT u107)
(define-constant ERR-ALREADY-CLAIMED u108)
(define-constant ERR-NOT-SUBSCRIBER u109)
(define-constant ERR-ALREADY-SUBSCRIBED u110)
(define-constant ERR-NO-PLEDGE u111)
(define-constant ERR-WITHDRAW-EXCEEDS-DEPOSIT u112)
(define-constant ERR-ZERO-SNAPSHOT u113)

(define-constant MIN-DEPOSIT u1000000)

(define-data-var contract-owner principal tx-sender)
(define-data-var current-cycle uint u0)
(define-data-var total-subscribed-power uint u0)

;; producers: principal -> { deposit, slash-rate (in basis points), active }
(define-map producers
  { who: principal }
  { deposit: uint, slash-rate: uint, active: bool })

;; pledges: (producer, cycle) -> target
(define-map pledges
  { producer: principal, cycle: uint }
  { target: uint })

;; generation: (producer, cycle) -> { amount, finalized }
(define-map generation
  { producer: principal, cycle: uint }
  { amount: uint, finalized: bool })

;; cycle-info: cycle -> { snapshot-power, locked, generation-total }
(define-map cycle-info
  { cycle: uint }
  { snapshot-power: uint, locked: bool, generation-total: uint })

;; subscribers: principal -> { tier, price, active }
(define-map subscribers
  { who: principal }
  { tier: uint, price: uint, active: bool })

;; claimed: (who, cycle) -> { claimed, credits, bill }
(define-map claimed
  { who: principal, cycle: uint }
  { claimed: bool, credits: uint, bill: uint })

;; ------------------------------------------------------------
;; Helpers
;; ------------------------------------------------------------
(define-read-only (get-owner)
  (ok (var-get contract-owner)))

(define-private (assert-owner (p principal))
  (if (is-eq p (var-get contract-owner)) (ok true) (err ERR-NOT-OWNER)))

(define-read-only (get-current-cycle)
  (ok (var-get current-cycle)))

(define-read-only (get-total-power)
  (ok (var-get total-subscribed-power)))

(define-read-only (get-producer (p principal))
  (ok (map-get? producers { who: p })))

(define-read-only (get-subscriber (p principal))
  (ok (map-get? subscribers { who: p })))

(define-read-only (get-cycle (c uint))
  (ok (map-get? cycle-info { cycle: c })))

(define-read-only (get-generation (p principal) (c uint))
  (ok (default-to { amount: u0, finalized: false }
        (map-get? generation { producer: p, cycle: c }))))

(define-read-only (get-pledge (p principal) (c uint))
  (ok (default-to { target: u0 }
        (map-get? pledges { producer: p, cycle: c }))))

;; ------------------------------------------------------------
;; Admin controls
;; ------------------------------------------------------------
(define-public (set-owner (new-owner principal))
  (begin
    (match (assert-owner tx-sender)
      okv (begin (var-set contract-owner new-owner) (ok new-owner))
      errv (err errv))))

(define-public (next-cycle)
  (begin
    (match (assert-owner tx-sender)
      okv (let ((n (+ u1 (var-get current-cycle))))
            (var-set current-cycle n)
            (ok n))
      errv (err errv))))

(define-public (snapshot-cycle (c uint))
  (begin
    (match (assert-owner tx-sender)
      okv (let ((existing (map-get? cycle-info { cycle: c })))
            (if (is-some existing)
                (let ((ci (unwrap! existing (err u0))))
                  (if (get locked ci)
                      (ok c)
                      (begin
                        (map-set cycle-info { cycle: c }
                          { snapshot-power: (var-get total-subscribed-power), locked: true, generation-total: (get generation-total ci) })
                        (ok c))))
                (begin
                  (map-set cycle-info { cycle: c }
                    { snapshot-power: (var-get total-subscribed-power), locked: true, generation-total: u0 })
                  (ok c))))
      errv (err errv))))

;; ------------------------------------------------------------
;; Producer flows
;; ------------------------------------------------------------
(define-public (register-producer (slash-rate uint) (deposit uint))
  (begin
    (if (< deposit MIN-DEPOSIT) (err ERR-INVALID-AMOUNT)
      (if (is-some (map-get? producers { who: tx-sender })) (err ERR-ALREADY-PRODUCER)
        (let ((t (try! (stx-transfer? deposit tx-sender (as-contract tx-sender)))))
          (map-insert producers { who: tx-sender }
            { deposit: deposit, slash-rate: slash-rate, active: true })
          (ok true))))))

(define-read-only (is-active-producer (p principal))
  (let ((m (map-get? producers { who: p })))
    (if (is-some m)
        (get active (unwrap-panic m))
        false)))

(define-public (set-pledge (cycle uint) (target uint))
  (let ((p (map-get? producers { who: tx-sender })))
    (if (is-none p) (err ERR-NOT-PRODUCER)
      (if (not (get active (unwrap-panic p))) (err ERR-PRODUCER-INACTIVE)
        (begin
          (map-set pledges { producer: tx-sender, cycle: cycle } { target: target })
          (ok target))))))

(define-public (record-generation (cycle uint) (amount uint))
  (let ((ci (map-get? cycle-info { cycle: cycle })))
    (if (is-none ci) (err ERR-NO-SNAPSHOT)
      (if (not (get locked (unwrap-panic ci))) (err ERR-CYCLE-NOT-LOCKED)
        (let ((prod (map-get? producers { who: tx-sender })))
          (if (is-none prod) (err ERR-NOT-PRODUCER)
            (if (not (get active (unwrap-panic prod))) (err ERR-PRODUCER-INACTIVE)
              (let ((g (default-to { amount: u0, finalized: false }
                         (map-get? generation { producer: tx-sender, cycle: cycle }))))
                (if (get finalized g) (err ERR-ALREADY-FINALIZED)
                  (begin
                    (map-set generation { producer: tx-sender, cycle: cycle }
                      { amount: (+ (get amount g) amount), finalized: false })
                    (ok (+ (get amount g) amount))))))))))))

(define-public (finalize-generation (cycle uint))
  (let ((ci (map-get? cycle-info { cycle: cycle })))
    (if (is-none ci) (err ERR-NO-SNAPSHOT)
      (let ((prod (map-get? producers { who: tx-sender })))
        (if (is-none prod) (err ERR-NOT-PRODUCER)
          (if (not (get active (unwrap-panic prod))) (err ERR-PRODUCER-INACTIVE)
            (let ((g (default-to { amount: u0, finalized: false }
                       (map-get? generation { producer: tx-sender, cycle: cycle })))
                  (pledge (default-to { target: u0 }
                            (map-get? pledges { producer: tx-sender, cycle: cycle }))))
              (if (get finalized g) (err ERR-ALREADY-FINALIZED)
                (let ((amount (get amount g))
                      (target (get target pledge))
                      (sr (get slash-rate (unwrap-panic prod)))
                      (deposit (get deposit (unwrap-panic prod))))
                  (let ((missing (if (> target amount) (- target amount) u0))
                        (slash (/ (* missing sr) u10000)))
                    (let ((new-deposit (if (> deposit slash) (- deposit slash) u0))
                          (still-active (if (> deposit slash) true false)))
                      (map-set producers { who: tx-sender }
                        { deposit: new-deposit, slash-rate: sr, active: still-active })
                      (map-set generation { producer: tx-sender, cycle: cycle }
                        { amount: amount, finalized: true })
                      (let ((old (unwrap-panic ci)))
                        (map-set cycle-info { cycle: cycle }
                          { snapshot-power: (get snapshot-power old), locked: true, generation-total: (+ (get generation-total old) amount) })
                        (ok { slash: slash, remaining-deposit: new-deposit })))))))))))))

(define-public (withdraw-deposit (amount uint))
  (let ((prod (map-get? producers { who: tx-sender })))
    (if (is-none prod) (err ERR-NOT-PRODUCER)
      (let ((deposit (get deposit (unwrap-panic prod))))
        (if (> amount deposit) (err ERR-WITHDRAW-EXCEEDS-DEPOSIT)
          (let ((newd (- deposit amount)))
            (map-set producers { who: tx-sender }
              { deposit: newd, slash-rate: (get slash-rate (unwrap-panic prod)), active: (get active (unwrap-panic prod)) })
            (match (as-contract (stx-transfer? amount tx-sender contract-caller))
              x (ok newd)
              e (err ERR-INVALID-AMOUNT))))))))

;; ------------------------------------------------------------
;; Subscriber flows
;; ------------------------------------------------------------
(define-public (subscribe (tier uint) (price uint))
  (if (is-some (map-get? subscribers { who: tx-sender })) (err ERR-ALREADY-SUBSCRIBED)
    (begin
      (map-insert subscribers { who: tx-sender } { tier: tier, price: price, active: true })
      (var-set total-subscribed-power (+ (var-get total-subscribed-power) tier))
      (ok true))))

(define-public (update-subscription (new-tier uint) (new-price uint))
  (let ((old (map-get? subscribers { who: tx-sender })))
    (if (is-none old) (err ERR-NOT-SUBSCRIBER)
      (let ((oldval (unwrap-panic old)))
        (if (not (get active oldval)) (err ERR-NOT-SUBSCRIBER)
          (let ((old-tier (get tier oldval)))
            (map-set subscribers { who: tx-sender }
              { tier: new-tier, price: new-price, active: true })
            (if (> new-tier old-tier)
                (var-set total-subscribed-power (+ (var-get total-subscribed-power) (- new-tier old-tier)))
                (var-set total-subscribed-power (- (var-get total-subscribed-power) (- old-tier new-tier))))
            (ok new-tier)))))))

(define-public (cancel-subscription)
  (let ((old (map-get? subscribers { who: tx-sender })))
    (if (is-none old) (err ERR-NOT-SUBSCRIBER)
      (let ((oldval (unwrap-panic old))
            (tier (get tier oldval)))
        (if (get active oldval)
            (begin
              (map-set subscribers { who: tx-sender } { tier: tier, price: (get price oldval), active: false })
              (var-set total-subscribed-power (- (var-get total-subscribed-power) tier))
              (ok true))
            (err ERR-NOT-SUBSCRIBER))))))

(define-read-only (quote-credits (who principal) (cycle uint))
  (let ((sub (map-get? subscribers { who: who }))
        (ci (map-get? cycle-info { cycle: cycle })))
    (if (or (is-none sub) (is-none ci)) (ok { credits: u0, bill: u0 })
      (let ((tier (get tier (unwrap-panic sub)))
            (price (get price (unwrap-panic sub)))
            (snap (get snapshot-power (unwrap-panic ci)))
            (total (get generation-total (unwrap-panic ci))))
        (if (is-eq snap u0) (ok { credits: u0, bill: u0 })
          (let ((credits (/ (* tier total) snap))
                (bill (* price (/ (* tier total) snap))))
            (ok { credits: credits, bill: bill })))))))

(define-public (claim-credits (cycle uint))
  (let ((ci (map-get? cycle-info { cycle: cycle })))
    (if (is-none ci) (err ERR-NO-SNAPSHOT)
      (if (not (get locked (unwrap-panic ci))) (err ERR-CYCLE-NOT-LOCKED)
        (if (is-some (map-get? claimed { who: tx-sender, cycle: cycle }))
            (err ERR-ALREADY-CLAIMED)
            (let ((sub (map-get? subscribers { who: tx-sender })))
              (if (is-none sub) (err ERR-NOT-SUBSCRIBER)
                (let ((subval (unwrap-panic sub)))
                  (if (not (get active subval)) (err ERR-NOT-SUBSCRIBER)
                    (let ((tier (get tier subval))
                          (price (get price subval))
                          (snap (get snapshot-power (unwrap-panic ci)))
                          (total (get generation-total (unwrap-panic ci))))
                      (if (is-eq snap u0) (err ERR-ZERO-SNAPSHOT)
                        (let ((credits (/ (* tier total) snap))
                              (bill (* price (/ (* tier total) snap))))
                          (map-insert claimed { who: tx-sender, cycle: cycle }
                            { claimed: true, credits: credits, bill: bill })
                          (ok { credits: credits, bill: bill })))))))))))))

;; ------------------------------------------------------------
;; Views
;; ------------------------------------------------------------
(define-read-only (has-claimed (who principal) (cycle uint))
  (let ((c (map-get? claimed { who: who, cycle: cycle })))
    (ok (if (is-some c) (get claimed (unwrap-panic c)) false))))

(define-read-only (producer-deposit (who principal))
  (let ((p (map-get? producers { who: who })))
    (if (is-some p) (ok (get deposit (unwrap-panic p))) (ok u0))))

(define-read-only (cycle-totals (cycle uint))
  (let ((ci (map-get? cycle-info { cycle: cycle })))
    (if (is-some ci)
        (ok { snapshot-power: (get snapshot-power (unwrap-panic ci)),
               generation-total: (get generation-total (unwrap-panic ci)),
               locked: (get locked (unwrap-panic ci)) })
        (err ERR-NO-SNAPSHOT))))
