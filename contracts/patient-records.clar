;; Patient Records Contract
;; Manages encrypted patient medical records and personal health information
;; Part of the MediVault decentralized healthcare data management system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PATIENT-NOT-FOUND (err u101))
(define-constant ERR-RECORD-NOT-FOUND (err u102))
(define-constant ERR-INVALID-RECORD-TYPE (err u103))
(define-constant ERR-PATIENT-EXISTS (err u104))
(define-constant ERR-INVALID-DATE (err u105))
(define-constant ERR-INVALID-CONTACT (err u106))
(define-constant ERR-RECORD-ACCESS-DENIED (err u107))
(define-constant ERR-INVALID-INSURANCE (err u108))
(define-constant ERR-PROFILE-LOCKED (err u109))

;; Valid medical record types
(define-constant VALID-RECORD-TYPES (list "visit-notes" "prescriptions" "lab-results" "imaging" 
                                         "procedures" "immunizations" "allergies" "chronic-conditions"))

;; Data Variables
(define-data-var patient-counter uint u0)
(define-data-var record-counter uint u0)
(define-data-var emergency-override bool false)

;; Patient Profile Structure
(define-map patient-profiles
  principal ;; patient wallet address
  {
    patient-id: uint,
    full-name: (string-ascii 100),
    birth-date: uint, ;; YYYYMMDD format
    gender: (string-ascii 10),
    address: (string-ascii 200),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    emergency-contact: (string-ascii 150),
    emergency-phone: (string-ascii 20),
    blood-type: (string-ascii 5),
    allergies-summary: (string-ascii 300),
    chronic-conditions: (string-ascii 500),
    created-at: uint,
    last-updated: uint,
    profile-locked: bool
  }
)

;; Medical Records Structure  
(define-map medical-records
  uint ;; record-id
  {
    patient: principal,
    record-type: (string-ascii 20),
    encrypted-data-hash: (string-ascii 64), ;; IPFS hash or similar
    description: (string-ascii 200),
    provider: (optional (string-ascii 100)),
    created-date: uint,
    visit-date: uint, ;; actual medical event date
    category: (string-ascii 30),
    confidentiality-level: uint, ;; 1=low, 2=medium, 3=high, 4=restricted
    file-size: uint, ;; in bytes
    checksum: (string-ascii 64)
  }
)

;; Patient Records Index (for efficient lookup)
(define-map patient-records-index
  principal ;; patient
  (list 500 uint) ;; list of record-ids
)

;; Insurance Information
(define-map insurance-info
  principal ;; patient
  {
    primary-insurer: (string-ascii 100),
    policy-number: (string-ascii 50),
    group-number: (string-ascii 30),
    secondary-insurer: (optional (string-ascii 100)),
    secondary-policy: (optional (string-ascii 50)),
    effective-date: uint,
    expiry-date: uint
  }
)

;; Medical History Summary
(define-map medical-history
  principal ;; patient
  {
    known-allergies: (list 20 (string-ascii 100)),
    current-medications: (list 30 (string-ascii 100)),
    past-surgeries: (list 15 (string-ascii 150)),
    family-history: (string-ascii 500),
    lifestyle-factors: (string-ascii 300),
    last-updated: uint
  }
)

;; Record Access Permissions
(define-map record-permissions
  { patient: principal, record-id: uint }
  {
    sharing-enabled: bool,
    authorized-viewers: (list 10 principal),
    restricted-fields: (list 5 (string-ascii 30)),
    access-purpose: (string-ascii 100)
  }
)

;; Emergency Information
(define-map emergency-info
  principal ;; patient
  {
    emergency-contacts: (list 3 {
      name: (string-ascii 100),
      relationship: (string-ascii 30),
      phone: (string-ascii 20)
    }),
    medical-alerts: (list 5 (string-ascii 100)),
    dnr-status: bool, ;; Do Not Resuscitate
    organ-donor: bool,
    emergency-instructions: (string-ascii 500)
  }
)

;; Private Functions

;; Check if record type is valid
(define-private (is-valid-record-type (record-type (string-ascii 20)))
  (or 
    (is-eq record-type "visit-notes")
    (is-eq record-type "prescriptions")
    (is-eq record-type "lab-results")
    (is-eq record-type "imaging")
    (is-eq record-type "procedures")
    (is-eq record-type "immunizations")
    (is-eq record-type "allergies")
    (is-eq record-type "chronic-conditions")
  )
)

