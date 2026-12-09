GreenChit — State Transition and Decision Table Tests

Prepared by: Chirani

Session: 5 – Day 4

Deliverable: 1 – State Transition Test Set and Decision Table

Test basis: GreenChit Day 4 Challenge Brief

Status: Test design completed with AI-assisted review. Practice-build testing completed;scenarios require execution and verification.

## 1. Claim State Diagram

The following diagram represents the five claim lifecycle states defined in the GreenChit challenge brief.

![GreenChit Claim State Diagram](diagrams/claim-states.png)

Mermaid source: [claim-states.mmd](diagrams/claim-states.mmd)

The five claim states are:

Draft

Submitted

Approved

Rejected

Paid

The diagram includes valid transitions, approval conditions, actors and selected invalid transition attempts.

## 2. State transition table

| # | Current state | Event | Actor | Guard | Expected next state | Expected response (status code / message) | Valid / Invalid | TC-ID |
|---|---|---|---|---|---|---|---|---|
| ST-01 | Draft | Submit | Claimant | Required fields completed and at least one receipt attached | Submitted | Submission confirmation; capture actual API response | Valid | GC-TC-001 |
| ST-02 | Draft | Submit | Claimant | No receipt attached | Draft | Submission blocked; capture actual error response | Invalid | GC-TC-002 |
| ST-03 | Draft | Edit claim | Claimant | Claim belongs to the claimant | Draft | Changes saved; capture actual response | Valid | GC-TC-003 |
| ST-04 | Submitted | Approve | Line Manager | Claim requires only line-manager approval | Approved | Approval recorded; capture actual response | Valid | GC-TC-004 |
| ST-05 | Submitted | Approve | Line Manager | Finance or Director approval is also required | Submitted | Approval recorded; other approvals remain pending | Valid | GC-TC-005 |
| ST-06 | Submitted | Approve | Finance | Finance approval is required and line-manager approval is complete | Submitted or Approved | Approval recorded; depends on remaining required approvals | Valid | GC-TC-006 |
| ST-07 | Submitted | Approve | Director | Director approval is required and other required approvals are complete | Approved | Approval recorded and claim approved | Valid | GC-TC-007 |
| ST-08 | Submitted | Approve | Finance | Line-manager approval is not complete | Submitted | Approval rejected; verify actual response | Invalid | GC-TC-008 |
| ST-09 | Submitted | Approve own claim | Claimant | Actor is attempting to approve their own claim | Submitted | Access denied; verify actual response | Invalid | GC-TC-009 |
| ST-10 | Submitted | Reject | Line Manager | Rejection reason is provided | Rejected | Rejection recorded with reason | Valid | GC-TC-010 |
| ST-11 | Submitted | Reject | Line Manager | Rejection reason is missing | Submitted | Rejection blocked; verify actual response | Invalid | GC-TC-011 |
| ST-12 | Submitted | Request more information | Line Manager | Claim is submitted | Draft | Claim returned to Draft | Valid | GC-TC-012 |
| ST-13 | Approved | Export to payroll | Finance | Claim is approved and export succeeds | Paid | CSV exported and claim marked Paid | Valid | GC-TC-013 |
| ST-14 | Paid | Reject | Line Manager | Claim has already been paid | Paid | Action blocked; verify actual response | Invalid | GC-TC-014 |
| ST-15 | Rejected | Resubmit | Claimant | Resubmission behaviour is not specified | To be confirmed | Product Owner clarification required | Unconfirmed | GC-TC-015 |


---

## 3. Coverage statement

| Metric | Target | Achieved |
|---|---|---|
| Valid transitions with a test case | 100% of identified valid transitions | 9 valid scenarios mapped to test cases. Selected transitions were executed in the practice build; remaining scenarios require execution and verification. |
| Money / permission / data-loss invalid transitions with a test case | 100% | 4 scenarios mapped: missing receipt, approval-order restriction, self-approval restriction and rejection of a Paid claim. Selected scenarios were exercised in the practice build; remaining scenarios require verification. |
| Other invalid transitions tested | At least 2 | 1 scenario executed: rejection without a reason. A second scenario, attempting to approve a claim while it is still in Draft, has been added as GC-TC-016 and requires execution. |
| 1-switch (two-step) sequences tested | At least 1 | Executed: Draft → Submitted → Approved using GC-1001. |
| Decision rules (collapsed) with a test case | 100% | All 4 collapsed rules mapped to 5 concrete test cases. |

