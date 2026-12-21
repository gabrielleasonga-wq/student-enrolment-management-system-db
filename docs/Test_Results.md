**Project authors:** Gabriel Asonga (202453083002) and Derrick Kwakye (202453083003).

> **Evidence status:** The scripts and output logs in this folder were supplied with the project package. This packaging review did not execute the database against a live MySQL server or independently reproduce the test results. The team should rerun the tests on its own MySQL 8.0 installation and save fresh screenshots or logs before describing the results as independently reproduced.

> **Evidence and reproducibility note:** The SQL test scripts and text outputs in this folder were included in the alternate project package supplied for review. > The outputs are internally consistent with the described test counts, and the scripts are included so they can be rerun. > However, this assistant did not execute MySQL in the current environment (a MySQL server/client was not available), so the reported PASS counts, timings, and concurrency results are **supplied evidence, not independently re-run results in this review**. > Before submission, Gabriel should rerun the core tests on his own MySQL installation and retain his own Workbench/terminal screenshots or logs. Do not represent these results as personally reproduced unless he has run them.

# Test Results

The supplied output logs state a previous verification run: **19 December 2026**, MySQL **8.0.46** on Ubuntu 24.04 (Linux sandbox virtual machine, InnoDB buffer pool 512 MB, binary logging at its default, event scheduler on). Raw outputs are in `tests/results/`. Everything below was executed; nothing is copied from an earlier run.

## 1. Summary

| # | What was checked | Result | Evidence |
|---|---|---|---|
| 1 | Build script `Student_Enrolment_Database.sql` (about 4,700 lines) on an empty server | **0 errors**; 40 tables, 17 views, 50 routines (10 functions + 40 procedures), 34 triggers, 5 events | `results/01_build_output.txt` |
| 2 | Row counts after the build | **1,303** sample rows in 40 tables | build + `information_schema` |
| 3 | Constraint inventory from `information_schema` | 243 columns, 55 foreign keys, 26 UNIQUE, 31 CHECK, 75 secondary indexes (2 FULLTEXT) | `docs/Data_Dictionary.md` |
| 4 | Built-in self-test `CALL sp_selftest()` | **79 passed, 0 failed**, repeatable (run twice on a fresh build, once on the 830,000-row database, once after the concurrency tests) | `results/02_selftest_output.txt` |
| 5 | Authentication flow (`tests/auth_flow_test.sql`) | **15 of 15 PASS** | `results/03_auth_flow_output.txt` |
| 6 | Least-privilege accounts (`tests/least_privilege_test.sh`) | **14 of 14 PASS** | `results/04_least_privilege_output.txt` |
| 7 | Demonstration queries (31 blocks) | executed with **0 errors**; every block returns rows or the expected message | `results/05_demo_queries_*.txt` |
| 8 | Bulk load of about 830,000 rows through all triggers | completed without errors, about 21 s | `results/06_bulk_load_output.txt` |
| 9 | Index and query experiments (E1-E8) | see section 4 | `results/07_perf_*` |
| 10 | Concurrency tests A-D with 6-8 simultaneous clients | **all four as expected**, 0 unexpected errors, no deadlocks | `results/08_concurrency_*` |

## 2. Self-test suite (79 checks, 10 areas)

| Area | Checks | Examples of what is verified |
|---|---|---|
| Eligibility | 3 | an ineligible student cannot apply; duplicate application refused; missing qualification means not eligible |
| Workflow | 6 | illegal status jump refused; application cannot change programme; only an accepted application can be enrolled |
| Validation | 9 | score above the scale maximum, under-age registration, duplicate and malformed e-mail all refused |
| Documents, rewards, community | 5 | private or foreign documents cannot be attached; coin balance cannot go negative; guests cannot like; no double like |
| Institutions | 3 | unapproved institutions cannot publish programmes or posts; only administrators approve |
| Exams | 5 | no exam without an active application; second attempt blocked; answers locked after grading |
| Finance | 13 | overpayment refused; paid invoice takes no more payments; deposit is 10 % of tuition; no invoice paid beyond its amount |
| Scholarships and courses | 8 | threshold and seat limits; 30-credit limit per session; no double registration |
| Accounts and security | 6 | unknown token refused; verified address cannot request another token; wrong current password refused; login attempts logged; role accounts exist |
| Logic and integrity | 19 | eligibility function and grade letters correct; like counters, coin balances, application history and enrolments agree with the real rows |
| Audit | 2 | institution approvals (9) and scholarship decisions (6) are in the audit log |
| **Total** | **79** | all pass |

Most checks try a forbidden operation and expect it to be refused; the rest are read-only consistency checks. The suite gave identical results every time it was run (twice on a fresh build, once on the 830,000-row database and once after the concurrency tests).

## 3. Authentication and security tests