;; Validate date format (basic YYYYMMDD validation)
(define-private (is-valid-date (date uint))
  (and (> date u19000101) (< date u21000101))
)

;; Add record to patient index
(define-private (add-record-to-patient-index (patient principal) (record-id uint))
  (let (
    (current-records (default-to (list) (map-get? patient-records-index patient)))
  )
    (map-set patient-records-index patient 
      (unwrap! (as-max-len? (append current-records record-id) u500) (err u999)))
    (ok true)
  )
)

;; Check if patient profile exists
(define-private (patient-exists (patient principal))
  (is-some (map-get? patient-profiles patient))
)

;; Public Functions

;; Create patient profile
(define-public (create-patient-profile 
  (full-name (string-ascii 100))
  (birth-date uint)
  (gender (string-ascii 10))
  (address (string-ascii 200))
  (phone (string-ascii 20))
  )
  (let (
    (patient-id (+ (var-get patient-counter) u1))
  )
    ;; Check if patient already exists
    (asserts! (not (patient-exists tx-sender)) ERR-PATIENT-EXISTS)
    
    ;; Validate inputs
    (asserts! (> (len full-name) u0) ERR-UNAUTHORIZED)
    (asserts! (is-valid-date birth-date) ERR-INVALID-DATE)
    (asserts! (> (len phone) u5) ERR-INVALID-CONTACT)
    
    ;; Create patient profile
    (map-set patient-profiles tx-sender {
      patient-id: patient-id,
      full-name: full-name,
      birth-date: birth-date,
      gender: gender,
      address: address,
      phone: phone,
      email: "",
      emergency-contact: "",
      emergency-phone: "",
      blood-type: "",
      allergies-summary: "",
      chronic-conditions: "",
      created-at: stacks-block-height,
      last-updated: stacks-block-height,
      profile-locked: false
    })
    
    ;; Initialize empty record index
    (map-set patient-records-index tx-sender (list))
    
    ;; Update counter
    (var-set patient-counter patient-id)
    
    (ok patient-id)
  )
)

