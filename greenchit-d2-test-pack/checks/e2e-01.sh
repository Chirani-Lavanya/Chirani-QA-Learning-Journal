#!/usr/bin/env bash
# E2E-01: Standard Meals claim. Creates a fresh claim on every run.
# Payroll export is global and is disabled unless explicitly confirmed.

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"
check_dependencies

: "${RECEIPT_1:?Set RECEIPT_1 to a real JPG/PNG receipt path}"
: "${RECEIPT_2:?Set RECEIPT_2 to a second real JPG/PNG receipt path}"
[[ -f "$RECEIPT_1" ]] || { echo "Receipt 1 not found: $RECEIPT_1"; exit 1; }
[[ -f "$RECEIPT_2" ]] || { echo "Receipt 2 not found: $RECEIPT_2"; exit 1; }

read -rsp "Password for acct-claimant-01: " CLAIMANT_PASSWORD; echo
read -rsp "Password for acct-manager-01: " MANAGER_PASSWORD; echo
CLAIMANT_TOKEN="$(get_token acct-claimant-01 "$CLAIMANT_PASSWORD")"
MANAGER_TOKEN="$(get_token acct-manager-01 "$MANAGER_PASSWORD")"
unset CLAIMANT_PASSWORD MANAGER_PASSWORD

TMP_HEADERS="$(mktemp)"
TMP_BODY="$(mktemp)"
trap 'rm -f "$TMP_HEADERS" "$TMP_BODY"' EXIT
export TMP_HEADERS TMP_BODY

echo "1) Create Meals claim"
CREATE_BODY="$(jq -n --arg date "$(date +%F)" \
  '{category:"Meals", date:$date, amountLkr:12500, description:"QA-S5-E2E01 standard Meals claim"}')"
STATUS=$(api_request POST "$API_BASE/claims" "$CLAIMANT_TOKEN" "$CREATE_BODY" )
[[ "$STATUS" == "201" ]] || { echo "Create failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }
CLAIM_ID="$(jq -er '.id' "$TMP_BODY")"
echo "Created claim ID: $CLAIM_ID"
jq . "$TMP_BODY"

echo "2) Upload receipt 1"
STATUS=$(curl -sS -X POST "$API_BASE/claims/$CLAIM_ID/receipts" \
  -H "Authorization: Bearer $CLAIMANT_TOKEN" \
  -F "file=@$RECEIPT_1" -D "$TMP_HEADERS" -o "$TMP_BODY" -w '%{http_code}')
[[ "$STATUS" == "201" ]] || { echo "Receipt 1 upload failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }
echo "HTTP $STATUS"; grep -i '^x-request-id:' "$TMP_HEADERS" || true; jq . "$TMP_BODY"

echo "3) Upload receipt 2"
STATUS=$(curl -sS -X POST "$API_BASE/claims/$CLAIM_ID/receipts" \
  -H "Authorization: Bearer $CLAIMANT_TOKEN" \
  -F "file=@$RECEIPT_2" -D "$TMP_HEADERS" -o "$TMP_BODY" -w '%{http_code}')
[[ "$STATUS" == "201" ]] || { echo "Receipt 2 upload failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }
echo "HTTP $STATUS"; grep -i '^x-request-id:' "$TMP_HEADERS" || true; jq . "$TMP_BODY"

echo "4) Submit claim"
STATUS=$(api_request POST "$API_BASE/claims/$CLAIM_ID/submit" "$CLAIMANT_TOKEN" '{}' )
[[ "$STATUS" == "200" ]] || { echo "Submit failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }
[[ "$(jq -r '.status' "$TMP_BODY")" == "Submitted" ]] || { echo "Unexpected submit body"; cat "$TMP_BODY"; exit 1; }
jq . "$TMP_BODY"

echo "5) Line Manager approval"
STATUS=$(api_request POST "$API_BASE/claims/$CLAIM_ID/approve" "$MANAGER_TOKEN" '{}' )
[[ "$STATUS" == "200" ]] || { echo "Manager approval failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }
[[ "$(jq -r '.status' "$TMP_BODY")" == "Approved" ]] || { echo "Expected Approved; got: $(jq -r '.status' "$TMP_BODY")"; cat "$TMP_BODY"; exit 1; }
jq . "$TMP_BODY"

echo "Claim $CLAIM_ID is Approved."
echo "UI checks: open http://localhost:3000 and capture Draft, Submitted and Approved screens."
echo "DB checks: docker exec -i greenchit-db psql -U greenchit -d greenchit -v claim_id=$CLAIM_ID < checks/db-checks.sql"

if [[ "${CONFIRM_GLOBAL_EXPORT:-NO}" == "YES" ]]; then
  echo "WARNING: payroll export processes ALL currently Approved claims."
  read -rp "Type EXPORT-ALL to continue: " CONFIRM
  [[ "$CONFIRM" == "EXPORT-ALL" ]] || { echo "Export cancelled."; exit 0; }
  read -rsp "Password for acct-finance-01: " FINANCE_PASSWORD; echo
  FINANCE_TOKEN="$(get_token acct-finance-01 "$FINANCE_PASSWORD")"
  unset FINANCE_PASSWORD
  CSV_FILE="e2e-01-payroll-${CLAIM_ID}.csv"
  STATUS=$(curl -sS -X GET "$API_BASE/exports/payroll" \
    -H "Authorization: Bearer $FINANCE_TOKEN" \
    -D "$TMP_HEADERS" -o "$CSV_FILE" -w '%{http_code}')
  [[ "$STATUS" == "200" ]] || { echo "Export failed: HTTP $STATUS"; cat "$CSV_FILE"; exit 1; }
  echo "Export HTTP $STATUS; saved $CSV_FILE"
  grep -q "^${CLAIM_ID}," "$CSV_FILE" || { echo "Claim ID not found in export CSV"; exit 1; }
  echo "Claim $CLAIM_ID found in CSV."
  echo "Verify Paid status using db-checks.sql."
else
  echo "Payroll export was NOT run. To allow global export, rerun with CONFIRM_GLOBAL_EXPORT=YES after checking other Approved claims."
fi
