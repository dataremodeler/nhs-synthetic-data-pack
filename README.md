# DataRemodeler INTERWEAVE Demo Pack

A free, synthetic NHS data pack for testing with [Synanetics INTERWEAVE FHIR Appliance](https://github.com/SynaneticsLtd/fhir-appliance-quickstart).

## What's in the box

- 10,000 synthetic NHS patients (FHIR R4 UK Core format)
- FHIR R4 resources: Patient, Encounter, Condition, Observation, Procedure, Medication, AllergyIntolerance
- HL7v2 messages: ADT^A01 (admission), ADT^A03 (discharge), ORU^R01 (lab results)
- SUS (Secondary Uses Service) submissions: APC, Outpatient, ECDS attendance records
- FHIR Linkage resources for multi-org patient crosswalk testing (coming soon)
- All data is 100% synthetic — no real patient data, no PII

## Quick start

### Prerequisites

- [Synanetics FHIR Appliance quickstart](https://github.com/SynaneticsLtd/fhir-appliance-quickstart) running locally
- `psql` or a Postgres client (DBeaver, TablePlus, etc.)
- `curl` or Postman

### Connect to the live database (Option 1 — direct Postgres)

Connect to our public read-only NHS demo database:

```
Host:     db-open-demo-do-user-25666328-0.l.db.ondigitalocean.com
Port:     25060
Database: dr_open_sim_demo_nhs
User:     dr_open_nhs_readonly
Password: OpenDemoNHS2026!
SSL:      required
```

psql:
```bash
psql "postgresql://dr_open_nhs_readonly:OpenDemoNHS2026!@db-open-demo-do-user-25666328-0.l.db.ondigitalocean.com:25060/dr_open_sim_demo_nhs?sslmode=require"
```

### Connect via FHIR R4 API (Option 2 — no Postgres needed)

Public FHIR R4 endpoint (no auth):

```
Base: https://sagereporting.dataremodeler.com/fhir/r4/nhs

GET /fhir/r4/nhs/Patient?_count=10
GET /fhir/r4/nhs/Condition?_count=50
GET /fhir/r4/nhs/metadata
```

### Load data into your FHIR Appliance (Option 3 — full import)

```bash
# Clone this repo
git clone https://github.com/dataremodeler/interweave-demo-pack
cd interweave-demo-pack

# Run the import script (requires FHIR Appliance running at localhost:8300)
bash scripts/import.sh
```

## Database schemas

| Schema | Contents |
|---|---|
| `fhir_r4.resources` | FHIR R4 JSON resources (resourceType, id, resource JSONB) |
| `hl7v2.messages` | HL7v2 pipe-delimited messages (message_type, content) |
| `sus.submissions` | NHS SUS APC, Outpatient, and ECDS records |

## Sample queries

```sql
-- Count by resource type
SELECT resource_type, COUNT(*) FROM fhir_r4.resources GROUP BY resource_type ORDER BY count DESC;

-- Get 10 patients as FHIR JSON
SELECT resource FROM fhir_r4.resources WHERE resource_type = 'Patient' LIMIT 10;

-- HL7v2 message types
SELECT message_type, COUNT(*) FROM hl7v2.messages GROUP BY message_type;
```

## Roadmap

- [ ] FHIR STU3 Care Connect resources (Synanetics INTERWEAVE format)
- [ ] FHIR Linkage resources for multi-org PIX crosswalk
- [ ] HL7v2 ADT^A08 demographic update messages for EMPI testing
- [ ] MODS v1.0.5 social care records (deadline: 1 July 2026)
- [ ] Import script for localhost:8300 FHIR Appliance
- [ ] USA demo pack (coming soon)

## About

Built by [DataRemodeler](https://dataremodeler.com) — synthetic clinical data platform for NHS and US health systems.
Contact: hello@dataremodeler.com
