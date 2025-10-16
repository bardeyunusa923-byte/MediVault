;; Access Control Contract
;; Manages healthcare provider permissions, access control, and comprehensive audit logging
;; Part of the MediVault decentralized healthcare data management system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-PROVIDER-NOT-FOUND (err u201))
(define-constant ERR-PATIENT-NOT-FOUND (err u202))
(define-constant ERR-ACCESS-DENIED (err u203))
(define-constant ERR-ACCESS-EXPIRED (err u204))
(define-constant ERR-INVALID-ROLE (err u205))
(define-constant ERR-PROVIDER-EXISTS (err u206))
(define-constant ERR-INVALID-LICENSE (err u207))
(define-constant ERR-ACCESS-NOT-FOUND (err u208))
(define-constant ERR-EMERGENCY-ONLY (err u209))
(define-constant ERR-INVALID-DURATION (err u210))

;; Valid healthcare provider roles
(define-constant VALID-ROLES (list "doctor" "nurse" "specialist" "pharmacist" "emergency" "insurance" "researcher"))

;; Maximum access duration (30 days in blocks)
(define-constant MAX-ACCESS-DURATION u432000)

;; Emergency access duration (24 hours in blocks)
(define-constant EMERGENCY-ACCESS-DURATION u1440)

;; Data Variables
(define-data-var provider-counter uint u0)
(define-data-var access-counter uint u0)
(define-data-var audit-counter uint u0)
(define-data-var emergency-mode bool false)

;; Healthcare Provider Registration
(define-map healthcare-providers
  principal ;; provider wallet address
  {
    provider-id: uint,
    name: (string-ascii 100),
    role: (string-ascii 20),
    organization: (string-ascii 150),
    license-number: (string-ascii 50),
    license-state: (string-ascii 30),
    license-expiry: uint,
    specialization: (string-ascii 100),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    verified: bool,
    active: bool,
    registration-date: uint,
    last-updated: uint
  }
)

;; Access Permissions
(define-map access-permissions
  uint ;; access-id
  {
    patient: principal,
    provider: principal,
    access-level: (string-ascii 20), ;; "full", "limited", "emergency", "read-only"
    granted-date: uint,
    expiry-date: uint,
    purpose: (string-ascii 200),
    specific-records: (list 50 uint), ;; specific record IDs if limited access
    emergency-access: bool,
    revoked: bool,
    revoked-date: (optional uint),
    access-count: uint
  }
)

;; Patient Access Control Lists
(define-map patient-acl
  principal ;; patient
  {
    authorized-providers: (list 20 principal),
    blocked-providers: (list 10 principal),
    default-access-level: (string-ascii 20),
    auto-expire-hours: uint,
    require-approval: bool,
    emergency-override-allowed: bool
  }
)

;; Access Audit Log
(define-map audit-log
  uint ;; audit-id
  {
    patient: principal,
    provider: principal,
    action: (string-ascii 50), ;; "access-granted", "data-viewed", "access-revoked", etc.
    record-id: (optional uint),
    access-type: (string-ascii 30),
    timestamp: uint,
    ip-hash: (optional (string-ascii 64)),
    user-agent-hash: (optional (string-ascii 64)),
    success: bool,
    failure-reason: (optional (string-ascii 100))
  }
)

;; Provider Access History
(define-map provider-access-history
  principal ;; provider
  (list 100 uint) ;; list of access-ids
)

;; Patient Access History
(define-map patient-access-history
  principal ;; patient
  (list 200 uint) ;; list of audit-ids
)

;; Emergency Access Registry
(define-map emergency-access
  uint ;; emergency-id
  {
    patient: principal,
    provider: principal,
    emergency-type: (string-ascii 50),
    location: (string-ascii 100),
    attending-physician: (string-ascii 100),
    emergency-contact-notified: bool,
    start-time: uint,
    end-time: (optional uint),
    active: bool
  }
)

;; Data Sharing Agreements
(define-map data-sharing-agreements
  { patient: principal, organization: (string-ascii 100) }
  {
    agreement-type: (string-ascii 50), ;; "research", "insurance", "specialist-referral"
    signed-date: uint,
    expiry-date: uint,
    data-categories: (list 10 (string-ascii 30)),
    restrictions: (string-ascii 300),
    active: bool
  }
)

;; Private Functions

;; Check if role is valid
(define-private (is-valid-role (role (string-ascii 20)))
  (or 
    (is-eq role "doctor")
    (is-eq role "nurse")
    (is-eq role "specialist")
    (is-eq role "pharmacist")
    (is-eq role "emergency")
    (is-eq role "insurance")
    (is-eq role "researcher")
  )
)

;; Check if access has expired
(define-private (access-expired (expiry-date uint))
  (> stacks-block-height expiry-date)
)

;; Add access to provider history
(define-private (add-to-provider-history (provider principal) (access-id uint))
  (let (
    (current-history (default-to (list) (map-get? provider-access-history provider)))
  )
    (map-set provider-access-history provider 
      (unwrap! (as-max-len? (append current-history access-id) u100) (err u999)))
    (ok true)
  )
)

