\echo 'GreenChit database checks for claim ID' :claim_id

\echo '1. Claim row (expected: correct claimant/category/amount/status for the scenario)'
SELECT id, claimant, category, amount_lkr, status, description
FROM claims
WHERE id = :claim_id;

\echo '2. Receipt rows (expected: each uploaded receipt has a non-NULL blob_url and size_bytes)'
SELECT id, claim_id, filename, blob_url IS NOT NULL AS blob_url_present, size_bytes
FROM receipts
WHERE claim_id = :claim_id
ORDER BY id;

\echo '3. Receipt completeness summary (expected: null_blob_urls = 0)'
SELECT count(*) AS receipt_count,
       count(*) FILTER (WHERE blob_url IS NULL) AS null_blob_urls
FROM receipts
WHERE claim_id = :claim_id;

\echo '4. Approval rows (expected roles depend on the scenario)'
SELECT id, claim_id, approver_role, approver, approved_at
FROM approvals
WHERE claim_id = :claim_id
ORDER BY id;

\echo '5. Audit trail (expected state changes and correct actor/reason)'
SELECT id, claim_id, at, actor, from_state, to_state, reason
FROM audit_log
WHERE claim_id = :claim_id
ORDER BY id;

\echo '6. Audit transition count and last state'
SELECT count(*) AS audit_rows,
       (SELECT to_state FROM audit_log WHERE claim_id = :claim_id ORDER BY id DESC LIMIT 1) AS last_audit_state
FROM audit_log
WHERE claim_id = :claim_id;
