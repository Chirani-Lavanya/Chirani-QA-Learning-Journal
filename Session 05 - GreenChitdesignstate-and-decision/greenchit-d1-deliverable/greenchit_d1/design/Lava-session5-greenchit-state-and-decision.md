# GreenChit — State Transition and Decision Table Tests

**Prepared by:** [Enter your name]  
**Session:** 5 – Day 4  
**Deliverable:** 1 – State Transition Test Set and Decision Table  
**Test basis:** GreenChit Day 4 challenge brief  
**Status:** Design complete; execution against the practice build is pending.

---

## 1. Claim state diagram

![GreenChit claim state transition diagram](../diagrams/claim-states.png)

**Source:** `../diagrams/claim-states.mmd`

The diagram models all five required states: Draft, Submitted, Approved, Rejected and Paid. Each valid event identifies the actor and guard. Invalid attempts are shown as blocked actions that must not change the claim state.

## 2. State transition table

| # | Current state | Event | Actor | Guard | Expected next state | Expected response | Valid / Invalid | TC-ID |
|---|---|---|---|---|---|---|---|---|
| ST-01 | Draft | Submit | Claimant | At least one valid receipt attached | Submitted | `200`; “Claim submitted” | Valid | GC-TC-001 |
| ST-02 | Draft | Submit | Claimant | No receipt attached | Draft | Validation error; submission prevented | Invalid | GC-TC-002 |
| ST-03 | Submitted | Approve | Line Manager | Finance and/or Director approval still pending | Submitted | Approval recorded; status remains Submitted | Valid | GC-TC-003 |
| ST-04 | Submitted | Approve | Line Manager | Line Manager approval is the final required approval | Approved | Approval successful | Valid | GC-TC-004 |
| ST-05 | Submitted | Approve | Finance | Manager approved; Finance required; Director approval still pending | Submitted | Finance approval recorded; status remains Submitted | Valid | GC-TC-005 |
| ST-06 | Submitted | Approve | Finance | Line Manager has not approved | Submitted | `409`; approval rejected; no approval recorded | Invalid | GC-TC-006 |
| ST-07 | Submitted | Approve own claim | Claimant | Actor is the claimant | Submitted | `403`; access denied; no state change | Invalid | GC-TC-007 |
| ST-08 | Submitted | Reject | Line Manager | Rejection reason provided | Rejected | Rejection successful; reason recorded in audit log | Valid | GC-TC-008 |
| ST-09 | Submitted | Request more information | Line Manager | Claim is awaiting manager action | Draft | Claim returned to Draft | Valid | GC-TC-009 |
| ST-10 | Submitted | Approve | Director | Other required approvals recorded; Director approval required | Approved | Final approval recorded | Valid | GC-TC-010 |
| ST-11 | Approved | Export to payroll | Finance | Claim is approved and eligible for export | Paid | CSV exported; claim becomes Paid | Valid | GC-TC-011 |
| ST-12 | Paid | Reject | Line Manager | Claim is already Paid | Paid | Action rejected; no state change | Invalid | GC-TC-012 |
| ST-13 | Rejected | Submit same claim | Claimant | New claim is required | Rejected | Action rejected; new claim required | Invalid | GC-TC-013 |

**Response note:** The challenge explicitly specifies HTTP `409` for Finance approval before manager approval and HTTP `403` for claimant self-approval. Confirm other exact API status codes and messages against the practice API contract before execution.

## 3. Coverage statement

| Metric | Target | Design coverage |
|---|---|---|
| Valid transitions with a test case | 100% of valid transitions identified in the brief | All identified valid transitions mapped to test cases |
| Money / permission / data-loss invalid transitions | 100% | Missing receipt, Finance-before-manager, claimant self-approval and Paid-claim rejection included |
| Other invalid transitions | Risk-based selection | Rejected-claim resubmission included |
| 1-switch sequences | At least 1 | Submitted → Draft → Submitted included |
| Collapsed decision rules | 100% (6 of 6) | GC-DT-001 to GC-DT-006 |

**Execution status:** Design coverage is mapped. Actual execution coverage is Not Run until the practice build and synthetic accounts are available.

### 3.1 1-switch sequence

**Scenario:** Request more information and resubmit.

| Step | Current state | Actor | Event | Expected next state |
|---|---|---|---|---|
| 1 | Submitted | Line Manager (`acct-manager-01`) | Request more information | Draft |
| 2 | Draft | Claimant (`acct-claimant-01`) | Update claim and submit with at least one receipt | Submitted |

**Sequence:** `Submitted → Draft → Submitted`

This verifies that the claimant can update a claim returned for more information and submit it again.

### 3.2 Invalid transitions deliberately not exhaustively tested

The challenge prioritises invalid transitions involving money, permissions or data loss. The following high-risk cases are included: submission without a receipt, Finance approval before manager approval, claimant self-approval, and rejection of a Paid claim. Rejected-claim resubmission is also included.

Other theoretical invalid event/state combinations are not exhaustively enumerated because they do not all represent the stated high-risk categories. Additional cases can be added if the API exposes those actions or the Product Owner identifies further risks.

## 4. Approval routing decision table

### 4.1 Conditions and actions

**Conditions**
- C1: Claim amount is greater than LKR 50,000.
- C2: Claim category is Travel.
- C3: Claimant is a manager.

**Actions**
- A1: Line Manager approval.
- A2: Finance second approval.
- A3: Director approval.

All claims require Line Manager approval. Claims over LKR 50,000 and all Travel claims require Finance second approval. Claims by managers require Director approval.

### 4.2 Full decision table (8 rules)

