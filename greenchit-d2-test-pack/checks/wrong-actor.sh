#!/usr/bin/env bash
# Creates a Travel claim and verifies invalid approval attempts.
# The claim remains Submitted after the negative checks.

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"
check_dependencies

: "${RECEIPT_1:?Set RECEIPT_1 to a real JPG/PNG receipt path}"
[[ -f "$RECEIPT_1" ]] || { echo "Receipt not found: $RECEIPT_1"; exit 1; }

read -rsp "Password for acct-claimant-01: " CLAIMANT_PASSWORD; echo
read -rsp "Password for acct-finance-01: " FINANCE_PASSWORD; echo
CLAIMANT_TOKEN="$(get_token acct-claimant-01 "$CLAIMANT_PASSWORD")"
FINANCE_TOKEN="$(get_token acct-finance-01 "$FINANCE_PASSWORD")"
unset CLAIMANT_PASSWORD FINANCE_PASSWORD

TMP_HEADERS="$(mktemp)"
TMP_BODY="$(mktemp)"
trap 'rm -f "$TMP_HEADERS" "$TMP_BODY"' EXIT
export TMP_HEADERS TMP_BODY

CREATE_BODY="$(jq -n --arg date "$(date +%F)" \
  '{category:"Travel", date:$date, amountLkr:60000, description:"QA-S5 wrong actor and approval order"}')"
STATUS=$(api_request POST "$API_BASE/claims" "$CLAIMANT_TOKEN" "$CREATE_BODY" )
[[ "$STATUS" == "201" ]] || { echo "Create failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }
CLAIM_ID="$(jq -er '.id' "$TMP_BODY")"
echo "Created claim ID: $CLAIM_ID"

STATUS=$(curl -sS -X POST "$API_BASE/claims/$CLAIM_ID/receipts" \
  -H "Authorization: Bearer $CLAIMANT_TOKEN" \
  -F "file=@$RECEIPT_1" -D "$TMP_HEADERS" -o "$TMP_BODY" -w '%{http_code}')
[[ "$STATUS" == "201" ]] || { echo "Receipt upload failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }

STATUS=$(api_request POST "$API_BASE/claims/$CLAIM_ID/submit" "$CLAIMANT_TOKEN" '{}' )
[[ "$STATUS" == "200" ]] || { echo "Submit failed: HTTP $STATUS"; cat "$TMP_BODY"; exit 1; }

echo "Check 1: Finance attempts approval before Line Manager (expect 409)"
STATUS=$(api_request POST "$API_BASE/claims/$CLAIM_ID/approve" "$FINANCE_TOKEN" '{}' )
[[ "$STATUS" == "409" ]] || { echo "FAIL: expected 409, received $STATUS"; cat "$TMP_BODY"; exit 1; }
[[ "$(jq -r '.error' "$TMP_BODY")" == "invalid_order" ]] || { echo "FAIL: unexpected error body"; cat "$TMP_BODY"; exit 1; }
echo "PASS: HTTP 409 invalid_order"; jq . "$TMP_BODY"

echo "Check 2: Claimant attempts to approve own claim (expect 403)"
STATUS=$(api_request POST "$API_BASE/claims/$CLAIM_ID/approve" "$CLAIMANT_TOKEN" '{}' )
[[ "$STATUS" == "403" ]] || { echo "FAIL: expected 403, received $STATUS"; cat "$TMP_BODY"; exit 1; }
[[ "$(jq -r '.error' "$TMP_BODY")" == "forbidden" ]] || { echo "FAIL: unexpected error body"; cat "$TMP_BODY"; exit 1; }
echo "PASS: HTTP 403 forbidden"; jq . "$TMP_BODY"

echo "Negative checks passed for claim $CLAIM_ID. Claim should remain Submitted with no approval rows."
echo "Run DB checks: docker exec -i greenchit-db psql -U greenchit -d greenchit -v claim_id=$CLAIM_ID < checks/db-checks.sql"
