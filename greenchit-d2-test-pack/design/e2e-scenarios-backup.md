# GreenChit — End-to-End Scenario Suite

**Prepared by:** Chirani  
**Session:** 5 – Day 4  
**Deliverable:** 2 – End-to-End Scenario Suite  
**Test basis:** GreenChit Day 4 Challenge Brief and synthetic practice build 0.4.2  
**Execution status:** Test design prepared. Results remain Not Run until each scenario is executed and evidence is captured.

## 1. Test environment and accounts

| Item | Value |
|---|---|
| UI | `http://localhost:3000` |
| API base | `http://localhost:3000/api` |
| Token endpoint | `http://localhost:8081/realms/greenchit/protocol/openid-connect/token` |
| Database | PostgreSQL database `greenchit`, container `greenchit-db` |
| Build | 0.4.2 (confirm using `GET /api/health`) |

| Synthetic account | Role | Responsibility |
|---|---|---|
| `acct-claimant-01` | Claimant | Creates, edits and submits own claims |
| `acct-manager-01` | Line Manager | Reviews claims submitted by `acct-claimant-01` |
| `acct-finance-01` | Finance | Provides Finance approval and exports payroll |
| `acct-director-01` | Director | Line manager of `acct-manager-01`; Director approval |

Passwords are supplied locally at runtime and are not stored in this test pack.

## 2. API and database reference

| Action | Method and endpoint | Expected success |
|---|---|---:|
| Login | `POST /api/auth/login` | 200 |
| Create claim | `POST /api/claims` | 201 |
| View claim | `GET /api/claims/{id}` | 200 |
| Edit Draft claim | `PUT /api/claims/{id}` | 200 |
| Upload receipt | `POST /api/claims/{id}/receipts` | 201 |
| Submit claim | `POST /api/claims/{id}/submit` | 200 |
| Approve claim | `POST /api/claims/{id}/approve` | 200 |
| Reject claim | `POST /api/claims/{id}/reject` | 200 |
| Request more information | `POST /api/claims/{id}/request-info` | 200 |
| View audit | `GET /api/claims/{id}/audit` | 200 |
| Payroll export | `GET /api/exports/payroll` | 200, CSV response |
| Health | `GET /api/health` | 200 |

Database tables and useful columns:
- `claims(id, claimant, category, claim_date, amount_lkr, description, status, created_at, updated_at)`
- `receipts(id, claim_id, filename, blob_url, size_bytes, created_at)`
- `approvals(id, claim_id, approver_role, approver, approved_at)`
- `audit_log(id, claim_id, at, actor, from_state, to_state, reason)`

Every API response should have an `x-request-id` header. Capture it with the response as evidence.

## 3. Scenario overview

| ID | Scenario | Actors | Decision rule | Transitions |
|---|---|---|---|---|
| E2E-01 | Standard Meals claim, LKR 12,500 | Claimant, Line Manager, Finance | CR1 – Line Manager only | Draft → Submitted → Approved → Paid |
| E2E-02 | Travel claim over LKR 50,000, LKR 60,000 | Claimant, Line Manager, Finance | CR2 – Line Manager + Finance | Submitted → Submitted → Approved → Paid |
| E2E-03 | Request information, edit and resubmit | Claimant, Line Manager | CR1 – Line Manager only | Submitted → Draft → Submitted → Approved |
| E2E-04 | Reject claim and verify audit / payroll exclusion | Claimant, Line Manager, Finance | CR1 – Line Manager only | Submitted → Rejected |
| E2E-05 | Manager's non-Travel claim, LKR 12,500 | Manager/Claimant, Director | CR3 – Line Manager + Director | Draft → Submitted → Submitted → Approved |
| E2E-06 | Manager's Travel claim, LKR 60,000 | Manager/Claimant, Director, Finance | CR4 – Line Manager + Finance + Director | Draft → Submitted → Submitted → Submitted → Approved |

