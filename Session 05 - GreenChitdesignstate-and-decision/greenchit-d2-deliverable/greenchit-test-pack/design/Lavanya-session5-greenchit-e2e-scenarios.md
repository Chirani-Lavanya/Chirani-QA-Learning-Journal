# GreenChit — End-to-End Scenario Suite

**Session:** 5 – GreenChit  
**Deliverable:** 2 – End-to-End Scenario Suite  
**Test environment:** GreenChit local practice build (not yet provided)  
**Status:** Test design complete; execution blocked pending practice-build access  
**Test data:** Synthetic only

---

## 1. Objective

Verify the GreenChit reimbursement claim journey across the user interface (UI), API and PostgreSQL database.

The suite checks claim creation, submission, approval routing, requests for more information, rejection, payroll export and audit logging.

Each step includes UI, API and database checks, plus evidence to capture if a test fails.

## 2. Test environment and accounts

| Item | Expected configuration |
|---|---|
| UI | http://localhost:3000 |
| API base | http://localhost:3000/api |
| Database container | greenchit-db |
| Database tables | claims, receipts, approvals, audit_log |
| File storage | MinIO |
| Authentication | Keycloak |

### Synthetic accounts

| Account | Role |
|---|---|
| acct-claimant-01 | Claimant |
| acct-manager-01 | Line manager; also claimant for manager-claim tests |
| acct-finance-01 | Finance |
| acct-director-01 | Director |

## 3. Scenarios

### E2E-01 – Standard reimbursement claim

**Purpose:** Verify a standard claim from creation through payroll export.

| Field | Test data |
|---|---|
| Claimant | acct-claimant-01 |
| Manager | acct-manager-01 |
| Amount | LKR 12,500.00 |
| Category | Meals |
| Description | Synthetic team meeting meal expense |
| Receipts | 2 sample receipt images |
| Expected route | Line manager only |
| Expected lifecycle | Draft → Submitted → Approved → Paid |

| Step | Actor / account | Action / data | UI check | API check | DB check | Evidence |
|---|---|---|---|---|---|---|
| 1 | Claimant / acct-claimant-01 | Create Meals claim for LKR 12,500 with 2 receipts | Form accepts details; claim saved as Draft | Verify actual create endpoint; expected successful creation and Draft status | `SELECT id, status, amount FROM claims WHERE id = :claim_id;` Expected: Draft, 12500.00 | Screenshot, response, SQL |
| 2 | Claimant / acct-claimant-01 | Submit claim | Badge shows Submitted; confirmation within 1.5 seconds | `POST /api/claims/:claim_id/submit` → expected 200; status = Submitted; capture `x-request-id` | `SELECT status FROM claims WHERE id = :claim_id;` Expected: Submitted. Audit: Draft → Submitted | Screenshot, response, request ID, SQL |
| 3 | Manager / acct-manager-01 | Approve submitted claim | Manager sees claim and approval confirmation | Verify actual approval endpoint; expected successful response | Check claims and approvals. Expected: Approved; manager approval recorded | Screenshot, response, SQL |
| 4 | Finance / acct-finance-01 | Export approved claims to payroll CSV | Claim appears in export and CSV downloads | Verify actual export endpoint; expected successful CSV response | Check status = Paid; audit: Approved → Paid | CSV, response, SQL, screenshot |

### E2E-02 – Travel claim above LKR 50,000

**Purpose:** Verify that both line manager and Finance approvals are required.

| Field | Test data |
|---|---|
| Claimant | acct-claimant-01 |
| Amount | LKR 65,000.00 |
| Category | Travel |
| Description | Synthetic business travel expense |
| Receipts | 2 sample receipt images |
| Expected route | Line manager + Finance |
| Expected lifecycle | Draft → Submitted → Submitted → Approved → Paid |

| Step | Actor / account | Action / data | UI check | API check | DB check | Evidence |
|---|---|---|---|---|---|---|
| 1 | Claimant / acct-claimant-01 | Create and submit Travel claim for LKR 65,000 | Claim shows Submitted | Verify create and submit endpoints; expected successful responses | Check amount, category, Submitted status; receipt rows have non-null `blob_url` | Screenshot, responses, SQL |
| 2 | Manager / acct-manager-01 | Approve claim | Manager approval recorded; claim remains Submitted pending Finance | Verify manager approval endpoint; expected successful response | Check approvals: manager approval exists; claim remains Submitted | Screenshot, response, SQL |
| 3 | Finance / acct-finance-01 | Approve claim | Finance confirmation; claim becomes Approved | Verify Finance approval endpoint; expected successful response | Check approvals: Finance approval exists; status = Approved | Screenshot, response, SQL |
| 4 | Finance / acct-finance-01 | Export approved claim | CSV downloads; claim becomes Paid | Verify export endpoint and CSV response | Check status = Paid; audit: Approved → Paid | CSV, response, SQL |

### E2E-03 – Request more information and resubmit

**Purpose:** Verify that a claim returned for more information can be edited and resubmitted.

| Field | Test data |
|---|---|
| Claimant | acct-claimant-01 |
| Manager | acct-manager-01 |
| Amount | LKR 4,500.00 |
| Category | Office Supplies |
| Description | Synthetic office stationery expense |
| Expected lifecycle | Submitted → Draft → Submitted → Approved |

