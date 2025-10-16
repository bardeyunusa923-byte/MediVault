
## Overview

MediVault is a decentralized healthcare data management system that provides secure, encrypted storage for medical records on the blockchain. The system enables patients to maintain complete control over their medical data while allowing authorized healthcare providers to access necessary information for treatment purposes.

## System Architecture

The MediVault system consists of two main smart contracts:

### 1. Patient Records Contract (`patient-records.clar`)
- **Purpose**: Core contract managing encrypted patient medical records and data storage
- **Key Features**:
  - Patient profile creation and management
  - Encrypted medical record storage
  - Record categorization (visits, prescriptions, lab results, imaging)
  - Medical history tracking
  - Emergency contact information
  - Patient-controlled data access

### 2. Access Control Contract (`access-control.clar`)
- **Purpose**: Manages healthcare provider permissions and audit trails
- **Key Features**:
  - Healthcare provider registration and verification
  - Time-limited access permissions
  - Role-based access control (Doctor, Nurse, Specialist, etc.)
  - Comprehensive audit logging
  - Emergency access protocols
  - Access revocation capabilities

## Core Concepts

### Patient Records
Digital representations of medical information stored with end-to-end encryption. Each record contains:
- Patient demographics and basic information
- Medical history and chronic conditions
- Current medications and allergies
- Lab results and diagnostic reports
- Treatment plans and physician notes
- Emergency contact details
- Insurance information

### Access Control System
A robust permission system that ensures only authorized healthcare providers can access patient data:
- **Role-Based Access**: Different permission levels for various healthcare roles
- **Time-Limited Access**: Temporary permissions that automatically expire
- **Purpose-Based Access**: Access granted for specific medical purposes
- **Audit Trail**: Complete logging of all data access attempts
- **Emergency Override**: Special protocols for life-threatening situations

### Encryption & Privacy
- **Client-Side Encryption**: All sensitive data encrypted before blockchain storage
- **Patient-Controlled Keys**: Patients maintain control over their encryption keys
- **Selective Disclosure**: Patients can grant access to specific data subsets
- **HIPAA Compliance**: Designed to meet healthcare privacy regulations

## Smart Contract Features

### Patient Management
- Create and update patient profiles
- Manage personal health information
- Set privacy preferences and access controls
- Emergency contact management
- Insurance and billing information

### Medical Records
- Store encrypted medical documents and reports
- Categorize records by type (visit notes, lab results, prescriptions, etc.)
- Version control for updated records
- Cross-reference related medical events
- Attach metadata for improved searchability

### Healthcare Provider Integration
- Provider registration and credential verification
- Request access to specific patient records
- Temporary access token generation
- Secure data retrieval protocols
- Professional licensing validation

### Audit and Compliance
- Comprehensive access logging
- HIPAA compliance tracking
- Data breach detection and reporting
- Regulatory reporting capabilities
- Patient notification systems

## Getting Started

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing
- Basic understanding of healthcare data privacy requirements

### Installation
```bash
git clone <repository-url>
cd MediVault
npm install
```

### Testing
```bash
# Check contract syntax
clarinet check

# Run contract tests
npm test
```

### Deployment
```bash
# Deploy to testnet
clarinet publish --testnet

# Deploy to mainnet
clarinet publish --mainnet
```

## Usage Examples

### Create Patient Profile
```clarity
;; Create a new patient profile
(contract-call? .patient-records create-patient-profile
  "John Doe"
  u19850615  ;; Birth date (YYYYMMDD)
  "Male"
  "123 Main St, City, State 12345"
  "+1-555-0123")
```

### Add Medical Record
```clarity
;; Add encrypted medical record
(contract-call? .patient-records add-medical-record
  "visit-notes"
  "encrypted-record-hash"
  "Annual physical examination"
  (some "Dr. Smith - Primary Care"))
```

### Grant Provider Access
```clarity
;; Grant temporary access to healthcare provider
(contract-call? .access-control grant-access
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; provider principal
  "doctor"
  u86400  ;; 24 hours access
  "routine-consultation")
```

