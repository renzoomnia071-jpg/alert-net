;; AlertNet Disaster Early Warning Oracle
;; A decentralized system for distributing verified emergency alerts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-severity (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-already-subscribed (err u106))
(define-constant err-not-subscribed (err u107))
(define-constant err-alert-not-active (err u108))
(define-constant err-invalid-reputation (err u109))
(define-constant err-contract-not-initialized (err u110))
(define-constant err-already-initialized (err u111))
(define-constant err-invalid-region (err u112))
(define-constant err-already-responded (err u113))

;; Severity levels
(define-constant severity-info u1)
(define-constant severity-low u2)
(define-constant severity-moderate u3)
(define-constant severity-high u4)
(define-constant severity-critical u5)

;; Alert status codes
(define-constant status-active u1)
(define-constant status-resolved u2)
(define-constant status-cancelled u3)

;; Maximum values
(define-constant max-reputation u1000)
(define-constant min-reputation u0)
(define-constant initial-reputation u500)

;; Data Variables
(define-data-var alert-counter uint u0)
(define-data-var contract-initialized bool false)
(define-data-var admin-principal principal tx-sender)

;; Data Maps

;; Alert storage: maps alert-id to alert details
(define-map alerts
  uint
  {
    authority: principal,
    disaster-type: (string-ascii 50),
    region: (string-ascii 50),
    severity: uint,
    timestamp: uint,
    description: (string-utf8 500),
    status: uint,
    response-count: uint
  }
)

;; Authority registry: tracks trusted alert publishers
(define-map authorities
  principal
  {
    registered-at: uint,
    active: bool,
    reputation: uint,
    total-alerts: uint
  }
)

;; Subscription tracking: user to region mapping
(define-map subscriptions
  { subscriber: principal, region: (string-ascii 50) }
  {
    subscribed-at: uint,
    active: bool
  }
)

;; Alert responses: tracks who responded to which alerts
(define-map alert-responses
  { alert-id: uint, responder: principal }
  {
    responded-at: uint,
    confirmed: bool
  }
)

;; Regional alert tracking: links regions to alert IDs
(define-map regional-alerts
  { region: (string-ascii 50), alert-id: uint }
  bool
)

;; Regional statistics
(define-map region-stats
  (string-ascii 50)
  {
    total-alerts: uint,
    active-alerts: uint,
    subscriber-count: uint
  }
)

;; Authority alert mapping for tracking
(define-map authority-alerts
  { authority: principal, alert-id: uint }
  bool
)

;; Private Functions

(define-private (is-valid-severity (severity uint))
  (and (>= severity severity-info) (<= severity severity-critical))
)

(define-private (is-valid-status (status uint))
  (or (is-eq status status-active) 
      (or (is-eq status status-resolved) 
          (is-eq status status-cancelled)))
)

(define-private (increment-alert-counter)
  (let ((current (var-get alert-counter)))
    (var-set alert-counter (+ current u1))
    current)
)

(define-private (update-region-stats-on-alert (region (string-ascii 50)))
  (let (
    (current-stats (default-to 
      { total-alerts: u0, active-alerts: u0, subscriber-count: u0 }
      (map-get? region-stats region)))
  )
    (map-set region-stats region {
      total-alerts: (+ (get total-alerts current-stats) u1),
      active-alerts: (+ (get active-alerts current-stats) u1),
      subscriber-count: (get subscriber-count current-stats)
    })
  )
)

(define-private (update-region-stats-on-resolution (region (string-ascii 50)))
  (let (
    (current-stats (default-to 
      { total-alerts: u0, active-alerts: u0, subscriber-count: u0 }
      (map-get? region-stats region)))
  )
    (if (> (get active-alerts current-stats) u0)
      (map-set region-stats region {
        total-alerts: (get total-alerts current-stats),
        active-alerts: (- (get active-alerts current-stats) u1),
        subscriber-count: (get subscriber-count current-stats)
      })
      true
    )
  )
)

(define-private (update-region-subscriber-count (region (string-ascii 50)) (increment bool))
  (let (
    (current-stats (default-to 
      { total-alerts: u0, active-alerts: u0, subscriber-count: u0 }
      (map-get? region-stats region)))
  )
    (map-set region-stats region {
      total-alerts: (get total-alerts current-stats),
      active-alerts: (get active-alerts current-stats),
      subscriber-count: (if increment 
        (+ (get subscriber-count current-stats) u1)
        (if (> (get subscriber-count current-stats) u0)
          (- (get subscriber-count current-stats) u1)
          u0))
    })
  )
)