;; Add audit entry to patient history
(define-private (add-to-patient-audit (patient principal) (audit-id uint))
  (let (
    (current-history (default-to (list) (map-get? patient-access-history patient)))
  )
    (map-set patient-access-history patient 
      (unwrap! (as-max-len? (append current-history audit-id) u200) (err u999)))
    (ok true)
  )
)

;; Create audit log entry
(define-private (create-audit-entry 
  (patient principal) 
  (provider principal) 
  (action (string-ascii 50))
  (record-id (optional uint))
  (access-type (string-ascii 30))
  (success bool)
  )
  (let (
    (audit-id (+ (var-get audit-counter) u1))
  )
    ;; Create audit entry
    (map-set audit-log audit-id {
      patient: patient,
      provider: provider,
      action: action,
      record-id: record-id,
      access-type: access-type,
      timestamp: stacks-block-height,
      ip-hash: none,
      user-agent-hash: none,
      success: success,
      failure-reason: none
    })
    
    ;; Add to patient audit history
    (unwrap-panic (add-to-patient-audit patient audit-id))
    
    ;; Update counter
    (var-set audit-counter audit-id)
    
    audit-id
  )
)

;; Public Functions

;; Register healthcare provider
(define-public (register-provider
  (name (string-ascii 100))
  (role (string-ascii 20))
  (organization (string-ascii 150))
  (license-number (string-ascii 50))
  (license-state (string-ascii 30))
  (license-expiry uint)
  )
  (let (
    (provider-id (+ (var-get provider-counter) u1))
  )
    ;; Check if provider already exists
    (asserts! (is-none (map-get? healthcare-providers tx-sender)) ERR-PROVIDER-EXISTS)
    
    ;; Validate role
    (asserts! (is-valid-role role) ERR-INVALID-ROLE)
    
    ;; Validate license (basic checks)
    (asserts! (> (len license-number) u3) ERR-INVALID-LICENSE)
    (asserts! (> license-expiry stacks-block-height) ERR-INVALID-LICENSE)
    
    ;; Create provider profile
    (map-set healthcare-providers tx-sender {
      provider-id: provider-id,
      name: name,
      role: role,
      organization: organization,
      license-number: license-number,
      license-state: license-state,
      license-expiry: license-expiry,
      specialization: "",
      phone: "",
      email: "",
      verified: false,
      active: true,
      registration-date: stacks-block-height,
      last-updated: stacks-block-height
    })
    
    ;; Initialize empty access history
    (map-set provider-access-history tx-sender (list))
    
    ;; Update counter
    (var-set provider-counter provider-id)
    
    (ok provider-id)
  )
)

;; Grant access to patient data
(define-public (grant-access
  (provider principal)
  (access-level (string-ascii 20))
  (duration-blocks uint)
  (purpose (string-ascii 200))
  )
  (let (
    (access-id (+ (var-get access-counter) u1))
    (expiry-date (+ stacks-block-height duration-blocks))
  )
    ;; Validate duration
    (asserts! (<= duration-blocks MAX-ACCESS-DURATION) ERR-INVALID-DURATION)
    (asserts! (> duration-blocks u0) ERR-INVALID-DURATION)
    
    ;; Check if provider exists
    (asserts! (is-some (map-get? healthcare-providers provider)) ERR-PROVIDER-NOT-FOUND)
    
    ;; Create access permission
    (map-set access-permissions access-id {
      patient: tx-sender,
      provider: provider,
      access-level: access-level,
      granted-date: stacks-block-height,
      expiry-date: expiry-date,
      purpose: purpose,
      specific-records: (list),
      emergency-access: false,
      revoked: false,
      revoked-date: none,
      access-count: u0
    })
    
    ;; Add to provider history
    (try! (add-to-provider-history provider access-id))
    
    ;; Create audit log entry
    (create-audit-entry tx-sender provider "access-granted" none access-level true)
    
    ;; Update counter
    (var-set access-counter access-id)
    
    (ok access-id)
  )
)

;; Revoke access
(define-public (revoke-access (access-id uint))
  (let (
    (access-record (unwrap! (map-get? access-permissions access-id) ERR-ACCESS-NOT-FOUND))
  )
    ;; Check if caller is the patient who granted access
    (asserts! (is-eq tx-sender (get patient access-record)) ERR-UNAUTHORIZED)
    
    ;; Check if already revoked
    (asserts! (not (get revoked access-record)) ERR-ACCESS-DENIED)
    
    ;; Revoke access
    (map-set access-permissions access-id (merge access-record {
      revoked: true,
      revoked-date: (some stacks-block-height)
    }))
    
    ;; Create audit log entry
    (create-audit-entry 
      tx-sender 
      (get provider access-record) 
      "access-revoked" 
      none 
      (get access-level access-record) 
      true
    )
    
    (ok true)
  )
)

