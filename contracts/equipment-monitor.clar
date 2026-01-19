
;; title: equipment-monitor
;; version: 1.0
;; summary: Agricultural Equipment Telematics Platform
;; description: Real-time monitoring of equipment health, usage metrics, and predictive maintenance

;; constants
(define-constant ERR-NOT-AUTHORIZED u100)
(define-constant ERR-DEVICE-NOT-FOUND u101)
(define-constant ERR-INVALID-METRIC u102)

;; data vars
(define-data-var device-counter uint u0)
(define-data-var total-active-devices uint u0)

;; data maps
(define-map equipment-registry
  { device-id: uint }
  { owner: principal,
    equipment-type: (string-ascii 50),
    serial-number: (string-ascii 100),
    registration-date: uint,
    status: (string-ascii 20)
  }
)

(define-map telemetry-readings
  { reading-id: uint }
  { device-id: uint,
    timestamp: uint,
    engine-hours: uint,
    fuel-level: uint,
    temperature: uint,
    operational-status: (string-ascii 20)
  }
)

(define-map maintenance-alerts
  { alert-id: uint }
  { device-id: uint,
    alert-type: (string-ascii 50),
    severity: uint,
    created-date: uint,
    resolved: bool
  }
)

;; public functions
(define-public (register-equipment (equipment-type (string-ascii 50)) (serial (string-ascii 100)))
  (let ((device-id (var-get device-counter)))
    (begin
      (map-set equipment-registry
        { device-id: device-id }
        { owner: tx-sender,
          equipment-type: equipment-type,
          serial-number: serial,
          registration-date: u0,
          status: "active"
        }
      )
      (var-set device-counter (+ device-id u1))
      (var-set total-active-devices (+ (var-get total-active-devices) u1))
      (ok device-id)
    )
  )
)

(define-public (record-telemetry (device-id uint) (hours uint) (fuel uint) (temp uint))
  (let ((device (map-get? equipment-registry { device-id: device-id }))
        (reading-id (var-get device-counter)))
    (if (is-some device)
      (begin
        (map-set telemetry-readings
          { reading-id: reading-id }
          { device-id: device-id,
            timestamp: u0,
            engine-hours: hours,
            fuel-level: fuel,
            temperature: temp,
            operational-status: "operational"
          }
        )
        (ok reading-id)
      )
      (err ERR-DEVICE-NOT-FOUND)
    )
  )
)

(define-public (create-maintenance-alert (device-id uint) (alert-type (string-ascii 50)) (severity uint))
  (let ((device (map-get? equipment-registry { device-id: device-id }))
        (alert-id (var-get device-counter)))
    (if (is-some device)
      (begin
        (map-set maintenance-alerts
          { alert-id: alert-id }
          { device-id: device-id,
            alert-type: alert-type,
            severity: severity,
            created-date: u0,
            resolved: false
          }
        )
        (ok alert-id)
      )
      (err ERR-DEVICE-NOT-FOUND)
    )
  )
)

(define-public (update-device-status (device-id uint) (new-status (string-ascii 20)))
  (let ((device (map-get? equipment-registry { device-id: device-id })))
    (if (is-some device)
      (let ((current (unwrap-panic device)))
        (begin
          (map-set equipment-registry
            { device-id: device-id }
            (merge current { status: new-status })
          )
          (ok true)
        )
      )
      (err ERR-DEVICE-NOT-FOUND)
    )
  )
)

;; read only functions
(define-read-only (get-equipment (device-id uint))
  (map-get? equipment-registry { device-id: device-id })
)

(define-read-only (get-telemetry (reading-id uint))
  (map-get? telemetry-readings { reading-id: reading-id })
)

(define-read-only (get-alert (alert-id uint))
  (map-get? maintenance-alerts { alert-id: alert-id })
)

(define-read-only (get-total-devices)
  (var-get total-active-devices)
)