;; Update patient profile information
(define-public (update-patient-profile
  (full-name (string-ascii 100))
  (address (string-ascii 200))
  (phone (string-ascii 20))
  (email (string-ascii 100))
  )
  (let (
    (current-profile (unwrap! (map-get? patient-profiles tx-sender) ERR-PATIENT-NOT-FOUND))
  )
    ;; Check if profile is locked
    (asserts! (not (get profile-locked current-profile)) ERR-PROFILE-LOCKED)
    
    ;; Validate inputs
    (asserts! (> (len full-name) u0) ERR-UNAUTHORIZED)
    (asserts! (> (len phone) u5) ERR-INVALID-CONTACT)
    
    ;; Update profile
    (map-set patient-profiles tx-sender (merge current-profile {
      full-name: full-name,
      address: address, 
      phone: phone,
      email: email,
      last-updated: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Add medical record
(define-public (add-medical-record
  (record-type (string-ascii 20))
  (encrypted-data-hash (string-ascii 64))
  (description (string-ascii 200))
  (provider (optional (string-ascii 100)))
  )
  (let (
    (record-id (+ (var-get record-counter) u1))
  )
    ;; Verify patient exists
    (asserts! (patient-exists tx-sender) ERR-PATIENT-NOT-FOUND)
    
    ;; Validate record type
    (asserts! (is-valid-record-type record-type) ERR-INVALID-RECORD-TYPE)
    
    ;; Validate inputs
    (asserts! (> (len encrypted-data-hash) u10) ERR-UNAUTHORIZED)
    (asserts! (> (len description) u0) ERR-UNAUTHORIZED)
    
    ;; Create medical record
    (map-set medical-records record-id {
      patient: tx-sender,
      record-type: record-type,
      encrypted-data-hash: encrypted-data-hash,
      description: description,
      provider: provider,
      created-date: stacks-block-height,
      visit-date: stacks-block-height,
      category: record-type,
      confidentiality-level: u2, ;; default medium
      file-size: u0,
      checksum: ""
    })
    
    ;; Add to patient records index
    (try! (add-record-to-patient-index tx-sender record-id))
    
    ;; Update counter
    (var-set record-counter record-id)
    
    (ok record-id)
  )
)

;; Update medical history
(define-public (update-medical-history
  (known-allergies (list 20 (string-ascii 100)))
  (current-medications (list 30 (string-ascii 100)))
  (past-surgeries (list 15 (string-ascii 150)))
  (family-history (string-ascii 500))
  )
  (begin
    ;; Verify patient exists
    (asserts! (patient-exists tx-sender) ERR-PATIENT-NOT-FOUND)
    
    ;; Update medical history
    (map-set medical-history tx-sender {
      known-allergies: known-allergies,
      current-medications: current-medications,
      past-surgeries: past-surgeries,
      family-history: family-history,
      lifestyle-factors: "",
      last-updated: stacks-block-height
    })
    
    (ok true)
  )
)

;; Add emergency information
(define-public (set-emergency-info
  (emergency-contact-name (string-ascii 100))
  (emergency-relationship (string-ascii 30))
  (emergency-phone (string-ascii 20))
  (medical-alerts (list 5 (string-ascii 100)))
  (dnr-status bool)
  )
  (begin
    ;; Verify patient exists
    (asserts! (patient-exists tx-sender) ERR-PATIENT-NOT-FOUND)
    
    ;; Create emergency contact entry
    (let (
      (emergency-contact {
        name: emergency-contact-name,
        relationship: emergency-relationship,
        phone: emergency-phone
      })
    )
      ;; Set emergency information
      (map-set emergency-info tx-sender {
        emergency-contacts: (list emergency-contact),
        medical-alerts: medical-alerts,
        dnr-status: dnr-status,
        organ-donor: false,
        emergency-instructions: ""
      })
    )
    
    (ok true)
  )
)

;; Set insurance information
(define-public (set-insurance-info
  (primary-insurer (string-ascii 100))
  (policy-number (string-ascii 50))
  (group-number (string-ascii 30))
  (effective-date uint)
  (expiry-date uint)
  )
  (begin
    ;; Verify patient exists
    (asserts! (patient-exists tx-sender) ERR-PATIENT-NOT-FOUND)
    
    ;; Validate dates
    (asserts! (is-valid-date effective-date) ERR-INVALID-DATE)
    (asserts! (is-valid-date expiry-date) ERR-INVALID-DATE)
    (asserts! (< effective-date expiry-date) ERR-INVALID-DATE)
    
    ;; Set insurance information
    (map-set insurance-info tx-sender {
      primary-insurer: primary-insurer,
      policy-number: policy-number,
      group-number: group-number,
      secondary-insurer: none,
      secondary-policy: none,
      effective-date: effective-date,
      expiry-date: expiry-date
    })
    
    (ok true)
  )
)

;; Emergency override toggle (contract owner only)
(define-public (toggle-emergency-override)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set emergency-override (not (var-get emergency-override)))
    (ok (var-get emergency-override))
  )
)

;; Lock patient profile (prevents updates)
(define-public (lock-patient-profile)
  (let (
    (current-profile (unwrap! (map-get? patient-profiles tx-sender) ERR-PATIENT-NOT-FOUND))
  )
    (map-set patient-profiles tx-sender (merge current-profile {
      profile-locked: true,
      last-updated: stacks-block-height
    }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get patient profile
(define-read-only (get-patient-profile (patient principal))
  (map-get? patient-profiles patient)
)

;; Get medical record details
(define-read-only (get-medical-record (record-id uint))
  (map-get? medical-records record-id)
)

;; Get patient's medical records list
(define-read-only (get-patient-records (patient principal))
  (default-to (list) (map-get? patient-records-index patient))
)

;; Get medical history
(define-read-only (get-medical-history (patient principal))
  (map-get? medical-history patient)
)

;; Get emergency information
(define-read-only (get-emergency-info (patient principal))
  (map-get? emergency-info patient)
)

;; Get insurance information
(define-read-only (get-insurance-info (patient principal))
  (map-get? insurance-info patient)
)

;; Get total number of patients
(define-read-only (get-patient-count)
  (var-get patient-counter)
)

;; Get total number of medical records
(define-read-only (get-record-count)
  (var-get record-counter)
)

;; Check if emergency override is active
(define-read-only (get-emergency-status)
  (var-get emergency-override)
)

;; Check if a specific record matches the given type
(define-read-only (is-record-type-match (record-id uint) (target-type (string-ascii 20)))
  (let ((record (map-get? medical-records record-id)))
    (if (is-some record)
      (let ((record-data (unwrap-panic record)))
        (is-eq (get record-type record-data) target-type)
      )
      false
    )
  )
)