**Note:** E2E-05 and E2E-06 use `acct-manager-01` as the claimant. The Director account is configured as this manager's line manager. Confirm the recorded approval roles and actors in the API response and database.

## 4. Detailed scenarios and three-layer checks

### E2E-01 — Standard Meals claim

**Test data:** `acct-claimant-01`; Meals; LKR 12,500; two JPG/PNG receipts; description `QA-S5-E2E01 standard Meals claim`.

| Scenario | Step | Actor (account) | Action / data | UI check | API check (method, URL, status, key field) | DB check (SQL + expected value) | Evidence |
|---|---:|---|---|---|---|---|---|
| E2E-01 | 1 | Claimant (`acct-claimant-01`) | Create Meals claim, LKR 12,500, valid date and description | New claim appears with Draft badge | `POST /api/claims` → 201; `status = Draft`; capture `id` | `SELECT status FROM claims WHERE id = :id;` → `Draft`; audit row has `to_state = Draft` | Draft screen, JSON, request ID, SQL |
| E2E-01 | 2 | Claimant (`acct-claimant-01`) | Upload two valid receipt files | Both receipts appear on claim | `POST /api/claims/{id}/receipts` twice → 201 each; `claimId` matches claim | `SELECT count(*) FROM receipts WHERE claim_id=:id;` → 2; `blob_url IS NOT NULL` for both | Receipt list, responses, SQL |
| E2E-01 | 3 | Claimant (`acct-claimant-01`) | Submit claim | Badge changes to Submitted; confirmation message shown | `POST /api/claims/{id}/submit` → 200; `status = Submitted` | Claim status `Submitted`; audit row `Draft → Submitted`, actor claimant | Submitted badge, response, audit SQL |
| E2E-01 | 4 | Line Manager (`acct-manager-01`) | Approve claim | Badge changes to Approved | `POST /api/claims/{id}/approve` → 200; `status = Approved`; `pendingApprovals` empty | Approval row `approver_role = line_manager`, approver manager; claim status `Approved`; audit `Submitted → Approved` | Manager screen, response, approval/audit SQL |
| E2E-01 | 5 | Finance (`acct-finance-01`) | Export payroll after checking no unrelated Approved claims will be affected | CSV downloads; target claim appears in CSV | `GET /api/exports/payroll` → 200; `Content-Type` is CSV; target claim ID appears in CSV | Claim status becomes `Paid`; audit `Approved → Paid`, actor Finance | CSV, Finance screen, response headers, SQL |

**Important:** The payroll export endpoint exports every Approved claim. Check for unrelated Approved claims before Step 5. Do not run this step if it would affect unrelated test data.

### E2E-02 — Travel claim over LKR 50,000

**Test data:** `acct-claimant-01`; Travel; LKR 60,000; at least one valid receipt; description `QA-S5-E2E02 Travel over threshold`.

| Scenario | Step | Actor (account) | Action / data | UI check | API check (method, URL, status, key field) | DB check (SQL + expected value) | Evidence |
|---|---:|---|---|---|---|---|---|
| E2E-02 | 1 | Claimant (`acct-claimant-01`) | Create Travel claim for LKR 60,000 and upload receipt | Draft claim and receipt are visible | `POST /api/claims` → 201; receipt upload → 201 | Claim Draft; receipt row has non-NULL `blob_url` | Form, receipt, responses |
| E2E-02 | 2 | Claimant (`acct-claimant-01`) | Submit claim | Badge shows Submitted | `POST /api/claims/{id}/submit` → 200; status Submitted | Audit `Draft → Submitted` | Badge, response, SQL |
| E2E-02 | 3 | Finance (`acct-finance-01`) | Attempt Finance approval before manager approval | UI should show an approval/order error if action is available | `POST /api/claims/{id}/approve` → 409; `error = invalid_order`; message says line manager must approve first | No Finance approval row should be inserted; claim remains Submitted | Error message, response, SQL |
| E2E-02 | 4 | Line Manager (`acct-manager-01`) | Approve claim | Approval recorded; claim remains Submitted with Finance pending | `POST /api/claims/{id}/approve` → 200; status Submitted; pending includes Finance | Approval row for `line_manager`; no Finance row yet; audit `Submitted → Submitted` | Manager response, pending list, SQL |
| E2E-02 | 5 | Finance (`acct-finance-01`) | Approve claim | Badge changes to Approved | `POST /api/claims/{id}/approve` → 200; status Approved; pending approvals empty | Finance approval row exists; status Approved; audit `Submitted → Approved` | Finance response, badge, SQL |
| E2E-02 | 6 | Finance (`acct-finance-01`) | Export payroll after checking global export impact | CSV contains target claim | `GET /api/exports/payroll` → 200 CSV; target claim ID appears | Status Paid; audit `Approved → Paid` by Finance | CSV, SQL |