| Condition / Action | R1 | R2 | R3 | R4 | R5 | R6 | R7 | R8 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Amount > LKR 50,000 | N | N | N | N | Y | Y | Y | Y |
| Category = Travel | N | N | Y | Y | N | N | Y | Y |
| Claimant is a manager | N | Y | N | Y | N | Y | N | Y |
| Line Manager approval | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Finance second approval | — | — | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Director approval | — | ✓ | — | ✓ | — | ✓ | — | ✓ |

### 4.3 Collapsed decision table (6 rules)

| Collapsed rule | Amount > LKR 50,000 | Travel | Manager | Required approvals |
|---|---|---|---|---|
| C1 | N | N | N | Line Manager |
| C2 | N | N | Y | Line Manager + Director |
| C3 | N | Y | N | Line Manager + Finance |
| C4 | N | Y | Y | Line Manager + Finance + Director |
| C5 | Y | — | N | Line Manager + Finance |
| C6 | Y | — | Y | Line Manager + Finance + Director |

**Merge explanations**
- **R5 + R7 → C5:** Both require Line Manager and Finance approval. When the amount is already over LKR 50,000 and the claimant is not a manager, Travel status does not change the required approvals.
- **R6 + R8 → C6:** Both require Line Manager, Finance and Director approval. When the amount is already over LKR 50,000 and the claimant is a manager, Travel status does not change the required approvals.
- The other rules are not merged because their required approval actions differ.

A dash (`—`) means that the condition does not affect the approval outcome for that collapsed rule.

### 4.4 Test cases derived from collapsed rules

| Test ID | Rule | Amount (LKR) | Category | Synthetic claimant account / type | Expected approvals |
|---|---|---:|---|---|---|
| GC-DT-001 | C1 | 50,000.00 | Meals | `acct-claimant-01` / Staff | Line Manager |
| GC-DT-002 | C2 | 8,000.00 | Stationery | `acct-manager-01` / Manager | Line Manager + Director |
| GC-DT-003 | C3 | 4,500.00 | Travel | `acct-claimant-01` / Staff | Line Manager + Finance |
| GC-DT-004 | C4 | 22,000.00 | Travel | `acct-manager-01` / Manager | Line Manager + Finance + Director |
| GC-DT-005 | C5 | 50,000.01 | Meals | `acct-claimant-01` / Staff | Line Manager + Finance |
| GC-DT-006 | C6 | 75,000.00 | Meals | `acct-manager-01` / Manager | Line Manager + Finance + Director |

`acct-manager-01` is the synthetic manager account specified in the challenge and also acts as a claimant for the manager-claim rule.

### 4.5 Boundary cases for LKR 50,000

The requirement says **over LKR 50,000**. Therefore, exactly LKR 50,000.00 is not over the threshold.

| Test ID | Amount (LKR) | Category | Claimant type | Expected Finance approval |
|---|---:|---|---|---|
| GC-BVA-001 | 49,999.99 | Meals | Staff | No, based on amount |
| GC-BVA-002 | 50,000.00 | Meals | Staff | No, based on amount |
| GC-BVA-003 | 50,000.01 | Meals | Staff | Yes, based on amount |
| GC-BVA-004 | 4,500.00 | Travel | Staff | Yes, because all Travel claims require Finance approval |

## 5. Questions for the Product Owner

| Question ID | Related row / rule | Question | Reason |
|---|---|---|---|
| PO-Q01 | ST-10; C2, C4 and C6 | When a manager submits their own claim, does their line manager approve it before Director approval, or is another workflow intended? | The brief requires Director approval for manager claims but does not fully define the approval chain. |
| PO-Q02 | C2, C4 and C6 | What happens when the Director submits their own claim? Who is authorised to approve it? | The brief does not identify an approver above the Director. |
| PO-Q03 | ST-03, ST-05 and ST-10 | When Finance and Director approval are both required, must they happen in a fixed order, or can either approve first after Line Manager approval? | The required approvals are stated, but the complete order is not specified. |
| PO-Q04 | ST-13 | Can a rejected claim be reopened, or must the claimant create a new claim? | The training reference says a new claim is required; confirm this is the intended product rule. |

## 6. AI check (QA Academy ground rule 1)

This AI review was performed after the initial test design. Suggestions were compared with the challenge requirements.

| AI observation / suggestion | Decision | Reason |
|---|---|---|
| Add an explicit Director approval event to the state model | Accepted | Manager claims require Director approval, so the actor and guard must be represented. |
| Include Finance approval before manager approval as an invalid transition | Accepted | The challenge specifies HTTP 409 and no state change. |
| Include claimant self-approval as an invalid transition | Accepted | The challenge specifies HTTP 403 and no state change. |
| Treat exactly LKR 50,000.00 as over the threshold | Rejected | “Over LKR 50,000” excludes exactly LKR 50,000.00. |
| Invent an approver for the Director's own claim | Rejected; raised as PO question | The brief does not define an approver above the Director. |
| Mark tests Passed without running the practice build | Rejected | No execution evidence is available; tests remain Not Run. |

**AI review limitation:** This is a design review, not confirmation of application behaviour. Product Owner questions remain open until answered by the project team.

## 7. Execution summary

| Test group | Designed | Executed | Passed | Failed | Not Run |
|---|---:|---:|---:|---:|---:|
| State transition test cases | 13 | 0 | 0 | 0 | 13 |
| Decision table rules | 6 | 0 | 0 | 0 | 6 |
| Boundary checks | 4 | 0 | 0 | 0 | 4 |

**Current result:** Test design completed. Execution is pending access to the GreenChit practice build, the four synthetic accounts and the cohort test environment.

No application test result is claimed until the relevant test has been executed and evidence captured.