| Step | Actor / account | Action / data | UI check | API check | DB check | Evidence |
|---|---|---|---|---|---|---|
| 1 | Claimant / acct-claimant-01 | Create and submit claim with receipt | Status shows Submitted | Verify create and submit requests; expected successful responses | Check status = Submitted and receipt has non-null `blob_url` | Screenshot, responses, SQL |
| 2 | Manager / acct-manager-01 | Request more information | Claim returns to Draft; request visible | Verify request-information endpoint; expected successful response | Check status = Draft; audit: Submitted → Draft | Screenshot, response, SQL |
| 3 | Claimant / acct-claimant-01 | Edit description, provide information and resubmit | Updated details appear; status Submitted | Verify update and resubmit endpoints; expected successful responses | Check updated description and Submitted status; audit history contains resubmission | Screenshot, responses, SQL |
| 4 | Manager / acct-manager-01 | Approve claim | Approval confirmation; status Approved | Verify approval endpoint; expected successful response | Check status = Approved and manager approval recorded | Screenshot, response, SQL |

### E2E-04 – Rejected claim and audit verification

**Purpose:** Verify that rejection requires a reason, records it in the audit log and prevents payroll export.

| Field | Test data |
|---|---|
| Claimant | acct-claimant-01 |
| Manager | acct-manager-01 |
| Finance | acct-finance-01 |
| Amount | LKR 3,200.00 |
| Category | Meals |
| Description | Synthetic meal expense |
| Rejection reason | Receipt does not support the claimed amount |
| Expected lifecycle | Draft → Submitted → Rejected |

| Step | Actor / account | Action / data | UI check | API check | DB check | Evidence |
|---|---|---|---|---|---|---|
| 1 | Claimant / acct-claimant-01 | Create and submit claim | Status shows Submitted | Verify create and submit endpoints; expected successful responses | Check status = Submitted | Screenshot, responses, SQL |
| 2 | Manager / acct-manager-01 | Reject with specified reason | Status Rejected; reason displayed | Verify rejection endpoint; expected successful response | Check status = Rejected; audit has actor, from-state, to-state and reason | Screenshot, response, SQL |
| 3 | Finance / acct-finance-01 | Check payroll export eligibility | Rejected claim is not available for export | Verify actual export endpoint/list; rejected claim must not be included | Verify claim remains Rejected and is absent from export result | Screenshot, export evidence, SQL |

## 4. Additional decision-rule variants

These variants extend the four main scenarios to cover all six collapsed approval rules from D1.

| Variant | Amount | Category | Claimant | Expected approvals | Rule |
|---|---:|---|---|---|---|
| DV-01 | LKR 8,000.00 | Stationery | acct-manager-01 | Line manager + Director | C2 |
| DV-02 | LKR 4,500.00 | Travel | acct-claimant-01 | Line manager + Finance | C3 |
| DV-03 | LKR 22,000.00 | Travel | acct-manager-01 | Line manager + Finance + Director | C4 |
| DV-04 | LKR 75,000.00 | Meals | acct-manager-01 | Line manager + Finance + Director | C6 |

E2E-01 covers C1. E2E-02 covers C5. The variants cover C2, C3, C4 and C6.

**Director approval must be verified using the actual practice-build approval flow.** Confirm approval order and handling against the developer design pack.

## 5. Traceability matrix

| Requirement | Scenario / variant | Transition or check |
|---|---|---|
| FR-01 – Submit claim with details and receipts | E2E-01 to E2E-04 | Draft → Submitted |
| FR-02 – View claim status | All scenarios | Status verification |
| FR-03 – Manager approval, rejection and request information | E2E-01, E2E-03, E2E-04 | Submitted → Approved / Draft / Rejected |
| FR-04 – Finance and Director approval routing | E2E-02, DV-01 to DV-04 | Approval routing |
| FR-05 – Payroll CSV export and Paid status | E2E-01, E2E-02 | Approved → Paid |
| FR-06 – Audit log records transitions | All scenarios | Audit checks after each transition |
| NFR – Submission under 1.5 seconds at p95 | E2E-01, E2E-02 | Submission timing |
| NFR – Receipt integrity | E2E-01, E2E-02, E2E-03 | Non-null `blob_url` and stored file |
| NFR – Privacy | Additional wrong-actor checks | 403 or 404 for unauthorised accounts |
| NFR – Audit integrity | E2E-04 and additional checks | No API update/delete of audit entries |

## 6. Evidence requirements

Capture for each executed step:

1. Screenshot of the relevant UI and status.
2. API request method and URL.
3. HTTP status code and response body.
4. `x-request-id`, where available.
5. SQL query and actual result.
6. CSV evidence for export scenarios.
7. Jira defect ID if an unexpected result is observed.

## 7. Results summary

**Execution status: Not Run – GreenChit practice build not yet supplied.**

| Scenario | Steps designed | Passed | Failed | Blocked | Defects raised |
|---|---:|---:|---:|---:|---|
| E2E-01 | 4 | 0 | 0 | 4 | Not run |
| E2E-02 | 4 | 0 | 0 | 4 | Not run |
| E2E-03 | 4 | 0 | 0 | 4 | Not run |
| E2E-04 | 3 | 0 | 0 | 3 | Not run |
| **Total** | **15** | **0** | **0** | **15** | **Not run** |

The four decision-rule variants are designed but not executed.

## 8. Assumptions and items to confirm

The challenge gives the UI and API base URLs, database table names and a sample submit endpoint. It does not provide the complete API contract or database schema.

Before execution, confirm:

- Actual create, update, approval, rejection, request-information and export endpoints.
- Actual request and response fields.
- Database column names and relationships.
- How Finance and Director approvals are represented.
- The actual export-list and CSV data structure.
- How the practice build exposes the MinIO receipt URL.

## 9. Conclusion

The D2 test design covers the four required business journeys, all six collapsed approval decision rules through additional variants, UI/API/database verification, audit checks and traceability.

Execution remains pending until the GreenChit practice build and its API/database specifications are available.