### E2E-03 — Request more information, edit and resubmit

**Test data:** `acct-claimant-01`; Meals; LKR 12,500; valid receipt; description `QA-S5-E2E03 initial description`.

| Scenario | Step | Actor (account) | Action / data | UI check | API check (method, URL, status, key field) | DB check (SQL + expected value) | Evidence |
|---|---:|---|---|---|---|---|---|
| E2E-03 | 1 | Claimant (`acct-claimant-01`) | Create claim, upload receipt and submit | Claim shows Submitted | Create → 201; receipt → 201; submit → 200 Submitted | Claim Submitted; receipt has non-NULL blob URL; audit Draft → Submitted | Screenshots, responses, SQL |
| E2E-03 | 2 | Line Manager (`acct-manager-01`) | Request more information with a clear note | Claim returns to Draft; note/message visible if UI displays it | `POST /api/claims/{id}/request-info` → 200; `status = Draft` | Claim Draft; approvals for claim deleted; audit Submitted → Draft with reason/note | Manager response, Draft badge, SQL |
| E2E-03 | 3 | Claimant (`acct-claimant-01`) | Edit description while Draft | Updated description appears | `PUT /api/claims/{id}` → 200; description equals updated value | `claims.description` equals updated text; status remains Draft | Edit screen, response, SQL |
| E2E-03 | 4 | Claimant (`acct-claimant-01`) | Resubmit the claim | Badge changes to Submitted | `POST /api/claims/{id}/submit` → 200; status Submitted | Claim Submitted; a new Draft → Submitted audit row exists | Badge, response, SQL |
| E2E-03 | 5 | Line Manager (`acct-manager-01`) | Approve resubmitted claim | Badge changes to Approved | `POST /api/claims/{id}/approve` → 200; status Approved | New line_manager approval exists; status Approved; audit Submitted → Approved | Manager screen, response, SQL |

### E2E-04 — Rejected claim, audit reason and payroll exclusion

**Test data:** `acct-claimant-01`; Meals; LKR 12,500; valid receipt; rejection reason `Receipt details do not support the claimed amount`.

| Scenario | Step | Actor (account) | Action / data | UI check | API check (method, URL, status, key field) | DB check (SQL + expected value) | Evidence |
|---|---:|---|---|---|---|---|---|
| E2E-04 | 1 | Claimant (`acct-claimant-01`) | Create claim, upload receipt and submit | Claim shows Submitted | Create → 201; upload → 201; submit → 200 | Claim Submitted; audit Draft → Submitted | Screenshots, responses, SQL |
| E2E-04 | 2 | Line Manager (`acct-manager-01`) | Reject with the specified reason | Badge changes to Rejected; reason shown in claim/audit view | `POST /api/claims/{id}/reject` → 200; `status = Rejected` | Claim Rejected; audit row Submitted → Rejected; reason matches submitted text | Rejection screen, response, audit query |
| E2E-04 | 3 | Finance (`acct-finance-01`) | Verify rejected claim is not eligible for payroll export | Rejected claim must not appear in payroll CSV | If export is run, `GET /api/exports/payroll` → 200 CSV; target ID must be absent | Claim remains Rejected; no Approved → Paid audit transition for this claim | CSV search for ID, claim detail, SQL |

