# GreenChit End-to-End Test Pack

## 1. Purpose
This test pack contains the Session 5 Deliverable 2 end-to-end test scenarios and reusable checks for the GreenChit practice build.

All testing uses synthetic data only.

## 2. System Under Test
- UI: http://localhost:3000
- API: http://localhost:3000/api
- Token endpoint: http://localhost:8081/realms/greenchit/protocol/openid-connect/token
- Database container: `greenchit-db`
- Database: `greenchit`
- Build version: `0.4.2`

## 3. Synthetic Test Accounts

| Account | Role |
|---|---|
| `acct-claimant-01` | Claimant |
| `acct-manager-01` | Line Manager |
| `acct-finance-01` | Finance |
| `acct-director-01` | Director |

Do not commit passwords or access tokens.

## 4. Required Tools
- Docker Desktop
- Git Bash or WSL
- curl
- jq
- psql

## 5. Folder Structure
- `design/e2e-scenarios.md` – End-to-end scenarios and traceability.
- `design/execution-results.md` – Execution results and evidence.
- `checks/env.sh` – Environment configuration.
- `checks/e2e-01.sh` – Standard Meals claim workflow.
- `checks/wrong-actor.sh` – Wrong-actor and approval-order checks.
- `checks/db-checks.sql` – Database verification queries.
- `exploratory/` – D3 exploratory charter, session notes and evidence.
- `review/` – D4 test review feedback.

## 6. Starting the Application

From the practice-build directory, run:

    docker compose up --build

Open http://localhost:3000.

Check the health endpoint:

    curl -sS http://localhost:3000/api/health | jq .

Expected status: `ok`.

## 7. Execution Summary

Execution date: 10 December 2026.

| Test | Claim ID | API | Database | UI | Status |
|---|---:|---|---|---|---|
| E2E-01 Standard Meals | 1008 | Verified | Verified | Pending | Partially executed |
| E2E-02 Travel LKR 60,000 | 1009 | Verified | Verified | Pending | Partially executed |
| Wrong-actor checks | 1010 | Verified | Verified | Pending | API/DB executed |
| E2E-03 Request information and resubmission | — | Not run | Not run | Not run | Not run |
| E2E-04 Rejection and audit trail | — | Not run | Not run | Not run | Not run |
| E2E-05 Manager-created non-Travel claim | — | Not run | Not run | Not run | Not run |
| E2E-06 Manager-created Travel claim | — | Not run | Not run | Not run | Not run |

## 8. Execution Limitations
- UI screenshots and visual checks are pending.
- Payroll export was not run because it affects all Approved claims.
- The LKR 4,500 Travel variant was not executed.
- E2E-03 to E2E-06 were not executed.
- No Jira defect IDs are recorded in this D2 execution summary.

Refer to `design/execution-results.md` for detailed execution evidence.

## 9. Important Test Notes
1. The practice build requires Finance approval when the amount is `>= LKR 50,000` or the category is Travel.
2. The challenge brief specifies claims over LKR 50,000. Exactly LKR 50,000 is a requirement discrepancy to clarify with the Product Owner.
3. Manager-created claims require verification of Line Manager and Director approval records.
4. Payroll export changes all Approved claims to Paid. Check for unrelated Approved claims before running it.
5. Request IDs are available in the `x-request-id` response header.

## 10. Evidence Requirements
Capture the following where applicable:
- Claim status after each action.
- UI messages and notifications.
- Account and role displayed.
- API requests and responses.
- `x-request-id`.
- Database query output.
- Payroll CSV file, where applicable and safely executed.

Do not mark a scenario Passed until all applicable UI, API and database checks are complete.

## 11. Safety Notes
- Use synthetic test data only.
- Do not commit passwords or access tokens.
- Do not manually delete database rows.
- Avoid rerunning scripts unless additional claims are intended.
- Do not run `docker compose down -v` unless you intend to delete all practice data and evidence.
- Record genuine observations and results. Never invent evidence or Jira defect IDs.