
# GreenChit — End-to-End Scenario Suite

**Prepared by:** Chirani Lavanya  
**Session:** 5 – Day 4  
**Deliverable:** 2 – End-to-End Scenario Suite  
**Test basis:** GreenChit Day 4 Challenge Brief and synthetic practice build 0.4.2  
**Execution status:**. E2E-01, E2E-02 (LKR 60,000 variant) and wrong-actor API/DB checks have been executed.

## 1. Test Environment and Accounts

| Item | Value |
|---|---|
| UI | `http://localhost:3000` |
| API base | `http://localhost:3000/api` |
| Token endpoint | `http://localhost:8081/realms/greenchit/protocol/openid-connect/token` |
| Database | PostgreSQL database `greenchit`, container `greenchit-db` |
| Build | 0.4.2 (confirm using `GET /api/health`) |

### Synthetic Test Accounts

| Synthetic account | Role | Responsibility |
|---|---|---|
| `acct-claimant-01` | Claimant | Creates, edits and submits own claims |
| `acct-manager-01` | Line Manager | Reviews claims submitted by `acct-claimant-01` |
| `acct-finance-01` | Finance | Provides Finance approval and exports payroll |
| `acct-director-01` | Director | Line manager of `acct-manager-01`; Director approval |

Passwords are supplied locally at runtime and are not stored in this test pack.

## 2. API and Database Reference

### API Endpoints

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

### Database Tables and Useful Columns

- `claims(id, claimant, category, claim_date, amount_lkr, description, status, created_at, updated_at)`
- `receipts(id, claim_id, filename, blob_url, size_bytes, created_at)`
- `approvals(id, claim_id, approver_role, approver, approved_at)`
- `audit_log(id, claim_id, at, actor, from_state, to_state, reason)`

Every API response should have an `x-request-id` header. Capture it with the response as evidence.

## 3. Scenario Overview

| ID | Scenario | Actors | Decision rule | Transitions |
|---|---|---|---|---|
| E2E-01 | Standard Meals claim, LKR 12,500 | Claimant, Line Manager | C1 – Line Manager only | Draft → Submitted → Approved |
| E2E-02 | Travel claims: LKR 4,500 and LKR 60,000 | Claimant, Line Manager, Finance | C3 – LKR 4,500; C5 – LKR 60,000 | Draft → Submitted → Submitted → Approved |
| E2E-03 | Request information, edit and resubmit | Claimant, Line Manager | C1 – Line Manager only | Submitted → Draft → Submitted → Approved |
| E2E-04 | Reject claim and verify audit / payroll exclusion | Claimant, Line Manager, Finance | C1 – Line Manager only | Draft → Submitted → Rejected |
| E2E-05 | Manager's non-Travel claim, LKR 12,500 | Manager/Claimant, Director | C2 – Line Manager + Director | Draft → Submitted → Submitted → Approved |
| E2E-06 | Manager's Travel claims: LKR 22,000 and LKR 60,000 | Manager/Claimant, Director, Finance | C4 – LKR 22,000; C6 – LKR 60,000 | Draft → Submitted → Submitted → Submitted → Approved |

## 4. Detailed Scenarios and Three-Layer Checks

### E2E-01 — Standard Meals Claim (C1)

**Test data:** `acct-claimant-01`; Meals; LKR 12,500; two valid receipts.

| Step | Actor | Action | Expected UI result | API / DB verification |
|---|---|---|---|---|
| 1 | Claimant | Create claim | Draft displayed | POST claim → 201; DB status Draft |
| 2 | Claimant | Upload two receipts | Both receipts displayed | Upload → 201; DB has 2 receipts with non-NULL `blob_url` |
| 3 | Claimant | Submit claim | Submitted displayed | Submit → 200; audit Draft → Submitted |
| 4 | Line Manager | Approve claim | Approved displayed | Approve → 200; Line Manager approval recorded; DB status Approved |
| 5 | Finance | Export payroll, only if safe | CSV downloaded | Export → 200; if executed, DB status Paid |

**Expected result:** Claim follows Draft → Submitted → Approved. It changes to Paid only if the optional payroll export is safely executed.

Payroll export must not be run if unrelated Approved claims would be affected.

### E2E-02 — Travel Claims (C3 and C5)

**Test data:**

- Variant A (C3): `acct-claimant-01`; Travel; LKR 4,500; one valid receipt.
- Variant B (C5): `acct-claimant-01`; Travel; LKR 60,000; one valid receipt.