**Important:** Payroll export is global and changes all Approved claims to Paid. Check for unrelated Approved claims before running Step 3. If unsafe, record the export check as Blocked and verify the claim remains Rejected in the database.

### E2E-05 — Manager's non-Travel claim (CR3)

**Test data:** `acct-manager-01` as claimant; Meals; LKR 12,500; valid receipt; description `QA-S5-E2E05 manager Meals claim`.

| Scenario | Step | Actor (account) | Action / data | UI check | API check (method, URL, status, key field) | DB check (SQL + expected value) | Evidence |
|---|---:|---|---|---|---|---|---|
| E2E-05 | 1 | Manager/Claimant (`acct-manager-01`) | Create Meals claim and upload receipt | Draft claim appears under manager's claims | Create → 201; receipt → 201 | Claimant `acct-manager-01`; status Draft; receipt blob URL non-NULL | UI, responses, SQL |
| E2E-05 | 2 | Manager/Claimant (`acct-manager-01`) | Submit claim | Badge shows Submitted | Submit → 200; status Submitted | Audit Draft → Submitted, actor manager | Badge, response, SQL |
| E2E-05 | 3 | Director (`acct-director-01`) | Perform the approval action required for the manager's reporting line | Approval recorded; inspect displayed role and pending approvals | Approve → 200; inspect `approvalsRecorded` and `pendingApprovals` | Verify approval row role/actor. The build may allow the Director to satisfy the line_manager role because Director is the manager's configured line manager | Director UI, response, SQL |
| E2E-05 | 4 | Director (`acct-director-01`) | If Director approval remains pending, approve the second required role | Claim changes to Approved when all required roles are recorded | Approve → 200; status Approved; pending empty | Both required role records exist (`line_manager`, `director`); audit ends Submitted → Approved | UI, response, approval rows, audit |

### E2E-06 — Manager's Travel claim (CR4)

**Test data:** `acct-manager-01` as claimant; Travel; LKR 60,000; valid receipt; description `QA-S5-E2E06 manager Travel claim`.

| Scenario | Step | Actor (account) | Action / data | UI check | API check (method, URL, status, key field) | DB check (SQL + expected value) | Evidence |
|---|---:|---|---|---|---|---|---|
| E2E-06 | 1 | Manager/Claimant (`acct-manager-01`) | Create Travel claim and upload receipt | Draft claim appears | Create → 201; receipt → 201 | Claim Draft; receipt blob URL non-NULL | UI, responses, SQL |
| E2E-06 | 2 | Manager/Claimant (`acct-manager-01`) | Submit claim | Badge shows Submitted | Submit → 200 | Audit Draft → Submitted | Badge, response, SQL |
| E2E-06 | 3 | Director (`acct-director-01`) | Complete the line_manager approval step for the manager's claim | Claim remains Submitted; other required approvals pending | Approve → 200; status Submitted; inspect pending approvals | Approval role `line_manager` recorded by Director, if confirmed by build behaviour | Response and approval row |
| E2E-06 | 4 | Finance (`acct-finance-01`) | Approve Travel claim | Claim remains Submitted if Director approval is still pending | Approve → 200; status Submitted; pending includes director | Finance approval row exists; audit Submitted → Submitted | Response and SQL |
| E2E-06 | 5 | Director (`acct-director-01`) | Complete Director approval | Badge changes to Approved | Approve → 200; status Approved; pending empty | Director approval row exists; claim Approved; audit Submitted → Approved | Response, badge, SQL |

**Export note for E2E-06:** If payroll export is required, run it only after checking global export impact. The export will change all Approved claims to Paid.

## 5. Wrong-actor and invalid-order checks

The runnable `checks/wrong-actor.sh` creates a Travel claim, uploads a receipt and submits it. It then checks:
1. Finance attempts approval before line-manager approval: expected HTTP 409 and `error = invalid_order`.
2. Claimant attempts to approve their own claim: expected HTTP 403 and `error = forbidden`.

