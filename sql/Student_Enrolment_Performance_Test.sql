-- Project authors: Gabriel Asonga (202453083002) and Derrick Kwakye (202453083003)
-- =====================================================================
-- STUDENT ENROLMENT MANAGEMENT SYSTEM - PERFORMANCE TEST DATA GENERATOR
-- Run AFTER Student_Enrolment_Database.sql, on a SCRATCH copy of the database.
-- It adds about 830,000 rows (50,000 students, 150,000 applications, ...)
-- through the normal constraints and triggers. To return to the clean sample
-- data, simply run Student_Enrolment_Database.sql again.
-- Usage:   CALL sp_generate_bulk_data();   -- returns the load-time table
-- NOTE: this file adds one helper procedure (sp_generate_bulk_data), so the
--       object count reported by the main script (50 routines) becomes 51.
-- =====================================================================
USE student_enrolment_db;

DROP PROCEDURE IF EXISTS sp_generate_bulk_data;

DELIMITER $$

CREATE PROCEDURE sp_generate_bulk_data()
BEGIN
    DECLARE t0 DATETIME(6);
    DECLARE v_rows INT;
    DECLARE v_app0 INT UNSIGNED;
    DECLARE v_approved INT;
    DECLARE v_hash CHAR(64) DEFAULT SHA2('bulk-demo-password', 256);

    SET SESSION cte_max_recursion_depth = 200000;

    DROP TEMPORARY TABLE IF EXISTS t_bulk_timing;
    CREATE TEMPORARY TABLE t_bulk_timing (
        step VARCHAR(70), row_count INT, seconds DECIMAL(8,2), rows_per_second INT);
    DROP TEMPORARY TABLE IF EXISTS t_seq;
    CREATE TEMPORARY TABLE t_seq (n INT PRIMARY KEY);
    INSERT INTO t_seq
    WITH RECURSIVE s(n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM s WHERE n < 150000)
    SELECT n FROM s;

    -- 1. accounts ------------------------------------------------------
    SET t0 = SYSDATE(6);
    INSERT INTO app_user (email, password_hash, role_id, status, email_verified)
    SELECT CONCAT('bulk', n, '@bulk.example.com'), v_hash,
           (SELECT role_id FROM role WHERE role_name = 'student'), 'active', 1
      FROM t_seq WHERE n <= 50000;
    SET v_rows = ROW_COUNT();
    INSERT INTO t_bulk_timing VALUES ('app_user', v_rows,
        TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6,
        v_rows / (TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6));

    DROP TEMPORARY TABLE IF EXISTS t_students;
    CREATE TEMPORARY TABLE t_students (n INT PRIMARY KEY, student_id INT UNSIGNED NOT NULL);
    INSERT INTO t_students
    SELECT s.n, u.user_id FROM t_seq s
      JOIN app_user u ON u.email = CONCAT('bulk', s.n, '@bulk.example.com')
     WHERE s.n <= 50000;

    -- 2. students (role and minimum-age trigger) -------------------------
    SET t0 = SYSDATE(6);
    INSERT INTO student (student_id, first_name, last_name, date_of_birth, gender,
                         country_id, education_level_id, field_id)
    SELECT student_id,
           ELT(1 + n MOD 8, 'Ama','Kofi','Li','Wei','Fatima','Omar','Elena','Ivan'),
           CONCAT('Surname', n MOD 20000),
           DATE_SUB('2006-01-01', INTERVAL (n MOD 3000) DAY),
           ELT(1 + n MOD 3, 'female','male','other'),
           1 + n MOD 45, 1 + n MOD 5, 1 + n MOD 15
      FROM t_students;
    SET v_rows = ROW_COUNT();
    INSERT INTO t_bulk_timing VALUES ('student (role and age trigger)', v_rows,
        TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6,
        v_rows / (TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6));

    -- 3. qualifications (score-range trigger) ----------------------------
    SET t0 = SYSDATE(6);
    INSERT INTO student_qualification (student_id, qual_type_id, score, year_obtained)
    SELECT st.student_id, q.t,
           CASE q.t WHEN 1 THEN 50 + (st.n * 7) MOD 51
                    WHEN 4 THEN 4 + ((st.n * 3) MOD 50) / 10
                    ELSE 40 + (st.n * 11) MOD 61 END,
           2024
      FROM t_students st
      CROSS JOIN (SELECT 1 AS t UNION ALL SELECT 4 UNION ALL SELECT 7) q;
    SET v_rows = ROW_COUNT();
    INSERT INTO t_bulk_timing VALUES ('student_qualification (range trigger)', v_rows,
        TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6,
        v_rows / (TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6));

    -- 4. applications (validation trigger + history trigger) -------------
    SELECT COALESCE(MAX(application_id), 0) INTO v_app0 FROM application;
    SET t0 = SYSDATE(6);
    INSERT INTO application (student_id, programme_id, status, statement, submitted_at)
    SELECT st.student_id, 1 + ((st.n * 5 + k.k * 13) MOD 42), 'submitted', 'Bulk test application',
           DATE_SUB(NOW(), INTERVAL ((st.n * 7 + k.k * 131) MOD 86400) MINUTE)
      FROM t_students st
      CROSS JOIN (SELECT 0 AS k UNION ALL SELECT 1 UNION ALL SELECT 2) k;
    SET v_rows = ROW_COUNT();
    INSERT INTO t_bulk_timing VALUES ('application (+ history trigger)', v_rows,
        TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6,
        v_rows / (TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6));

    -- 5. status updates (workflow + history + notification triggers) -----
    SET t0 = SYSDATE(6);
    UPDATE application SET status = 'under_review'
     WHERE application_id > v_app0 AND (application_id - v_app0) MOD 3 = 0;
    SET v_rows = ROW_COUNT();
    UPDATE application SET status = 'offered'
     WHERE application_id > v_app0 AND status = 'under_review'
       AND (application_id - v_app0) MOD 9 IN (0, 3);
    SET v_rows = v_rows + ROW_COUNT();
    INSERT INTO t_bulk_timing VALUES ('application status updates (3 triggers)', v_rows,
        TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6,
        v_rows / (TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6));

    -- 6. directory institutions ------------------------------------------
    SET t0 = SYSDATE(6);
    INSERT INTO institution (institution_name, country_id, city, institution_type, approval_status)
    SELECT CONCAT('Directory Institute ', n), 1 + n MOD 45,
           ELT(1 + n MOD 30, 'Kumasi','Accra','Lagos','Nairobi','Cairo','Beijing','Nanjing','Shanghai',
              'Tokyo','Seoul','Delhi','Mumbai','London','Oxford','Paris','Berlin','Madrid','Rome',
              'Dublin','Toronto','Vancouver','Boston','Chicago','Sydney','Perth','Auckland','Lima',
              'Bogota','Cape Town','Dubai'),
           'public', 'listed'
      FROM t_seq WHERE n <= 10000;
    SET v_rows = ROW_COUNT();
    INSERT INTO t_bulk_timing VALUES ('institution (directory)', v_rows,
        TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6,
        v_rows / (TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6));

    -- 7. posts and likes (a temp table avoids MySQL error 1442: a statement
    --    may not read table post while its own trigger updates post) -------
    SELECT COUNT(*) INTO v_approved FROM institution WHERE approval_status = 'approved';
    INSERT INTO post (institution_id, title, body, audience)
    SELECT a.institution_id, CONCAT('Bulk post ', s.n), 'Bulk post body', 'public'
      FROM t_seq s
      JOIN (SELECT institution_id, ROW_NUMBER() OVER (ORDER BY institution_id) - 1 AS rn
              FROM institution WHERE approval_status = 'approved') a
        ON a.rn = s.n MOD v_approved
     WHERE s.n <= 500;

    DROP TEMPORARY TABLE IF EXISTS t_post;
    CREATE TEMPORARY TABLE t_post (rn INT PRIMARY KEY, post_id INT UNSIGNED NOT NULL);
    INSERT INTO t_post
    SELECT CAST(SUBSTRING(title, 11) AS UNSIGNED) - 1, post_id FROM post WHERE title LIKE 'Bulk post %';
    DROP TEMPORARY TABLE IF EXISTS t_j;
    CREATE TEMPORARY TABLE t_j (j INT PRIMARY KEY);
    INSERT INTO t_j SELECT n FROM t_seq WHERE n <= 400;

    SET t0 = SYSDATE(6);
    INSERT INTO post_like (post_id, user_id)
    SELECT p.post_id, st.student_id
      FROM t_post p
      JOIN t_j j ON j.j <= 1 + (p.rn * 37) MOD 399
      JOIN t_students st ON st.n = ((p.rn * 100 + j.j) MOD 50000) + 1;
    SET v_rows = ROW_COUNT();
    INSERT INTO t_bulk_timing VALUES ('post_like (+ validation and counter triggers)', v_rows,
        TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6,
        v_rows / (TIMESTAMPDIFF(MICROSECOND, t0, SYSDATE(6)) / 1e6));

    ANALYZE TABLE app_user, student, student_qualification, application, application_status_history,
                  institution, post, post_like, notification;

    SELECT step, row_count, seconds, rows_per_second FROM t_bulk_timing;
END$$

DELIMITER ;

-- CALL sp_generate_bulk_data();