;; Emergency access (for critical care situations)
(define-public (request-emergency-access
  (patient principal)
  (emergency-type (string-ascii 50))
  (location (string-ascii 100))
  )
  (let (
    (access-id (+ (var-get access-counter) u1))
    (expiry-date (+ stacks-block-height EMERGENCY-ACCESS-DURATION))
  )
    ;; Check if provider exists and has emergency role
    (let (
      (provider-info (unwrap! (map-get? healthcare-providers tx-sender) ERR-PROVIDER-NOT-FOUND))
    )
      (asserts! (or (is-eq (get role provider-info) "emergency") 
                    (is-eq (get role provider-info) "doctor")) ERR-UNAUTHORIZED)
    )
    
    ;; Create emergency access
    (map-set access-permissions access-id {
      patient: patient,
      provider: tx-sender,
      access-level: "emergency",
      granted-date: stacks-block-height,
      expiry-date: expiry-date,
      purpose: emergency-type,
      specific-records: (list),
      emergency-access: true,
      revoked: false,
      revoked-date: none,
      access-count: u0
    })
    
    ;; Create audit log entry
    (create-audit-entry patient tx-sender "emergency-access" none "emergency" true)
    
    ;; Update counter
    (var-set access-counter access-id)
    
    (ok access-id)
  )
)

;; Log data access (called when provider actually accesses data)
(define-public (log-data-access
  (access-id uint)
  (record-id (optional uint))
  (action (string-ascii 50))
  )
  (let (
    (access-record (unwrap! (map-get? access-permissions access-id) ERR-ACCESS-NOT-FOUND))
  )
    ;; Check if caller is the authorized provider
    (asserts! (is-eq tx-sender (get provider access-record)) ERR-UNAUTHORIZED)
    
    ;; Check if access is still valid
    (asserts! (not (get revoked access-record)) ERR-ACCESS-DENIED)
    (asserts! (not (access-expired (get expiry-date access-record))) ERR-ACCESS-EXPIRED)
    
    ;; Increment access count
    (map-set access-permissions access-id (merge access-record {
      access-count: (+ (get access-count access-record) u1)
    }))
    
    ;; Create audit log entry
    (create-audit-entry 
      (get patient access-record) 
      tx-sender 
      action 
      record-id 
      (get access-level access-record) 
      true
    )
    
    (ok true)
  )
)

;; Set patient access control preferences
(define-public (set-patient-acl
  (default-access-level (string-ascii 20))
  (auto-expire-hours uint)
  (require-approval bool)
  (emergency-override-allowed bool)
  )
  (begin
    ;; Set patient ACL preferences
    (map-set patient-acl tx-sender {
      authorized-providers: (list),
      blocked-providers: (list),
      default-access-level: default-access-level,
      auto-expire-hours: auto-expire-hours,
      require-approval: require-approval,
      emergency-override-allowed: emergency-override-allowed
    })
    
    (ok true)
  )
)

;; Verify provider credentials (contract owner only)
(define-public (verify-provider (provider principal))
  (let (
    (provider-info (unwrap! (map-get? healthcare-providers provider) ERR-PROVIDER-NOT-FOUND))
  )
    ;; Only contract owner can verify
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    ;; Update verification status
    (map-set healthcare-providers provider (merge provider-info {
      verified: true,
      last-updated: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Toggle emergency mode (contract owner only)
(define-public (toggle-emergency-mode)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set emergency-mode (not (var-get emergency-mode)))
    (ok (var-get emergency-mode))
  )
)

;; Read-Only Functions

;; Get healthcare provider info
(define-read-only (get-provider-info (provider principal))
  (map-get? healthcare-providers provider)
)

;; Get access permission details
(define-read-only (get-access-permission (access-id uint))
  (map-get? access-permissions access-id)
)

;; Get patient access control list
(define-read-only (get-patient-acl (patient principal))
  (map-get? patient-acl patient)
)

;; Get audit log entry
(define-read-only (get-audit-entry (audit-id uint))
  (map-get? audit-log audit-id)
)

;; Get provider access history
(define-read-only (get-provider-history (provider principal))
  (default-to (list) (map-get? provider-access-history provider))
)

;; Get patient audit history
(define-read-only (get-patient-audit-history (patient principal))
  (default-to (list) (map-get? patient-access-history patient))
)

;; Check if provider has active access to patient
(define-read-only (has-active-access (patient principal) (provider principal))
  (let (
    (provider-history (get-provider-history provider))
  )
    (fold check-active-access provider-history false)
  )
)

;; Helper function for has-active-access
(define-private (check-active-access (access-id uint) (found bool))
  (if found
    true
    (let (
      (access-record (map-get? access-permissions access-id))
    )
      (if (is-some access-record)
        (let ((access (unwrap-panic access-record)))
          (and 
            (not (get revoked access))
            (not (access-expired (get expiry-date access)))
          )
        )
        false
      )
    )
  )
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-providers: (var-get provider-counter),
    total-access-grants: (var-get access-counter),
    total-audit-entries: (var-get audit-counter),
    emergency-mode: (var-get emergency-mode)
  }
)
