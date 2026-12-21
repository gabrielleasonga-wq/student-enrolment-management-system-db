-- Project authors: Gabriel Asonga (202453083002) and Derrick Kwakye (202453083003)
-- =====================================================================
-- STUDENT ENROLMENT MANAGEMENT SYSTEM - DEMONSTRATION QUERIES
-- Run AFTER Student_Enrolment_Database.sql (clean sample data).
-- 31 numbered blocks; each can be executed on its own in MySQL Workbench
-- (select the block and press Ctrl+Enter) and used for report screenshots.
-- Blocks 22 and 23 use START TRANSACTION ... ROLLBACK, so they leave no data behind.
-- =====================================================================
USE student_enrolment_db;

-- 01 Catalogue: open programmes with country, level, field and fee
SELECT programme_id, programme_name, institution_name, country_name, level_name, tuition_fee, currency, application_deadline
  FROM v_programme_catalog WHERE is_open = 1 ORDER BY country_name, programme_name LIMIT 15;

-- 02 Entry requirements of one programme (data-driven rules)
SELECT programme_name, institution_name, qual_name, min_score, max_score FROM v_programme_requirements WHERE programme_id = 1;

-- 03 Seat availability and fill rate
SELECT programme_name, institution_name, seats, enrolled, seats_left, fill_rate_pct FROM v_programme_seat_availability ORDER BY fill_rate_pct DESC LIMIT 10;

-- 04 Eligibility matching: programmes one student qualifies for (procedure)
CALL sp_student_eligible_programmes((SELECT user_id FROM app_user WHERE email = 'ama.mensah@example.com'), NULL, NULL);

-- 05 Eligibility function: who can apply to programme 1? (relational division)
SELECT s.student_id, CONCAT(s.first_name, ' ', s.last_name) AS student, fn_is_eligible(s.student_id, 1) AS eligible FROM student s ORDER BY eligible DESC, s.student_id;

-- 06 Gap analysis: why is a student NOT eligible? (missing or too-low qualification)
SELECT s.student_id, CONCAT(s.first_name, ' ', s.last_name) AS student, qt.qual_name, r.min_score AS required, q.score AS achieved,
       CASE WHEN q.score IS NULL THEN 'missing' ELSE 'too low' END AS gap
  FROM student s
  JOIN programme_requirement r ON r.programme_id = 3
  JOIN qualification_type qt ON qt.qual_type_id = r.qual_type_id
  LEFT JOIN student_qualification q ON q.student_id = s.student_id AND q.qual_type_id = r.qual_type_id
 WHERE q.score IS NULL OR q.score < r.min_score
 ORDER BY s.student_id LIMIT 15;

-- 07 GROUP BY with HAVING: programmes with at least 2 applications
SELECT p.programme_name, COUNT(*) AS applications FROM application a JOIN programme p ON p.programme_id = a.programme_id
 GROUP BY p.programme_id, p.programme_name HAVING COUNT(*) >= 2 ORDER BY applications DESC;

-- 08 Subquery: students whose high-school average is above the overall average
SELECT s.student_id, CONCAT(s.first_name, ' ', s.last_name) AS student, q.score
  FROM student s JOIN student_qualification q ON q.student_id = s.student_id AND q.qual_type_id = 1
 WHERE q.score > (SELECT AVG(score) FROM student_qualification WHERE qual_type_id = 1) ORDER BY q.score DESC;

-- 09 Correlated subquery: each institution's most expensive programme
SELECT i.institution_name, p.programme_name, p.tuition_fee
  FROM programme p JOIN institution i ON i.institution_id = p.institution_id
 WHERE p.tuition_fee = (SELECT MAX(p2.tuition_fee) FROM programme p2 WHERE p2.institution_id = p.institution_id) ORDER BY p.tuition_fee DESC LIMIT 10;

-- 10 Window function: students ranked by country on coin balance
SELECT student_id, country_id, coin_balance, RANK() OVER (PARTITION BY country_id ORDER BY coin_balance DESC) AS rank_in_country FROM student ORDER BY country_id, rank_in_country LIMIT 15;

-- 11 Common table expression: application funnel with share of total
WITH funnel AS (SELECT status, COUNT(*) AS n FROM application GROUP BY status)
SELECT status, n, ROUND(100 * n / SUM(n) OVER (), 1) AS pct FROM funnel ORDER BY n DESC;

-- 12 UNION: all e-mail addresses with their role in one list
SELECT u.email, 'student' AS kind FROM app_user u JOIN student s ON s.student_id = u.user_id
UNION ALL SELECT u.email, 'institution' FROM app_user u JOIN institution i ON i.user_id = u.user_id
UNION ALL SELECT u.email, 'guest' FROM app_user u JOIN guest_profile g ON g.guest_id = u.user_id ORDER BY kind, email;

-- 13 FULLTEXT search on institutions
SELECT institution_name, city FROM institution WHERE MATCH(institution_name, city) AGAINST('Dublin' IN NATURAL LANGUAGE MODE);

-- 14 FULLTEXT search on programmes
SELECT programme_id, programme_name FROM programme WHERE MATCH(programme_name) AGAINST('Engineering' IN NATURAL LANGUAGE MODE);