### Practice-build execution evidence

The following scenarios were executed in the GreenChit practice build:

| Claim ID | Tested scenario | Observed result |
|---|---|---|
| GC-1001 | Draft → Submitted → Approved | Claim successfully reached Approved after submission and manager approval. |
| GC-1005 | Manager approval followed by Finance approval | Claim reached Approved after the required approvals were recorded. |
| GC-1006 | Submitted → Rejected | Claim was rejected, and the rejection reason was recorded. |
| GC-1007 | Submitted → Draft → Submitted | Claim returned to Draft after a request for more information, was edited and resubmitted. |
| GC-1002 | Manager-created claim with additional approval routing | Approval actions and role mapping were observed and recorded for Product Owner clarification. |

These results represent the scenarios exercised in the practice build. The remaining designed test cases still require execution and verification.

### Additional invalid transition test

| Test ID | Current state | Event | Actor | Guard | Expected result | Execution status |
|---|---|---|---|---|---|---|
| GC-TC-016 | Draft | Approve | Line Manager | Claim has not been submitted | Approval should be blocked, and the claim should remain in Draft. | Not executed – pending verification |

This test checks whether an approval action can be performed before a claim enters the Submitted state.

### Invalid transitions deliberately not tested

- Directly changing a claim from Draft to Approved: no supported business workflow permits this transition.
- Directly changing a claim from Rejected to Paid: no supported business workflow permits this transition.
- Deleting a Paid claim: deletion behaviour is not specified in the challenge brief.
- Resubmitting a Rejected claim: behaviour is not specified; Product Owner clarification is required.

---

## 4. Approval Routing Decision Table

### 4.1 Conditions

| Condition | Description |
|---|---|
| C1 | Is the claimant a manager? |
| C2 | Is the claim amount greater than LKR 50,000? |
| C3 | Is the claim category Travel? |

### 4.2 Full decision table – all 8 rules

| Rule | C1: Manager? | C2: Amount > 50,000? | C3: Travel? | Line Manager approval | Finance approval | Director approval |
|---|---|---|---|---|---|---|
| R1 | No | No | No | Yes | No | No |
| R2 | No | No | Yes | Yes | Yes | No |
| R3 | No | Yes | No | Yes | Yes | No |
| R4 | No | Yes | Yes | Yes | Yes | No |
| R5 | Yes | No | No | Yes | No | Yes |
| R6 | Yes | No | Yes | Yes | Yes | Yes |
| R7 | Yes | Yes | No | Yes | Yes | Yes |
| R8 | Yes | Yes | Yes | Yes | Yes | Yes |

**Business rules applied:**
- Every submitted claim requires line-manager approval.
- Claims over LKR 50,000 require Finance approval.
- All Travel claims require Finance approval.
- Claims submitted by managers require Director approval.


### 4.3 Collapsed decision table

| Collapsed rule | Original rules | Manager? | Amount > 50,000? | Travel? | Line Manager | Finance | Director |
|---|---|---|---|---|---|---|---|
| CR1 | R1 | No | No | No | Yes | No | No |
| CR2 | R2, R3, R4 | No | - | - | Yes | Yes | No |
| CR3 | R5 | Yes | No | No | Yes | No | Yes |
| CR4 | R6, R7, R8 | Yes | - | - | Yes | Yes | Yes |

### 4.4 Explanation of collapsed rules

- CR1 contains R1 only because neither the amount nor category triggers Finance approval.
- CR2 merges R2, R3 and R4 because all three require Finance approval, whether the claim is Travel, exceeds LKR 50,000, or both.
- CR3 contains R5 only because the manager's claim does not trigger Finance approval, but still requires Director approval.
- CR4 merges R6, R7 and R8 because all three require Finance and Director approval.
- A dash (-) means the condition can have either value without changing the required approval outcome.
- All four collapsed rules retain line-manager approval according to the approval-routing interpretation used in this test design.


