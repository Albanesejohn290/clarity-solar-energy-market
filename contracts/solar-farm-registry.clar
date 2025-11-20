;; Solar Farm Registry
;; Independent registry of solar farms and operators.
;; No cross-contract calls or trait usage.

(define-constant ERR-NOT-OWNER u200)
(define-constant ERR-FARM-EXISTS u201)
(define-constant ERR-FARM-NOT-FOUND u202)
(define-constant ERR-NOT-OPERATOR u203)

(define-data-var contract-owner principal tx-sender)

;; farm keyed by operator principal
(define-map farms
  { operator: principal }
  { name: (buff 64), location: (buff 64), capacity-kw: uint, active: bool, meta-hash: (optional (buff 32)) })

(define-read-only (get-owner)
  (ok (var-get contract-owner)))

(define-private (assert-owner (p principal))
  (if (is-eq p (var-get contract-owner)) (ok true) (err ERR-NOT-OWNER)))

(define-read-only (get-farm (op principal))
  (ok (map-get? farms { operator: op })))

(define-read-only (is-active (op principal))
  (let ((f (map-get? farms { operator: op })))
    (ok (if (is-some f) (get active (unwrap-panic f)) false))))

(define-public (transfer-ownership (new-owner principal))
  (match (assert-owner tx-sender)
    okv (begin (var-set contract-owner new-owner) (ok new-owner))
    errv (err errv)))

(define-public (register-farm (name (buff 64)) (location (buff 64)) (capacity-kw uint) (meta (optional (buff 32))))
  (begin
    (if (is-some (map-get? farms { operator: tx-sender })) (err ERR-FARM-EXISTS)
      (begin
        (map-insert farms { operator: tx-sender }
          { name: name, location: location, capacity-kw: capacity-kw, active: true, meta-hash: meta })
        (ok true)))))

(define-public (update-farm (name (optional (buff 64))) (location (optional (buff 64))) (capacity-kw (optional uint)) (meta (optional (buff 32))))
  (let ((old (map-get? farms { operator: tx-sender })))
    (if (is-none old) (err ERR-FARM-NOT-FOUND)
      (let ((oldval (unwrap-panic old)))
        (map-set farms { operator: tx-sender }
          { name: (default-to (get name oldval) name),
            location: (default-to (get location oldval) location),
            capacity-kw: (default-to (get capacity-kw oldval) capacity-kw),
            active: (get active oldval),
            meta-hash: (if (is-some meta) meta (get meta-hash oldval)) })
        (ok true)))))

(define-public (set-active (flag bool))
  (let ((old (map-get? farms { operator: tx-sender })))
    (if (is-none old) (err ERR-FARM-NOT-FOUND)
      (let ((oldval (unwrap-panic old)))
        (map-set farms { operator: tx-sender }
          { name: (get name oldval), location: (get location oldval), capacity-kw: (get capacity-kw oldval), active: flag, meta-hash: (get meta-hash oldval) })
        (ok flag)))))

(define-read-only (farm-summary (op principal))
  (let ((f (map-get? farms { operator: op })))
    (if (is-none f) (err ERR-FARM-NOT-FOUND)
      (let ((farm (unwrap-panic f)))
        (ok { operator: op,
               name: (get name farm),
               capacity-kw: (get capacity-kw farm),
               active: (get active farm) })))))