| Step | Actor | Action | Expected UI result | API / DB verification |
|---|---|---|---|---|
| 1 | Claimant | Create claim and upload receipt | Draft and receipt displayed | Create → 201; upload → 201; DB status Draft and receipt URL present |
| 2 | Claimant | Submit claim | Submitted displayed | Submit → 200; audit Draft → Submitted |
| 3 | Finance | Attempt approval before Line Manager | Order error displayed | Approve → 409; `invalid_order`; no Finance approval row |
| 4 | Line Manager | Approve claim | Finance approval pending | Approve → 200; status remains Submitted; Line Manager approval recorded |
| 5 | Finance | Approve claim | Approved displayed | Approve → 200; status Approved; both approval records exist |
| 6 | Finance | Verify payroll eligibility | CSV contains claim if safely exported | Export → 200 CSV, if executed; DB status Paid |

**Expected result:** Both Travel variants require Line Manager and Finance approval, in that order. Payroll export changes the claim to Paid only if safely executed.

### E2E-03 — Request Information, Edit and Resubmit (C1)

**Test data:** `acct-claimant-01`; Meals; LKR 12,500; valid receipt.

| Step | Actor | Action | Expected UI result | API / DB verification |
|---|---|---|---|---|
| 1 | Claimant | Create claim, upload receipt and submit | Submitted displayed | Create → 201; upload → 201; submit → 200; DB Submitted |
| 2 | Line Manager | Request more information with a reason | Claim returns to Draft | Request-info → 200; DB Draft; audit Submitted → Draft |
| 3 | Claimant | Edit claim description | Updated description displayed | PUT → 200; DB description updated |
| 4 | Claimant | Resubmit claim | Submitted displayed | Submit → 200; audit Draft → Submitted |
| 5 | Line Manager | Approve claim | Approved displayed | Approve → 200; DB Approved; Line Manager approval recorded |

**Expected result:** Submitted → Draft → Submitted → Approved.

### E2E-04 — Reject Claim and Verify Audit (C1)

**Test data:** `acct-claimant-01`; Meals; LKR 12,500; valid receipt.

**Rejection reason:** `Receipt details do not support the claimed amount`.

| Step | Actor | Action | Expected UI result | API / DB verification |
|---|---|---|---|---|
| 1 | Claimant | Create claim, upload receipt and submit | Submitted displayed | Create → 201; upload → 201; submit → 200; DB Submitted |
| 2 | Line Manager | Reject with specified reason | Rejected displayed | Reject → 200; DB Rejected; audit contains rejection reason |
| 3 | Finance | Verify payroll exclusion | Rejected claim is not eligible | Verify DB remains Rejected; no Approved → Paid transition |

### E2E-05 — Manager's Non-Travel Claim (C2)

**Test data:** `acct-manager-01` as claimant; Meals; LKR 12,500; one valid receipt.

| Step | Actor | Action | Expected UI result | API / DB verification |
|---|---|---|---|---|
| 1 | Manager/Claimant | Create claim and upload receipt | Draft displayed | Create → 201; upload → 201; DB Draft |
| 2 | Manager/Claimant | Submit claim | Submitted displayed | Submit → 200; audit Draft → Submitted |
| 3 | Director | Complete required Line Manager approval | Approval recorded | Approve → 200; verify `approvalsRecorded`, pending approvals and DB role |
| 4 | Director | Complete separate Director approval if still pending | Approved displayed | Approve → 200; verify required Line Manager and Director approval records; DB Approved |

**Expected result:** Manager's non-Travel claim requires Line Manager and Director approval.

### E2E-06 — Manager's Travel Claims (C4 and C6)

**Test data:**

- Variant A (C4): `acct-manager-01` as claimant; Travel; LKR 22,000; one valid receipt.
- Variant B (C6): `acct-manager-01` as claimant; Travel; LKR 60,000; one valid receipt.

| Step | Actor | Action | Expected UI result | API / DB verification |
|---|---|---|---|---|
| 1 | Manager/Claimant | Create claim and upload receipt | Draft displayed | Create → 201; upload → 201; DB Draft and receipt URL present |
| 2 | Manager/Claimant | Submit claim | Submitted displayed | Submit → 200; audit Draft → Submitted |
| 3 | Director | Complete Line Manager approval | Other approvals remain pending | Approve → 200; verify Line Manager approval role in DB |
| 4 | Finance | Approve Travel claim | Director approval remains pending | Approve → 200; verify Finance approval record; status remains Submitted |
| 5 | Director | Complete Director approval | Approved displayed | Approve → 200; verify Director approval record; DB Approved |

**Expected result:** Both variants require Line Manager, Finance and Director approval.

### Execution and Evidence Notes

For each executed scenario, record:

- UI screenshots showing relevant status changes.
- API request, response, HTTP status and `x-request-id`.
- Database claim status, receipt records, approvals and audit trail.
- Actual result: Pass, Fail or Blocked.

## 5. Wrong-Actor and Invalid-Order Checks

The runnable `checks/wrong-actor.sh` creates a Travel claim, uploads a receipt and submits it. It then checks:

1. Finance attempts approval before Line Manager approval: expected HTTP 409 and `error = invalid_order`.
2. Claimant attempts to approve their own claim: expected HTTP 403 and `error = forbidden`.

The claim should remain Submitted and no approval row should be recorded for either rejected attempt.

## 6. Traceability Matrix

| Requirement / decision rule | Scenario | Transition exercised | Rule |
|---|---|---|---|
| Standard non-Travel claim at or below threshold requires Line Manager approval | E2E-01, E2E-03, E2E-04 | Submitted → Approved | C1 |
| Standard non-Travel manager claim requires Line Manager and Director approval | E2E-05 | Submitted → Submitted → Approved | C2 |
| Travel claim below threshold requires Line Manager and Finance approval | E2E-02 (LKR 4,500 variant) | Submitted → Submitted → Approved | C3 |
| Manager's Travel claim below threshold requires Line Manager, Finance and Director approval | E2E-06 (LKR 22,000 variant) | Submitted → Submitted → Submitted → Approved | C4 |
| Travel or high-value non-manager claim requires Finance after Line Manager | E2E-02 (LKR 60,000 variant) | Submitted → Submitted → Approved | C5 |
| Manager's high-value claim requires Line Manager, Finance and Director approval | E2E-06 (LKR 60,000 variant) | Submitted → Submitted → Submitted → Approved | C6 |

## 7. Results Summary

Execution evidence recorded on 10 December 2026. API and database checks are reported separately from UI checks.

| Scenario / variant | Steps | API/DB verified | UI pending | Failed | Blocked |
|---|---:|---:|---:|---:|---:|
| E2E-01 – Standard Meals, claim 1008 | 5 | 4 | 4 | 0 | 1 |
| E2E-02 – Travel LKR 60,000, claim 1009 | 6 | 5 | 5 | 0 | 1 |
| E2E-02 – Travel LKR 4,500 variant | 6 | 0 | 0 | 0 | 0 |
| Wrong-actor checks, claim 1010 | 2 | 2 | 2 | 0 | 0 |
| E2E-03 – Request information | 5 | 0 | 0 | 0 | 0 |
| E2E-04 – Rejection and audit | 3 | 0 | 0 | 0 | 0 |
| E2E-05 – Manager non-Travel claim | 4 | 0 | 0 | 0 | 0 |
| E2E-06 – Manager Travel variants | 5 | 0 | 0 | 0 | 0 |

### Execution Notes

- E2E-01, E2E-02 (LKR 60,000 variant) and wrong-actor API/DB checks were executed.
- Claim 1008 was verified as Approved with two receipts, a Line Manager approval record and audit entries for Draft, Submitted and Approved.
- Claim 1009 was verified as Approved with its receipt, Line Manager and Finance approval records, and audit history.
- Claim 1010 was verified as Submitted after the invalid-order and claimant self-approval attempts. No approval rows were recorded.
- Payroll export steps in E2E-01 and E2E-02 were not performed because the operation affects all Approved claims.
- The LKR 4,500 variant and E2E-03 to E2E-06 remain unexecuted.
- No Jira defect IDs have been recorded for this D2 execution.

## 8. Test Observations and Product Owner Clarification

1. **Threshold difference:** The practice build requires Finance approval for amounts greater than or equal to LKR 50,000, while the challenge brief says amounts over LKR 50,000. Ask whether exactly LKR 50,000 should require Finance approval. Do not silently treat the build's implementation as the requirement.

2. **Manager approval routing:** The practice build configures `acct-director-01` as the line manager of `acct-manager-01`, and also adds Director approval for manager claims. Verify whether the Director records two separate approval roles and ask the Product Owner whether this is the intended process.

3. **Global payroll export:** The export endpoint processes all claims currently in Approved status. Confirm how production should isolate a payroll batch and handle export failures.

## 9. Evidence Checklist

For each executed scenario, save:

- [ ] Screenshot of the UI before and after each state transition.
- [ ] API request method, URL, HTTP status, response body and `x-request-id`.
- [ ] SQL output for claim status, receipt records, approval rows and audit rows.
- [ ] Payroll CSV file where export is safely performed.
- [ ] Defect report/Jira ID for each confirmed defect.
- [ ] Actual run date, build version and tester.