-- 15 JSON audit queries: who approved which institution
SELECT a.record_id AS institution_id, i.institution_name, JSON_UNQUOTE(JSON_EXTRACT(a.details, '$.old')) AS old_status,
       JSON_UNQUOTE(JSON_EXTRACT(a.details, '$.new')) AS new_status, a.logged_at
  FROM audit_log a JOIN institution i ON i.institution_id = a.record_id WHERE a.action_type = 'APPROVAL_CHANGE' ORDER BY a.logged_at;

-- 16 Finance: billed, paid and outstanding per student and currency
SELECT student_name, currency, billed, paid, outstanding FROM v_student_finance ORDER BY outstanding DESC;

-- 17 Finance: invoices with paid amount and balance
SELECT invoice_id, invoice_type, student_name, amount, currency, paid, balance, due_date, status FROM v_invoice_status ORDER BY invoice_id;

-- 18 Revenue report for one institution (procedure)
CALL sp_revenue_report(1, '2020-01-01', '2030-12-31');

-- 19 Enrolment statistics per programme for the current session (procedure)
CALL sp_enrolment_statistics(2);

-- 20 Online exam results with letter grade and PASS/FAIL
SELECT exam_title, student_name, status, score, grade, outcome FROM v_exam_results ORDER BY exam_id, score DESC;

-- 21 Course roster for the registered courses
SELECT course_code, course_title, session_label, matric_number, student_name, status FROM v_course_roster ORDER BY course_code, student_name;

-- 22 Rolled-back account-lockout demonstration: five wrong passwords lock the account, then ROLLBACK
START TRANSACTION;
SET @h = SHA2('not-the-password', 256);
CALL sp_authenticate('admin@enrolment.example', @h, '10.0.0.9', @r1, @u);
CALL sp_authenticate('admin@enrolment.example', @h, '10.0.0.9', @r2, @u);
CALL sp_authenticate('admin@enrolment.example', @h, '10.0.0.9', @r3, @u);
CALL sp_authenticate('admin@enrolment.example', @h, '10.0.0.9', @r4, @u);
CALL sp_authenticate('admin@enrolment.example', @h, '10.0.0.9', @r5, @u);
SELECT @r1, @r2, @r3, @r4, @r5 AS fifth_attempt_result, (SELECT locked_until FROM app_user WHERE email = 'admin@enrolment.example') AS locked_until;
ROLLBACK;
SELECT locked_until, failed_login_count FROM app_user WHERE email = 'admin@enrolment.example';   -- back to NULL / 0

-- 23 ROLLBACK demonstration: a row inserted and then undone
START TRANSACTION;
INSERT INTO field_of_study (field_name) VALUES ('Temporary demo field');
SELECT COUNT(*) AS rows_inside_transaction FROM field_of_study WHERE field_name = 'Temporary demo field';
ROLLBACK;
SELECT COUNT(*) AS rows_after_rollback FROM field_of_study WHERE field_name = 'Temporary demo field';

-- 24 Complete status history of one application (audit trail)
SELECT h.history_id, h.old_status, h.new_status, h.changed_by, h.changed_at FROM application_status_history h WHERE h.application_id = 1 ORDER BY h.history_id;

-- 25 Institution dashboard
SELECT institution_name, programmes, total_applications, submitted, under_review, offered, accepted_or_enrolled, rejected FROM v_institution_dashboard WHERE total_applications > 0 ORDER BY total_applications DESC;

-- 26 Scholarships: seats, awards and applicants
SELECT scholarship_name, institution_name, amount, currency, seats, awarded, seats_left, applicants FROM v_scholarship_overview;

-- 27 Community: public posts and the coin leaderboard (RANK() OVER)
SELECT title, institution_name, like_count FROM v_public_posts ORDER BY like_count DESC LIMIT 5;
SELECT position, student, coin_balance FROM v_coin_leaderboard LIMIT 10;

-- 28 Enrolment by student country
SELECT country_name, enrolled_students, applications FROM v_enrolment_by_country ORDER BY enrolled_students DESC, applications DESC LIMIT 10;

-- 29 Integrity check: stored counters equal the real rows (expect 0 mismatches in both lines)
SELECT COUNT(*) AS like_counter_mismatches FROM post p WHERE p.like_count <> (SELECT COUNT(*) FROM post_like l WHERE l.post_id = p.post_id);
SELECT COUNT(*) AS coin_balance_mismatches FROM student s WHERE s.coin_balance <> (SELECT COALESCE(SUM(amount), 0) FROM coin_transaction c WHERE c.student_id = s.student_id);

-- 30 LEFT JOIN anti-join: institutions that have not received any application yet
SELECT i.institution_id, i.institution_name, i.approval_status
  FROM institution i
  LEFT JOIN programme p ON p.institution_id = i.institution_id
  LEFT JOIN application a ON a.programme_id = p.programme_id
 GROUP BY i.institution_id, i.institution_name, i.approval_status
HAVING COUNT(a.application_id) = 0 ORDER BY i.institution_name LIMIT 10;

-- 31 Date functions: applications per month with running total
SELECT DATE_FORMAT(submitted_at, '%Y-%m') AS month_submitted, COUNT(*) AS applications,
       SUM(COUNT(*)) OVER (ORDER BY DATE_FORMAT(submitted_at, '%Y-%m')) AS running_total
  FROM application WHERE submitted_at IS NOT NULL GROUP BY DATE_FORMAT(submitted_at, '%Y-%m') ORDER BY month_submitted;
