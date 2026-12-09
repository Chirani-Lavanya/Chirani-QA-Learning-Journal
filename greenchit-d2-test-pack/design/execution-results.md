# GreenChit – Day 04 D2 Execution Results

**Session:** 5 – Day 4  
**Deliverable:** 2 – End-to-End Scenario Suite  
**Build:** 0.4.2  
**Test data:** Synthetic accounts and claims only  
**Execution date:** 10 December 2026

## 1. Execution summary

| Test | Claim ID | API and DB results | UI evidence | Overall status |
|---|---:|---|---|---|
| E2E-01 – Standard Meals | 1008 | Verified | Pending | Incomplete |
| E2E-02 – Travel LKR 60,000 | 1009 | Verified | Pending | Incomplete |
| Wrong-actor checks | 1010 | Verified | Pending | API/DB executed |
| E2E-03 – Request information | – | Not executed | Not captured | Not Run |
| E2E-04 – Reject claim | – | Not executed | Not captured | Not Run |
| E2E-05 – Manager Meals claim | – | Not executed | Not captured | Not Run |
| E2E-06 – Manager Travel claim | – | Not executed | Not captured | Not Run |

## 2. E2E-01 – Standard Meals claim

**Claim ID:** 1008  
**Test data:** Meals, LKR 12,500, claimant `acct-claimant-01`.

### Verified results

- Claim was created and submitted successfully.
- Manager approval was recorded successfully.
- Final claim status was Approved.
- Two receipt records were present in the database.
- Both receipt records had non-null `blob_url` values.
- Database audit recorded Draft, Submitted and Approved states.
- Line Manager approval was recorded under `acct-manager-01`.

**Result:** API and database checks verified. 

## 3. E2E-02 – Travel claim over LKR 50,000

**Claim ID:** 1009  
**Test data:** Travel, LKR 60,000, claimant `acct-claimant-01`.

### Verified results

- Claim was created and submitted successfully.
- Finance approval before Line Manager approval returned HTTP 409 (`invalid_order`).
- Line Manager approval was recorded successfully.
- Finance approval was recorded successfully.
- Final claim status was Approved.
- Receipt record had a non-null `blob_url` value.
- Database recorded both approval roles.
- Audit history contained the relevant state transitions.

**Not completed:** UI screenshots and payroll export.

**Payroll export:** Not performed because the export affects all currently Approved claims.

**Result:** API and database checks verified. Overall scenario remains incomplete because UI evidence is missing.

## 4. Wrong-actor and invalid-order checks

**Claim ID:** 1010

### Verified results

- Finance approval before Line Manager approval returned HTTP 409 (`invalid_order`).
- Claimant self-approval returned HTTP 403 (`forbidden`).
- Claim remained Submitted.
- No approval records were created.
- Receipt record had a non-null `blob_url` value.
- Database audit contained the creation and submission events.

**Result:** Negative API and database checks executed successfully. UI evidence remains pending.

## 5. Execution limitations

1. UI screenshots have not yet been captured. Therefore, the related end-to-end scenarios are not marked Passed.
2. Payroll export was not performed because it changes all Approved claims to Paid and could affect unrelated test records.
3. E2E-03, E2E-04, E2E-05 and E2E-06 have not yet been executed.
4. No Jira defect IDs are recorded in this execution summary.
5. The LKR 4,500 Travel variant in E2E-02 has not yet been executed.

## 6. Conclusion

The API and database checks for E2E-01, E2E-02 (LKR 60,000 variant) and the wrong-actor tests have been executed and verified.

The negative approval checks confirmed that Finance cannot approve before the Line Manager and that a claimant cannot approve their own claim.

Existing claims and test records were preserved.