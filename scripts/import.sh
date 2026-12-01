#!/usr/bin/env bash
# Data Remodeler NHS Synthetic Data Pack — FHIR Appliance import script
# Requires: Synanetics FHIR Appliance quickstart running at localhost:8300
# See: https://github.com/SynaneticsLtd/fhir-appliance-quickstart

set -euo pipefail

FHIR_ENDPOINT="${FHIR_ENDPOINT:-http://localhost:8300}"
FHIR_PATH="${FHIR_PATH:-/fhir/r4}"
SOURCE_API="https://sagereporting.dataremodeler.com/fhir/r4/nhs"
PATIENT_COUNT="${PATIENT_COUNT:-50}"

BOLD="\033[1m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
RESET="\033[0m"

echo -e "${BOLD}Data Remodeler NHS Synthetic Data Pack — Import${RESET}"
echo -e "Target:  ${FHIR_ENDPOINT}${FHIR_PATH}"
echo -e "Source:  ${SOURCE_API}"
echo -e "Patients: ${PATIENT_COUNT}"
echo ""

# Check FHIR Appliance is reachable
if ! curl -sf "${FHIR_ENDPOINT}/health" > /dev/null 2>&1 && \
   ! curl -sf "${FHIR_ENDPOINT}${FHIR_PATH}/metadata" > /dev/null 2>&1; then
  echo -e "${YELLOW}Warning: Could not reach ${FHIR_ENDPOINT}. Is the FHIR Appliance running?${RESET}"
  echo "Run: docker-compose up -d (in fhir-appliance-quickstart directory)"
  exit 1
fi

echo -e "${BOLD}Step 1: Fetching synthetic patients from DataRemodeler demo API...${RESET}"
PATIENTS=$(curl -sf "${SOURCE_API}/Patient?_count=${PATIENT_COUNT}&_format=json" \
  | python3 -c "
import json, sys
bundle = json.load(sys.stdin)
entries = bundle.get('entry', [])
for e in entries:
    print(json.dumps(e.get('resource', {})))
")
PATIENT_IDS=$(echo "$PATIENTS" | python3 -c "import json,sys; [print(json.loads(l).get('id','')) for l in sys.stdin]" | grep -v '^$')
COUNT=$(echo "$PATIENT_IDS" | wc -l | tr -d ' ')
echo -e "  Fetched ${COUNT} patients"

echo -e "${BOLD}Step 2: Posting patients to FHIR Appliance...${RESET}"
LOADED=0
FAILED=0
while IFS= read -r resource; do
  RES_TYPE=$(echo "$resource" | python3 -c "import json,sys; print(json.load(sys.stdin).get('resourceType','Unknown'))" 2>/dev/null)
  RES_ID=$(echo "$resource" | python3 -c "import json,sys; print(json.load(sys.stdin).get('id',''))" 2>/dev/null)
  HTTP=$(curl -sf -o /dev/null -w "%{http_code}" \
    -X PUT "${FHIR_ENDPOINT}${FHIR_PATH}/${RES_TYPE}/${RES_ID}" \
    -H "Content-Type: application/fhir+json" \
    -d "$resource" 2>/dev/null || echo "000")
  if [[ "$HTTP" =~ ^2 ]]; then
    LOADED=$((LOADED + 1))
  else
    FAILED=$((FAILED + 1))
    echo "  Warning: ${RES_TYPE}/${RES_ID} returned HTTP ${HTTP}"
  fi
done <<< "$PATIENTS"
echo -e "  ${GREEN}Loaded: ${LOADED} | Failed: ${FAILED}${RESET}"

echo -e "${BOLD}Step 3: Fetching related clinical resources...${RESET}"
for RESOURCE_TYPE in Encounter Condition Observation Procedure MedicationStatement AllergyIntolerance; do
  RESOURCES=$(curl -sf "${SOURCE_API}/${RESOURCE_TYPE}?_count=500&_format=json" \
    | python3 -c "
import json, sys
bundle = json.load(sys.stdin)
for e in bundle.get('entry', []):
    print(json.dumps(e.get('resource', {})))
" 2>/dev/null || echo "")
  if [ -z "$RESOURCES" ]; then
    echo "  ${RESOURCE_TYPE}: none returned"
    continue
  fi
  RES_COUNT=0
  while IFS= read -r resource; do
    RES_ID=$(echo "$resource" | python3 -c "import json,sys; print(json.load(sys.stdin).get('id',''))" 2>/dev/null)
    curl -sf -o /dev/null -w "" \
      -X PUT "${FHIR_ENDPOINT}${FHIR_PATH}/${RESOURCE_TYPE}/${RES_ID}" \
      -H "Content-Type: application/fhir+json" \
      -d "$resource" 2>/dev/null && RES_COUNT=$((RES_COUNT + 1)) || true
  done <<< "$RESOURCES"
  echo -e "  ${GREEN}${RESOURCE_TYPE}: ${RES_COUNT} loaded${RESET}"
done

echo -e "${BOLD}Step 4: Fetching and posting FHIR Linkage resources (multi-org PIX crosswalk)...${RESET}"
LINKAGE_RESOURCES=$(curl -sf "${SOURCE_API}/Linkage?_count=500&_format=json" \
  | python3 -c "
import json, sys
bundle = json.load(sys.stdin)
for e in bundle.get('entry', []):
    print(json.dumps(e.get('resource', {})))
" 2>/dev/null || echo "")

if [ -z "$LINKAGE_RESOURCES" ]; then
  echo -e "  ${YELLOW}Linkage: none returned from source API${RESET}"
else
  LINK_LOADED=0
  LINK_FAILED=0
  while IFS= read -r resource; do
    [ -z "$resource" ] && continue
    RES_ID=$(echo "$resource" | python3 -c "import json,sys; print(json.load(sys.stdin).get('id',''))" 2>/dev/null)

    # POST to main FHIR R4 endpoint
    HTTP=$(curl -sf -o /dev/null -w "%{http_code}" \
      -X PUT "${FHIR_ENDPOINT}${FHIR_PATH}/Linkage/${RES_ID}" \
      -H "Content-Type: application/fhir+json" \
      -d "$resource" 2>/dev/null || echo "000")
    if [[ "$HTTP" =~ ^2 ]]; then
      LINK_LOADED=$((LINK_LOADED + 1))
    else
      LINK_FAILED=$((LINK_FAILED + 1))
      echo "  Warning: Linkage/${RES_ID} returned HTTP ${HTTP}"
    fi

    # PIX endpoint stub — R4 Linkage POST to Synanetics PIX layer (STU3 format is #239)
    # POST "${FHIR_ENDPOINT}/pix/fhir/stu3/Linkage" is tracked in issue #239
    # For now, the R4 PUT above is the operative step.
  done <<< "$LINKAGE_RESOURCES"
  echo -e "  ${GREEN}Linkage: ${LINK_LOADED} loaded | ${LINK_FAILED} failed${RESET}"
  echo -e "  ${YELLOW}Note: STU3 PIX format (/pix/fhir/stu3/Linkage) tracked in issue #239${RESET}"
fi

echo ""
echo -e "${BOLD}Import complete.${RESET}"
echo -e "  Patients loaded: ${LOADED}"
echo -e "  Query your FHIR Appliance:"
echo -e "    curl ${FHIR_ENDPOINT}${FHIR_PATH}/Patient?_count=5"
echo -e "    curl ${FHIR_ENDPOINT}${FHIR_PATH}/Linkage?_count=5"
echo ""
echo -e "  Questions? hello@dataremodeler.com"