The claim should remain Submitted and no approval row should be recorded for either rejected attempt.

## 6. Traceability matrix

| Requirement | Scenario(s) | State transition(s) | Decision rule |
|---|---|---|---|
| Claimant can create and submit a valid claim with receipt | E2E-01, E2E-02, E2E-03, E2E-04, E2E-05, E2E-06 | Draft → Submitted | CR1, CR2, CR3, CR4 |
| Standard non-Travel claim at/below threshold requires Line Manager approval | E2E-01, E2E-03, E2E-04 | Submitted → Approved | CR1 |
| Travel or high-value non-manager claim requires Finance after Line Manager | E2E-02 | Submitted → Submitted → Approved | CR2 |
| Request more information returns claim to Draft | E2E-03 | Submitted → Draft | CR1 |
| Claimant can edit Draft and resubmit | E2E-03 | Draft → Submitted | CR1 |
| Rejection reason is stored in audit log | E2E-04 | Submitted → Rejected | CR1 |
| Rejected claim is not exported as an Approved claim | E2E-04 | Remains Rejected | CR1 |
| Manager's non-Travel claim requires Director approval | E2E-05 | Submitted → Submitted → Approved | CR3 |
| Manager's Travel claim requires Finance and Director approval | E2E-06 | Submitted → Submitted → Submitted → Approved | CR4 |
| Finance export changes Approved claims to Paid | E2E-01, E2E-02 (and optionally E2E-06) | Approved → Paid | CR1, CR2, CR4 |
| Finance cannot approve before Line Manager | E2E-02, wrong-actor check | Submitted remains Submitted | CR2 |
| Claimant cannot approve own claim | wrong-actor check | Submitted remains Submitted | Negative permission check |

## 7. Results summary

**Execution status at preparation time: Not Run.** Update this table only after executing the scenarios and collecting evidence.

| Scenario | Steps | Passed | Failed | Blocked | Defects raised (Jira IDs) |
|---|---:|---:|---:|---:|---|
| E2E-01 | Not Run | Not Run | Not Run | Not Run | None recorded |
| E2E-02 | Not Run | Not Run | Not Run | Not Run | None recorded |
| E2E-03 | Not Run | Not Run | Not Run | Not Run | None recorded |
| E2E-04 | Not Run | Not Run | Not Run | Not Run | None recorded |
| E2E-05 | Not Run | Not Run | Not Run | Not Run | None recorded |
| E2E-06 | Not Run | Not Run | Not Run | Not Run | None recorded |
| **Total** | **Not Run** | **Not Run** | **Not Run** | **Not Run** | **None recorded** |

## 8. Test observations and Product Owner clarification

1. **Threshold difference:** The practice build requires Finance approval for amounts greater than or equal to LKR 50,000, while the challenge brief says amounts over LKR 50,000. Ask whether exactly LKR 50,000 should require Finance approval. Do not silently treat the build's implementation as the requirement.
2. **Manager approval routing:** The practice build configures `acct-director-01` as the line manager of `acct-manager-01`, and also adds Director approval for manager claims. Verify whether the Director records two separate approval roles and ask the Product Owner whether this is the intended real-world process.
3. **Global payroll export:** The export endpoint processes all claims currently in Approved status. Confirm how production should isolate a payroll batch and handle export failures.

## 9. Evidence checklist

For each executed scenario, save:
- Screenshot of the UI before and after each state transition.
- API request method, URL, HTTP status, response body and `x-request-id`.
- SQL output for claim status, receipt records, approval rows and audit rows.
- Payroll CSV file where export is performed.
- Defect report/Jira ID for each confirmed defect.
- Actual run date, build version and tester.

Do not record a test as Passed if a required layer was not checked. Use Blocked when the environment or a dependency prevents execution; use Failed when actual behaviour differs from the expected result.
