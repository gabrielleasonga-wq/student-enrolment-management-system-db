#!/bin/bash
# LEAST-PRIVILEGE TEST: logs in as the five application accounts created by the main script
# (see SECTION 27) and checks that each can do only what its role allows.
# Usage: bash least_privilege_test.sh      (needs the mysql client; MySQL running on localhost)
DB=student_enrolment_db
pass=0; fail=0
check() {   # check "<description>" <expected: ok|denied> <user> <password> "<sql>"
  out=$(mysql -u"$3" -p"$4" "$DB" -e "$5" 2>&1)
  if echo "$out" | grep -q "ERROR 1142\|ERROR 1370\|ERROR 1044"; then got=denied; else got=ok; fi
  if [ "$got" = "$2" ]; then echo "PASS  $1"; pass=$((pass+1)); else echo "FAIL  $1  (expected $2, got $got)"; echo "$out" | head -3; fail=$((fail+1)); fi
}
check "guest  : SELECT on app_user is denied"                    denied enrol_guest_app 'Guest#Enrol2026' "SELECT COUNT(*) FROM app_user"
check "guest  : SELECT on student is denied"                     denied enrol_guest_app 'Guest#Enrol2026' "SELECT COUNT(*) FROM student"
check "guest  : may read the public programme catalogue view"    ok     enrol_guest_app 'Guest#Enrol2026' "SELECT COUNT(*) FROM v_programme_catalog"
check "guest  : may NOT read the coin leaderboard view"          denied enrol_guest_app 'Guest#Enrol2026' "SELECT COUNT(*) FROM v_coin_leaderboard"
check "student: SELECT on payment is denied"                     denied enrol_student_app 'Student#Enrol2026' "SELECT COUNT(*) FROM payment"
check "student: DELETE on application is denied"                 denied enrol_student_app 'Student#Enrol2026' "DELETE FROM application WHERE application_id = 0"
check "student: may read the coin leaderboard view"              ok     enrol_student_app 'Student#Enrol2026' "SELECT COUNT(*) FROM v_coin_leaderboard"
check "student: may NOT record a payment (finance only)"         denied enrol_student_app 'Student#Enrol2026' "CALL sp_record_payment(1, 1, 'card', 'X', @p)"
check "institution: SELECT on app_user is denied"                denied enrol_institution_app 'Inst#Enrol2026' "SELECT COUNT(*) FROM app_user"
check "institution: may read its dashboard view"                 ok     enrol_institution_app 'Inst#Enrol2026' "SELECT COUNT(*) FROM v_institution_dashboard"
check "institution: may NOT issue invoices (finance only)"       denied enrol_institution_app 'Inst#Enrol2026' "CALL sp_issue_invoice(1,'application_fee',10,'USD',5,@i)"
check "finance: may read the invoice status view"                ok     enrol_finance_app 'Finance#Enrol2026' "SELECT COUNT(*) FROM v_invoice_status"
check "finance: SELECT on student is denied"                     denied enrol_finance_app 'Finance#Enrol2026' "SELECT COUNT(*) FROM student"
check "admin  : full access to the schema"                       ok     enrol_admin 'Admin#Enrol2026' "SELECT COUNT(*) FROM app_user"
echo; echo "least-privilege checks: $pass passed, $fail failed"; [ $fail -eq 0 ]