### 4.5 Test cases derived from collapsed rules

| Test ID | Collapsed rule | Claimant account | Category | Amount (LKR) | Expected required approvals |
|---|---|---|---|---:|---|
| GC-DR-001 | CR1 | acct-claimant-01 | Meals | 12,500 | Line Manager |
| GC-DR-002 | CR2 | acct-claimant-01 | Travel | 12,500 | Line Manager + Finance |
| GC-DR-003 | CR2 | acct-claimant-01 | Meals | 60,000 | Line Manager + Finance |
| GC-DR-004 | CR3 | acct-manager-01 | Meals | 12,500 | Line Manager + Director |
| GC-DR-005 | CR4 | acct-manager-01 | Travel | 60,000 | Line Manager + Finance + Director |


### 4.6 Boundary tests – LKR 50,000

| Test ID | Claimant | Category | Amount (LKR) | Expected Finance approval |
|---|---|---|---:|---|
| GC-BD-001 | acct-claimant-01 | Meals | 49,999 | No |
| GC-BD-002 | acct-claimant-01 | Meals | 50,000 | No |
| GC-BD-003 | acct-claimant-01 | Meals | 50,001 | Yes |
| GC-BD-004 | acct-claimant-01 | Travel | 49,999 | Yes |
| GC-BD-005 | acct-claimant-01 | Travel | 50,000 | Yes |
| GC-BD-006 | acct-claimant-01 | Travel | 50,001 | Yes |

**Boundary interpretation:** The requirement says claims *over* LKR 50,000 require Finance approval. Therefore, a non-Travel claim of exactly LKR 50,000 does not trigger Finance approval. All Travel claims require Finance approval regardless of amount.

## 5. Questions for the Product Owner

| Question ID | Related row / rule | Question | Reason |
|---|---|---|---|
| PO-01 | ST-04 to ST-07, R5-R8 | When a manager submits their own claim, who performs the line-manager approval? | The manager cannot approve their own claim. The approval responsibility for this step must be clarified. |
| PO-02 | ST-15 | Can a rejected claim be edited and resubmitted, or must the claimant create a new claim? | The business requirements do not define the resubmission process. |
| PO-03 | ST-06, ST-07, R2-R8 | Must Finance approve before the Director, or can these approvals happen in a different order? | The business requirements identify additional approvers but do not fully define the sequence. |
| PO-04 | ST-13 | Does a successful CSV export automatically mark every exported claim as Paid, and how are failed exports handled? | The requirements say exported claims become Paid, but failure and retry behaviour is not described. |
| PO-05 | GC-1002, ST-04 to ST-07 | Why was the approval action performed by acct-director-01 recorded under the line_manager role? | To clarify whether this is the expected approval mapping for manager-created claims or an issue requiring correction. | 

---

## 6. AI check (Ground Rule 1)

I completed the initial state transition test set and approval routing decision table based on the GreenChit business requirements. After completing my work, I used AI as an assistant to review my test design and identify possible gaps.

### What AI suggested

- Include negative testing for submitting a claim without a receipt.
- Check whether users can approve their own claims.
- Include approval-order validation.
- Add boundary-value tests around LKR 50,000.
- Check whether an already Paid claim can be rejected.

### What I accepted

I reviewed these suggestions against the challenge requirements and included the relevant scenarios in my test design. I added negative test cases, approval restrictions and boundary-value test cases to improve coverage.


### What I rejected or kept for clarification

- During GC-1002 testing, I observed that an approval action performed by `acct-director-01` was recorded under the `line_manager` role. I recorded this as an observation requiring Product Owner clarification because the intended approval responsibility for manager-created claims is not fully defined.
- I did not assume that rejected claims can be resubmitted because this behaviour is not defined in the requirements.
- I did not treat suggested HTTP status codes as confirmed results because they still need to be verified through API testing.
- I kept the approval-role observation for further investigation rather than treating it as a confirmed defect without clarification.


### My reflection

Using AI helped me identify additional test scenarios and review my coverage. However, I compared its suggestions with the business requirements and my own testing observations before including them. I learned that AI can support test design, but the tester must verify the requirements, expected results and actual application behaviour before submitting the test pack.
