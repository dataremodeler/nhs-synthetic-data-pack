# Data Remodeler NHS Synthetic Data Pack

A free, synthetic NHS data pack for testing FHIR R4, HL7v2 and patient linkage integrations. Includes an import script for the [Synanetics FHIR Appliance](https://github.com/SynaneticsLtd/fhir-appliance-quickstart).

## What's in the box

- 10,000 synthetic NHS patients (FHIR R4 UK Core format)
- FHIR R4 resources: Patient, Encounter, Condition, Observation, Procedure, Medication, AllergyIntolerance
- HL7v2 messages: ADT^A01 (admission), ADT^A03 (discharge), ORU^R01 (lab results)
- SUS (Secondary Uses Service) submissions: APC, Outpatient, ECDS attendance records
- FHIR Linkage resources for multi-org patient crosswalk testing (live — use `import.sh` Step 4)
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
git clone https://github.com/dataremodeler/nhs-synthetic-data-pack
cd nhs-synthetic-data-pack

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

## FHIR Appliance quickstart

The import script (`scripts/import.sh`) loads patients and clinical resources directly into your FHIR Appliance:

```bash
# 1. Start the Synanetics FHIR Appliance
git clone https://github.com/SynaneticsLtd/fhir-appliance-quickstart
cd fhir-appliance-quickstart && docker-compose up -d

# 2. Import Data Remodeler synthetic patients
cd ../nhs-synthetic-data-pack
bash scripts/import.sh
# → Loads 50 patients + Encounter/Condition/Observation/Procedure
# → Prints summary: N patients loaded

# 3. Query your populated Appliance
curl http://localhost:8300/fhir/r4/Patient?_count=5
```

Override defaults:
```bash
FHIR_ENDPOINT=http://localhost:8300 PATIENT_COUNT=100 bash scripts/import.sh
```

### Multi-org PIX crosswalk (now live)

FHIR Linkage resources for cross-org patient resolution are now included. The import script (`scripts/import.sh` Step 4) fetches and POSTs them to your FHIR Appliance.

Each synthetic patient appears in 2–4 organisations (acute, community, GP, social care) with consistent NHS Numbers but org-specific MRNs — the exact scenario needed to test EMPI duplicate detection.

```
PUT /fhir/r4/Linkage/{id}          ← R4 Linkage (now live)
POST /pix/fhir/stu3/Linkage        ← STU3 PIX format (issue #239, coming next)
```

### Coming: MODS v1.0.5 social care records

MODS (Minimum Operational Data Standard for Adult Social Care) records are in development. Once available they can be run through Synanetics' `$transform` StructureMap operation to validate the MODS → FHIR pipeline.

## Roadmap

- [x] FHIR R4 UK Core patient cohort (10,000 patients, live now)
- [x] HL7v2 ADT^A01/A03/ORU^R01 messages
- [x] SUS APC/OP/ECDS submissions
- [x] Import script for localhost:8300 FHIR Appliance
- [x] FHIR Linkage resources for multi-org PIX crosswalk ([#237](https://github.com/dataremodeler/sim-hospital/issues/237))
- [ ] HL7v2 ADT^A08 demographic update messages for EMPI testing ([#249](https://github.com/dataremodeler/sim-hospital/issues/249))
- [ ] FHIR STU3 Care Connect resources ([#245](https://github.com/dataremodeler/sim-hospital/issues/245))
- [ ] MODS v1.0.5 social care records ([#242](https://github.com/dataremodeler/sim-hospital/issues/242))
- [ ] USA demo pack (Tuva Input Layer + FHIR R4)

## About

Built by [DataRemodeler](https://dataremodeler.com) — synthetic clinical data platform for NHS and US health systems.
Contact: hello@dataremodeler.com