;; Public Functions

;; Initialize contract with admin
(define-public (initialize-contract (admin principal))
  (begin
    (asserts! (not (var-get contract-initialized)) err-already-initialized)
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-initialized true)
    (var-set admin-principal admin)
    (map-set authorities admin {
      registered-at: stacks-block-height,
      active: true,
      reputation: max-reputation,
      total-alerts: u0
    })
    (ok true)
  )
)

;; Add new trusted authority
(define-public (add-authority (new-authority principal))
  (begin
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (or (is-eq tx-sender (var-get admin-principal)) 
                  (is-eq tx-sender contract-owner)) 
              err-not-authorized)
    (asserts! (is-none (map-get? authorities new-authority)) err-already-exists)
    (map-set authorities new-authority {
      registered-at: stacks-block-height,
      active: true,
      reputation: initial-reputation,
      total-alerts: u0
    })
    (ok true)
  )
)

;; Remove authority
(define-public (remove-authority (authority principal))
  (let (
    (authority-data (unwrap! (map-get? authorities authority) err-not-found))
  )
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (or (is-eq tx-sender (var-get admin-principal)) 
                  (is-eq tx-sender contract-owner)) 
              err-not-authorized)
    (map-set authorities authority (merge authority-data { active: false }))
    (ok true)
  )
)

;; Publish new disaster alert
(define-public (publish-alert 
  (disaster-type (string-ascii 50))
  (region (string-ascii 50))
  (severity uint)
  (description (string-utf8 500)))
  (let (
    (authority-data (unwrap! (map-get? authorities tx-sender) err-not-authorized))
    (alert-id (increment-alert-counter))
  )
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (get active authority-data) err-not-authorized)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (> (len region) u0) err-invalid-region)
    
    ;; Create alert
    (map-set alerts alert-id {
      authority: tx-sender,
      disaster-type: disaster-type,
      region: region,
      severity: severity,
      timestamp: stacks-block-height,
      description: description,
      status: status-active,
      response-count: u0
    })
    
    ;; Update authority stats
    (map-set authorities tx-sender (merge authority-data {
      total-alerts: (+ (get total-alerts authority-data) u1)
    }))
    
    ;; Link alert to region
    (map-set regional-alerts { region: region, alert-id: alert-id } true)
    
    ;; Link alert to authority
    (map-set authority-alerts { authority: tx-sender, alert-id: alert-id } true)
    
    ;; Update region statistics
    (update-region-stats-on-alert region)
    
    (ok alert-id)
  )
)

;; Subscribe to regional alerts
(define-public (subscribe-to-region (region (string-ascii 50)))
  (let (
    (subscription-key { subscriber: tx-sender, region: region })
    (existing-sub (map-get? subscriptions subscription-key))
  )
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (> (len region) u0) err-invalid-region)
    
    (match existing-sub
      sub (if (get active sub)
        err-already-subscribed
        (begin
          (map-set subscriptions subscription-key (merge sub { active: true }))
          (update-region-subscriber-count region true)
          (ok true)))
      (begin
        (map-set subscriptions subscription-key {
          subscribed-at: stacks-block-height,
          active: true
        })
        (update-region-subscriber-count region true)
        (ok true))
    )
  )
)

;; Unsubscribe from regional alerts
(define-public (unsubscribe-from-region (region (string-ascii 50)))
  (let (
    (subscription-key { subscriber: tx-sender, region: region })
    (subscription (unwrap! (map-get? subscriptions subscription-key) err-not-subscribed))
  )
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (get active subscription) err-not-subscribed)
    
    (map-set subscriptions subscription-key (merge subscription { active: false }))
    (update-region-subscriber-count region false)
    (ok true)
  )
)

