# Student Enrolment Management System (MySQL)

Final project for **Database Fundamentals & Systems (Level 300)**, Nanjing University of Information Science & Technology.
Project authors: Gabriel Asonga (202453083002) and Derrick Kwakye (202453083003)

**Course submission note:** The test outputs under `tests/results/` are included as supplied evidence files. They have not been independently re-executed in this packaging session; re-run the tests in your own MySQL environment before relying on them as your personal execution evidence.

A relational database for international student enrolment: applicants and guests, institutions and programmes, entry-requirement matching, applications with a status workflow, enrolment and course registration, fees and payments, scholarships, online exams, a community feed with reward coins, notifications and an audit trail.

| Object | Count |
|---|---|
| Tables (3NF, InnoDB, utf8mb4) | 40 |
| Columns | 243 |
| Foreign keys / UNIQUE / CHECK constraints | 55 / 26 / 31 |
| Secondary indexes (2 FULLTEXT) | 75 |
| Views | 17 |
| Stored routines (10 functions + 40 procedures) | 50 |
| Triggers | 34 |
| Scheduled events | 5 |
| Sample rows | 1,303 |

## Repository contents

```
README.md                         this file
sql/
  Student_Enrolment_Database.sql          the complete database (schema, rules, sample data, accounts, self-test)
  Student_Enrolment_Demo_Queries.sql      31 demonstration queries (used for the report screenshots)
  Student_Enrolment_Performance_Test.sql  bulk-data generator (about 830,000 rows) for the performance experiments
docs/

  Data_Dictionary.md / .csv               every table and column (type, key, default, description)
  Test_Results.md                         what was tested, how, and the measured results
tests/
  run_core_tests.sh                       build + self-test + authentication + privileges + demo queries
  auth_flow_test.sql                      15 authentication checks (register, verify, login, lockout, password change)
  least_privilege_test.sh                 14 role-permission checks using the five application accounts
  run_performance_experiments.py          index and query-formulation experiments (Section 4 of the report)
  run_concurrency_tests.py                four multi-client concurrency tests
  results/                                raw output of the last full run
```

## Requirements

MySQL **8.0.19 or later** (the script uses CHECK constraints, window functions, recursive CTEs, FULLTEXT and JSON). It was developed in MySQL Workbench and the full verification was run on MySQL 8.0.46 (Ubuntu 24.04). The command-line client and Python 3 are needed only for the scripts in `tests/`.

## Quick start

1. **Build the database.** In MySQL Workbench open `sql/Student_Enrolment_Database.sql` and run it (lightning-bolt button), or from a terminal:
   ```
   mysql -u root -p < sql/Student_Enrolment_Database.sql
   ```
   The script **drops and recreates** `student_enrolment_db`. The last result set must read: 40 tables, 17 views, 50 routines, 34 triggers, 5 events.
2. **Run the built-in self-test** (79 automated checks: forbidden operations must be refused, and the stored data must stay consistent):
   ```
   USE student_enrolment_db;
   CALL sp_selftest();        -- expected: passed 79, failed 0, total 79
   ```
3. **Try the demonstration queries:** open `sql/Student_Enrolment_Demo_Queries.sql` and run the numbered blocks one at a time.
4. **Run everything automatically** (from the repository root, MySQL running locally):
   ```
   bash tests/run_core_tests.sh root
   ```
5. **Performance and concurrency experiments (optional, use a scratch database).**
   ```
   mysql -u root -p < sql/Student_Enrolment_Database.sql
   mysql -u root -p < sql/Student_Enrolment_Performance_Test.sql
   mysql -u root -p student_enrolment_db -e "CALL sp_generate_bulk_data();"   # about 20-30 s
   cd tests
   python3 run_performance_experiments.py root results/07_perf_results.json
   python3 run_concurrency_tests.py root
   ```
   Re-run `Student_Enrolment_Database.sql` afterwards to return to the clean sample data.

## Design highlights

- **Business rules live in the database**: 19 rules (BR1-BR19) enforced by constraints, triggers and procedures, e.g. the application status machine (draft -> submitted -> under_review -> offered -> accepted -> enrolled), no overbooking of seats, no overpayment of an invoice, no negative coin balance, minimum student age, score ranges per qualification.
- **Data-driven eligibility**: entry requirements are rows in `programme_requirement`; `fn_is_eligible` and `sp_student_eligible_programmes` do the matching by relational division.
- **Security**: e-mail verification with hashed one-time tokens, 5-failure account lockout for 15 minutes, a login log, an audit log, and five least-privilege MySQL accounts (guest, student, institution, finance, admin) that reach the data only through views and stored procedures.
- **Concurrency**: critical procedures lock the rows they decide on (`SELECT ... FOR UPDATE`) so simultaneous clients cannot take the last seat or overpay an invoice.
- **Scheduled maintenance**: 5 events (purge expired verification tokens, purge old notifications, mark overdue invoices, close programmes past their deadline, expire unfinished exam attempts).

## Known limitations (honest notes)

- **Password hashing is a demo.** The database stores the SHA-256 digest that the *application* must compute; it is **not salted**. A real deployment should hash with bcrypt or Argon2 in the application layer. The e-mail verification token is a random value, and only its SHA-256 is stored.
- **Demo passwords are in the script.** The five MySQL application accounts are created with demo passwords written in `SECTION 27` of the script. They are for coursework only; change them before any real use and never reuse them elsewhere.
- **No application front-end.** The project is the database layer; the "applications" are the stored procedures, views and accounts.
- **Performance numbers depend on the machine** (see `docs/Test_Results.md`); the ratios, not the absolute milliseconds, are the finding.
- `Student_Enrolment_Performance_Test.sql` adds one helper procedure (`sp_generate_bulk_data`) and a lot of data: run it only on a scratch copy.


## Entity-relationship diagram

The repository contains one canonical diagram: `docs/ER_Diagram.png`. It is a PNG conversion of the ER diagram exported by the project team from MySQL Workbench and supplied for this final review. The same image is embedded as Figure 1 in the report.