### Revoke Access
```clarity
;; Revoke provider access
(contract-call? .access-control revoke-access
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Security Considerations

- **Data Encryption**: All medical data encrypted using industry-standard algorithms
- **Access Control**: Multi-layered permission system with time-based restrictions
- **Audit Logging**: Complete trail of all data access and modifications
- **Emergency Protocols**: Secure override mechanisms for critical care situations
- **Key Management**: Patient-controlled encryption key storage and recovery

## Privacy & Compliance

### HIPAA Compliance
- **Minimum Necessary Rule**: Access limited to required information only
- **Administrative Safeguards**: Role-based access controls and staff training
- **Physical Safeguards**: Secure data storage and transmission protocols
- **Technical Safeguards**: Encryption, audit logs, and access monitoring

### Patient Rights
- **Access**: Patients can view all their medical records
- **Amendment**: Patients can request corrections to their records  
- **Accounting**: Patients can see who accessed their information
- **Restriction**: Patients can limit how their information is used
- **Portability**: Patients can export their data in standard formats

## Medical Record Types

### Supported Record Categories
- **Visit Notes**: Physician consultation and examination records
- **Prescriptions**: Medication orders and pharmacy records
- **Lab Results**: Blood work, urine tests, and diagnostic results
- **Imaging**: X-rays, MRIs, CT scans, and ultrasound reports
- **Procedures**: Surgical reports and medical procedures
- **Immunizations**: Vaccination records and immunization history
- **Allergies**: Known allergies and adverse reactions
- **Chronic Conditions**: Long-term health conditions and management plans

## Healthcare Provider Roles

### Access Level Hierarchy
1. **Emergency Personnel**: Full access during emergencies
2. **Primary Care Physician**: Comprehensive patient health overview
3. **Specialists**: Condition-specific medical information
4. **Nurses**: Treatment-related information and care notes
5. **Pharmacists**: Prescription and medication interaction data
6. **Insurance**: Billing and coverage verification information

## API Integration

### Healthcare System Integration
- **EHR Compatibility**: Integration with major Electronic Health Record systems
- **HL7 FHIR Support**: Standard healthcare data exchange protocols
- **Laboratory Integration**: Direct import of lab results and diagnostic reports
- **Pharmacy Networks**: Prescription management and drug interaction checking

## Roadmap

### Phase 1 (Current)
- ✅ Core patient record management
- ✅ Basic access control system
- ✅ Encrypted data storage

### Phase 2 (Q1 2024)
- 🔄 Advanced audit reporting
- 🔄 Mobile application interface
- 🔄 Emergency access protocols

### Phase 3 (Q2 2024)
- ⏳ Insurance integration
- ⏳ Telemedicine support
- ⏳ AI-powered health insights

### Phase 4 (Q3 2024)
- ⏳ Cross-chain compatibility
- ⏳ Global healthcare provider network
- ⏳ Research data anonymization

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass and contracts compile
5. Submit a pull request

## Legal & Compliance

### Important Disclaimers
- **Not Medical Advice**: This system stores medical records but does not provide medical advice
- **Provider Verification**: Always verify healthcare provider credentials independently
- **Emergency Situations**: In emergencies, seek immediate medical attention regardless of data access issues
- **Data Backup**: Patients should maintain backup copies of critical medical information

### Regulatory Compliance
- **HIPAA**: Health Insurance Portability and Accountability Act compliance
- **GDPR**: General Data Protection Regulation for European users
- **FDA**: Food and Drug Administration guidelines for medical software
- **State Regulations**: Compliance with state-specific healthcare data laws

## Support & Contact

- **Website**: https://medivault.health
- **Documentation**: https://docs.medivault.health
- **Support Email**: support@medivault.health
- **Security Issues**: security@medivault.health
- **Discord**: https://discord.gg/medivault

---

**Medical Disclaimer**: MediVault is a data storage and management system. It is not intended to diagnose, treat, cure, or prevent any disease. Always consult with qualified healthcare professionals for medical advice and treatment decisions.

**Privacy Notice**: Your medical data privacy is our highest priority. All data is encrypted and access is strictly controlled according to your preferences and applicable healthcare privacy laws.