;; Confirm alert response
(define-public (confirm-alert-response (alert-id uint))
  (let (
    (alert-data (unwrap! (map-get? alerts alert-id) err-not-found))
    (response-key { alert-id: alert-id, responder: tx-sender })
    (existing-response (map-get? alert-responses response-key))
  )
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (is-eq (get status alert-data) status-active) err-alert-not-active)
    (asserts! (is-none existing-response) err-already-responded)
    
    ;; Record response
    (map-set alert-responses response-key {
      responded-at: stacks-block-height,
      confirmed: true
    })
    
    ;; Increment response count
    (map-set alerts alert-id (merge alert-data {
      response-count: (+ (get response-count alert-data) u1)
    }))
    
    (ok true)
  )
)

;; Update alert status
(define-public (update-alert-status (alert-id uint) (new-status uint))
  (let (
    (alert-data (unwrap! (map-get? alerts alert-id) err-not-found))
  )
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (is-eq tx-sender (get authority alert-data)) err-not-authorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    ;; Update alert status
    (map-set alerts alert-id (merge alert-data { status: new-status }))
    
    ;; Update region stats if resolved
    (if (is-eq new-status status-resolved)
      (update-region-stats-on-resolution (get region alert-data))
      true
    )
    
    (ok true)
  )
)

;; Update authority reputation
(define-public (update-authority-reputation (authority principal) (new-reputation uint))
  (let (
    (authority-data (unwrap! (map-get? authorities authority) err-not-found))
  )
    (asserts! (var-get contract-initialized) err-contract-not-initialized)
    (asserts! (or (is-eq tx-sender (var-get admin-principal)) 
                  (is-eq tx-sender contract-owner)) 
              err-not-authorized)
    (asserts! (and (>= new-reputation min-reputation) 
                   (<= new-reputation max-reputation)) 
              err-invalid-reputation)
    
    (map-set authorities authority (merge authority-data { reputation: new-reputation }))
    (ok true)
  )
)

;; Read-only Functions

;; Get alert details
(define-read-only (get-alert (alert-id uint))
  (map-get? alerts alert-id)
)

;; Get authority information
(define-read-only (get-authority-info (authority principal))
  (map-get? authorities authority)
)

;; Check subscription status
(define-read-only (get-subscription-status (subscriber principal) (region (string-ascii 50)))
  (map-get? subscriptions { subscriber: subscriber, region: region })
)

;; Check if alert exists for region
(define-read-only (get-regional-alert-status (region (string-ascii 50)) (alert-id uint))
  (default-to false (map-get? regional-alerts { region: region, alert-id: alert-id }))
)

;; Get authority alert count
(define-read-only (get-authority-alert-count (authority principal))
  (match (map-get? authorities authority)
    auth-data (ok (get total-alerts auth-data))
    err-not-found
  )
)

;; Get regional statistics
(define-read-only (get-regional-coverage (region (string-ascii 50)))
  (map-get? region-stats region)
)

;; Check if authority is active
(define-read-only (is-authority-active (authority principal))
  (match (map-get? authorities authority)
    auth-data (ok (get active auth-data))
    (ok false)
  )
)

;; Get alert response count
(define-read-only (get-alert-response-count (alert-id uint))
  (match (map-get? alerts alert-id)
    alert-data (ok (get response-count alert-data))
    err-not-found
  )
)

;; Check if user responded to alert
(define-read-only (has-responded-to-alert (alert-id uint) (responder principal))
  (is-some (map-get? alert-responses { alert-id: alert-id, responder: responder }))
)

;; Get current alert counter
(define-read-only (get-total-alerts)
  (ok (var-get alert-counter))
)

;; Check if contract is initialized
(define-read-only (is-contract-initialized)
  (ok (var-get contract-initialized))
)

;; Get admin principal
(define-read-only (get-admin)
  (ok (var-get admin-principal))
)

;; Get alert severity level description
(define-read-only (get-severity-description (severity uint))
  (if (is-eq severity severity-info)
    (ok "Informational")
    (if (is-eq severity severity-low)
      (ok "Low Priority")
      (if (is-eq severity severity-moderate)
        (ok "Moderate Priority")
        (if (is-eq severity severity-high)
          (ok "High Priority")
          (if (is-eq severity severity-critical)
            (ok "Critical Emergency")
            err-invalid-severity)))))
)

;; Get alert status description
(define-read-only (get-status-description (status uint))
  (if (is-eq status status-active)
    (ok "Active")
    (if (is-eq status status-resolved)
      (ok "Resolved")
      (if (is-eq status status-cancelled)
        (ok "Cancelled")
        err-invalid-status)))
)

;; title: disaster-oracle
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

