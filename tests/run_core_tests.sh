#!/bin/bash
# Runs the core verification on a clean rebuild and stores the outputs in tests/results/.
# Usage (from the repository root):  bash tests/run_core_tests.sh [mysql-admin-user]
# WARNING: sql/Student_Enrolment_Database.sql drops and recreates student_enrolment_db.
U=${1:-root}; R=tests/results; mkdir -p $R
echo "== 1. build the database ==";           mysql -u$U -t < sql/Student_Enrolment_Database.sql           > $R/01_build_output.txt 2>&1; cat $R/01_build_output.txt | tail -4
echo "== 2. self-test suite (79 tests) ==";   mysql -u$U -t student_enrolment_db -e "CALL sp_selftest();"     > $R/02_selftest_output.txt 2>&1; tail -5 $R/02_selftest_output.txt
echo "== 3. authentication flow ==";          mysql -u$U -t < tests/auth_flow_test.sql                        > $R/03_auth_flow_output.txt 2>&1; grep -c PASS $R/03_auth_flow_output.txt; grep -c FAIL $R/03_auth_flow_output.txt
echo "== 4. least privilege ==";              bash tests/least_privilege_test.sh 2>&1 | grep -v Warning       > $R/04_least_privilege_output.txt; tail -1 $R/04_least_privilege_output.txt
echo "== 5. demonstration queries ==";        mysql -u$U -t --force < sql/Student_Enrolment_Demo_Queries.sql  > $R/05_demo_queries_output.txt 2> $R/05_demo_queries_errors.txt; echo "errors: $(wc -l < $R/05_demo_queries_errors.txt)"