`tests/auth_flow_test.sql` (15 checks, all PASS): new account starts pending and unverified; correct password but unverified e-mail is refused; only the SHA-256 of the verification token is stored; confirming the token activates the account; correct login succeeds; unknown e-mail and wrong password give the same answer (no account enumeration); the fifth consecutive wrong password locks the account for 15 minutes; a correct password during the lock is still refused; after the lock expires the account works and the counters reset; the old password is rejected after a change and the new one accepted; every attempt is written to `login_log`; the password change is written to `audit_log`.

`tests/least_privilege_test.sh` (14 checks, all PASS): the guest account cannot read `app_user` or `student` but can read the public catalogue view; the student account cannot read `payment`, cannot delete applications and cannot record payments; the institution account cannot read accounts or issue invoices; the finance account can read the invoice view but not `student`; the admin account has full access.

## 4. Performance experiments (database with about 830,000 extra rows)

Method: the generator `sp_generate_bulk_data()` loads 50,000 students (and accounts), 150,000 qualifications, 150,000 applications (then 83,333 status updates), 10,000 directory institutions and about 99,600 post likes through the normal triggers. Each query is timed with a microsecond timer inside one session: one warm-up run and 5 timed runs; the median is shown. "Without index" uses an `IGNORE INDEX` hint, so the data and the query are identical.

Bulk load (seconds, rows per second): `app_user` 0.54 s; `student` 1.42 s; `student_qualification` 2.65 s; `application` 6.45 s (23,240 rows/s); status updates 5.20 s; `institution` 0.56 s; `post_like` 4.41 s.

| ID | Query | Without index | With index | Speed-up |
|---|---|---|---|---|
| E1 | applications by status and 2-hour window (46 rows) | 25.98 ms | 0.10 ms | about 255x |
| E2 | student by exact name (3 rows) | 7.39 ms | 0.11 ms | about 67x |
| E3 | institution search "Kumasi" (333 rows): `LIKE '%..%'` vs FULLTEXT | 3.47 ms | 0.15 ms | about 24x |
| E4 | login lookup by e-mail | 6.33 ms | 0.04 ms | about 154x |
| E6 | top-10 liked posts: `COUNT` over `post_like` vs stored counter | 8.94 ms | 0.13 ms | about 69x |
| E8 | unread notifications of one user | 10.63 ms | 0.06 ms | about 193x |

**E5 (low-selectivity aggregation, 100,000 of 150,000 rows are "submitted")**: all indexes ignored 147 ms; optimizer's choice 26 ms; covering index forced 41 ms. The optimizer's own plan changed between two complete runs (188 ms in an earlier run, 26 ms in this one) because index statistics are sampled, so a forced index is not always better and an index is not always used.

**E7 (eligibility of all 50,030 students for one programme, 4,399 eligible; the three formulations return identical results)**: function per row 997 ms; set-based `NOT EXISTS` 162 ms; relational division (`GROUP BY ... HAVING`) 78 ms. The function is convenient but about 13x slower than the set-based form.

Views and procedures on the large database: `v_institution_dashboard` 259 ms; `v_coin_leaderboard` (top 10) 58 ms; `sp_student_eligible_programmes` 2.4 ms; `sp_institution_applications` 83 ms; `sp_programme_match` 1,059 ms; `sp_enrolment_statistics` 343 ms; `sp_selftest` 830 ms (79 of 79 pass on the large database).

Storage after the load (MB, data / index): `application` 11.5 / 16.5; `application_status_history` 16.6 / 7.5; `notification` 11.5 / 3.5; `student_qualification` 5.5 / 7.0; `app_user` 6.5 / 5.0; `student` 3.5 / 7.1; `post_like` 3.5 / 2.5; `institution` 1.5 / 2.7.

## 5. Concurrency tests (simultaneous clients, `run_concurrency_tests.py`)

| Test | Scenario | Expected | Observed |
|---|---|---|---|
| A | 8 clients x 250 coin credits to one student | +2,000 coins, ledger = balance, no errors | +2,000; ledger equals balance; 0 errors |
| B | 8 clients x 20 attempts to spend 30 coins from a balance of 100 | exactly 3 succeed, final balance 10 | 3 succeeded, 157 refused ("Insufficient"), final 10 |
| C | 6 clients enrol 6 accepted applicants in a programme with 1 seat | 1 enrolment, 5 refused | 1 enrolled, 5 refused ("No seats left") |
| D | 8 clients x 10 payments of 15 against an invoice of 100 | 6 succeed (90), the rest refused | 6 succeeded (90.00), 74 refused, invoice `part_paid` |

After the concurrency tests the self-test still passed 79 of 79.

## 6. What was **not** tested

- Execution on Windows/macOS or in MySQL Workbench by this verification run (the author's own Workbench run succeeded: 40 / 17 / 50 / 34 / 5, see the report); MySQL 8.0.46 on Linux was used here.
- MariaDB and MySQL versions before 8.0.19 are not supported.
- No application front-end or network-level (TLS) testing; no load test beyond the sizes above.
- Absolute timings depend on the hardware; the ratios are the result that matters.
