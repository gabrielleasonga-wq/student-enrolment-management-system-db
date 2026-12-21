-- Project authors: Gabriel Asonga (202453083002) and Derrick Kwakye (202453083003)
-- IMPORTANT SAFETY NOTE:
-- This script contains DROP DATABASE IF EXISTS student_enrolment_db.
-- Back up any existing database with that name before running this file.
-- The script rebuilds the database from scratch.
--
-- =====================================================================
-- STUDENT ENROLMENT MANAGEMENT SYSTEM  (database: student_enrolment_db)
-- Course   : Database Fundamentals & Systems - Level 300 final project
-- Platform : MySQL 8.0.19 or later (InnoDB, utf8mb4)
-- Scope    : applicants, institutions, programmes and entry requirements,
--            applications, enrolment, course registration, fees and payments,
--            scholarships, entrance exams, documents, notifications, security
-- Run      : MySQL Workbench > File > Open SQL Script > Execute (as root)
-- =====================================================================

SET FOREIGN_KEY_CHECKS = 0;
DROP DATABASE IF EXISTS student_enrolment_db;
SET FOREIGN_KEY_CHECKS = 1;

CREATE DATABASE student_enrolment_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE student_enrolment_db;

-- ---------------------------------------------------------------------
-- SECTION 1: REFERENCE TABLES
-- ---------------------------------------------------------------------

CREATE TABLE role (
    role_id     TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    role_name   VARCHAR(20)  NOT NULL,
    description VARCHAR(150) NOT NULL,
    CONSTRAINT pk_role PRIMARY KEY (role_id),
    CONSTRAINT uq_role_name UNIQUE (role_name)
) ENGINE = InnoDB;

CREATE TABLE country (
    country_id   SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    iso_code     CHAR(2)     NOT NULL,
    country_name VARCHAR(80) NOT NULL,
    region       VARCHAR(40) NOT NULL,
    CONSTRAINT pk_country PRIMARY KEY (country_id),
    CONSTRAINT uq_country_iso UNIQUE (iso_code),
    CONSTRAINT uq_country_name UNIQUE (country_name)
) ENGINE = InnoDB;

CREATE TABLE education_level (
    level_id   TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    level_name VARCHAR(40) NOT NULL,
    rank_order TINYINT UNSIGNED NOT NULL,
    CONSTRAINT pk_education_level PRIMARY KEY (level_id),
    CONSTRAINT uq_level_name UNIQUE (level_name),
    CONSTRAINT uq_level_rank UNIQUE (rank_order)
) ENGINE = InnoDB;

CREATE TABLE field_of_study (
    field_id   SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    field_name VARCHAR(80) NOT NULL,
    CONSTRAINT pk_field PRIMARY KEY (field_id),
    CONSTRAINT uq_field_name UNIQUE (field_name)
) ENGINE = InnoDB;

CREATE TABLE qualification_type (
    qual_type_id SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    qual_name    VARCHAR(80)  NOT NULL,
    max_score    DECIMAL(6,2) NOT NULL,
    description  VARCHAR(200) NULL,
    CONSTRAINT pk_qual_type PRIMARY KEY (qual_type_id),
    CONSTRAINT uq_qual_name UNIQUE (qual_name),
    CONSTRAINT ck_qual_max CHECK (max_score > 0)
) ENGINE = InnoDB;

CREATE TABLE document_type (
    doc_type_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    type_name   VARCHAR(50) NOT NULL,
    CONSTRAINT pk_document_type PRIMARY KEY (doc_type_id),
    CONSTRAINT uq_document_type UNIQUE (type_name)
) ENGINE = InnoDB;

CREATE TABLE academic_session (
    session_id    SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    session_label VARCHAR(9) NOT NULL,
    start_date    DATE       NOT NULL,
    end_date      DATE       NOT NULL,
    is_current    TINYINT(1) NOT NULL DEFAULT 0,
    CONSTRAINT pk_academic_session PRIMARY KEY (session_id),
    CONSTRAINT uq_session_label UNIQUE (session_label),
    CONSTRAINT ck_session_dates CHECK (end_date > start_date),
    CONSTRAINT ck_session_label CHECK (session_label REGEXP '^[0-9]{4}/[0-9]{4}$')
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SECTION 2: ACCOUNTS AND PROFILES
-- app_user is the supertype; student, institution and guest_profile
-- are subtypes that share the user_id key.
-- ---------------------------------------------------------------------

CREATE TABLE app_user (
    user_id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
    email              VARCHAR(120) NOT NULL,
    password_hash      CHAR(64)     NOT NULL COMMENT 'SHA-256 hex digest for the demo; production should use bcrypt or Argon2',
    role_id            TINYINT UNSIGNED NOT NULL,
    status             ENUM('pending','active','suspended','deleted') NOT NULL DEFAULT 'pending',
    email_verified     TINYINT(1)   NOT NULL DEFAULT 0,
    failed_login_count TINYINT UNSIGNED NOT NULL DEFAULT 0,
    locked_until       DATETIME     NULL,
    created_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_login_at      DATETIME     NULL,
    CONSTRAINT pk_app_user PRIMARY KEY (user_id),
    CONSTRAINT uq_app_user_email UNIQUE (email),
    CONSTRAINT fk_app_user_role FOREIGN KEY (role_id) REFERENCES role (role_id),
    CONSTRAINT ck_app_user_email CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$')
) ENGINE = InnoDB;

CREATE INDEX idx_app_user_role_status ON app_user (role_id, status);

CREATE TABLE email_verification (
    verification_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id         INT UNSIGNED NOT NULL,
    token_hash      CHAR(64)     NOT NULL,
    created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at      DATETIME     NOT NULL,
    used_at         DATETIME     NULL,
    CONSTRAINT pk_email_verification PRIMARY KEY (verification_id),
    CONSTRAINT uq_verification_token UNIQUE (token_hash),
    CONSTRAINT fk_verification_user FOREIGN KEY (user_id) REFERENCES app_user (user_id) ON DELETE CASCADE,
    CONSTRAINT ck_verification_expiry CHECK (expires_at > created_at)
) ENGINE = InnoDB;

CREATE INDEX idx_verification_user ON email_verification (user_id, used_at);
CREATE INDEX idx_verification_expiry ON email_verification (expires_at);

CREATE TABLE login_log (
    log_id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id        INT UNSIGNED NULL,
    email          VARCHAR(120) NOT NULL,
    success        TINYINT(1)   NOT NULL,
    failure_reason VARCHAR(30)  NULL,
    ip_address     VARCHAR(45)  NULL,
    logged_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_login_log PRIMARY KEY (log_id),
    CONSTRAINT fk_login_user FOREIGN KEY (user_id) REFERENCES app_user (user_id) ON DELETE SET NULL
) ENGINE = InnoDB;

CREATE INDEX idx_login_email_date ON login_log (email, logged_at);
CREATE INDEX idx_login_user_date ON login_log (user_id, logged_at);

CREATE TABLE student (
    student_id         INT UNSIGNED NOT NULL,
    first_name         VARCHAR(60)  NOT NULL,
    last_name          VARCHAR(60)  NOT NULL,
    date_of_birth      DATE         NOT NULL,
    gender             ENUM('female','male','other','undisclosed') NOT NULL DEFAULT 'undisclosed',
    phone              VARCHAR(25)  NULL,
    country_id         SMALLINT UNSIGNED NOT NULL,
    education_level_id TINYINT UNSIGNED  NOT NULL,
    field_id           SMALLINT UNSIGNED NULL,
    coin_balance       INT NOT NULL DEFAULT 0 COMMENT 'Derived from coin_transaction and maintained by trigger',
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_student PRIMARY KEY (student_id),
    CONSTRAINT fk_student_user FOREIGN KEY (student_id) REFERENCES app_user (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_student_country FOREIGN KEY (country_id) REFERENCES country (country_id),
    CONSTRAINT fk_student_level FOREIGN KEY (education_level_id) REFERENCES education_level (level_id),
    CONSTRAINT fk_student_field FOREIGN KEY (field_id) REFERENCES field_of_study (field_id),
    CONSTRAINT ck_student_coins CHECK (coin_balance >= 0),
    CONSTRAINT ck_student_phone CHECK (phone IS NULL OR phone REGEXP '^[+0-9 ()-]{7,25}$')
) ENGINE = InnoDB;

CREATE INDEX idx_student_name ON student (last_name, first_name);
CREATE INDEX idx_student_country ON student (country_id);

CREATE TABLE student_target_country (
    student_id INT UNSIGNED NOT NULL,
    country_id SMALLINT UNSIGNED NOT NULL,
    CONSTRAINT pk_student_target PRIMARY KEY (student_id, country_id),
    CONSTRAINT fk_stc_student FOREIGN KEY (student_id) REFERENCES student (student_id) ON DELETE CASCADE,
    CONSTRAINT fk_stc_country FOREIGN KEY (country_id) REFERENCES country (country_id)
) ENGINE = InnoDB;

CREATE TABLE institution (
    institution_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id          INT UNSIGNED NULL,
    institution_name VARCHAR(200) NOT NULL,
    country_id       SMALLINT UNSIGNED NOT NULL,
    city             VARCHAR(80)  NULL,
    website_url      VARCHAR(200) NULL,
    email_domain     VARCHAR(100) NULL,
    institution_type ENUM('public','private','other') NOT NULL DEFAULT 'public',
    description      TEXT NULL,
    approval_status  ENUM('listed','pending','approved','rejected') NOT NULL DEFAULT 'listed',
    approved_by      INT UNSIGNED NULL,
    approved_at      DATETIME NULL,
    created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_institution PRIMARY KEY (institution_id),
    CONSTRAINT uq_institution_user UNIQUE (user_id),
    CONSTRAINT uq_institution_name_country UNIQUE (institution_name, country_id),
    CONSTRAINT fk_institution_user FOREIGN KEY (user_id) REFERENCES app_user (user_id) ON DELETE SET NULL,
    CONSTRAINT fk_institution_country FOREIGN KEY (country_id) REFERENCES country (country_id),
    CONSTRAINT fk_institution_admin FOREIGN KEY (approved_by) REFERENCES app_user (user_id) ON DELETE SET NULL
) ENGINE = InnoDB;

CREATE INDEX idx_institution_country_name ON institution (country_id, institution_name);
CREATE INDEX idx_institution_status ON institution (approval_status);
CREATE FULLTEXT INDEX ftx_institution_search ON institution (institution_name, city);

CREATE TABLE guest_profile (
    guest_id            INT UNSIGNED NOT NULL,
    display_name        VARCHAR(60)  NOT NULL,
    interest_country_id SMALLINT UNSIGNED NULL,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_guest PRIMARY KEY (guest_id),
    CONSTRAINT fk_guest_user FOREIGN KEY (guest_id) REFERENCES app_user (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_guest_country FOREIGN KEY (interest_country_id) REFERENCES country (country_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SECTION 3: ACADEMIC STRUCTURE, PROGRAMMES AND REQUIREMENTS
-- ---------------------------------------------------------------------

CREATE TABLE faculty (
    faculty_id     INT UNSIGNED NOT NULL AUTO_INCREMENT,
    institution_id INT UNSIGNED NOT NULL,
    faculty_name   VARCHAR(120) NOT NULL,
    CONSTRAINT pk_faculty PRIMARY KEY (faculty_id),
    CONSTRAINT uq_faculty UNIQUE (institution_id, faculty_name),
    CONSTRAINT fk_faculty_institution FOREIGN KEY (institution_id) REFERENCES institution (institution_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE department (
    department_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
    faculty_id      INT UNSIGNED NOT NULL,
    department_name VARCHAR(120) NOT NULL,
    CONSTRAINT pk_department PRIMARY KEY (department_id),
    CONSTRAINT uq_department UNIQUE (faculty_id, department_name),
    CONSTRAINT fk_department_faculty FOREIGN KEY (faculty_id) REFERENCES faculty (faculty_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE programme (
    programme_id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    institution_id       INT UNSIGNED NOT NULL,
    department_id        INT UNSIGNED NULL,
    programme_name       VARCHAR(150) NOT NULL,
    level_id             TINYINT UNSIGNED  NOT NULL,
    field_id             SMALLINT UNSIGNED NOT NULL,
    duration_years       DECIMAL(3,1)  NOT NULL,
    tuition_fee          DECIMAL(10,2) NOT NULL,
    currency             CHAR(3)       NOT NULL DEFAULT 'USD',
    intake_month         TINYINT UNSIGNED  NOT NULL,
    seats                SMALLINT UNSIGNED NOT NULL,
    application_deadline DATE NOT NULL,
    is_open              TINYINT(1) NOT NULL DEFAULT 1,
    description          TEXT NULL,
    CONSTRAINT pk_programme PRIMARY KEY (programme_id),
    CONSTRAINT uq_programme UNIQUE (institution_id, programme_name, level_id),
    CONSTRAINT fk_programme_institution FOREIGN KEY (institution_id) REFERENCES institution (institution_id) ON DELETE CASCADE,
    CONSTRAINT fk_programme_department FOREIGN KEY (department_id) REFERENCES department (department_id) ON DELETE SET NULL,
    CONSTRAINT fk_programme_level FOREIGN KEY (level_id) REFERENCES education_level (level_id),
    CONSTRAINT fk_programme_field FOREIGN KEY (field_id) REFERENCES field_of_study (field_id),
    CONSTRAINT ck_programme_duration CHECK (duration_years > 0 AND duration_years <= 8),
    CONSTRAINT ck_programme_fee CHECK (tuition_fee >= 0),
    CONSTRAINT ck_programme_month CHECK (intake_month BETWEEN 1 AND 12),
    CONSTRAINT ck_programme_seats CHECK (seats > 0)
) ENGINE = InnoDB;

CREATE INDEX idx_programme_field_level ON programme (field_id, level_id, is_open);
CREATE INDEX idx_programme_deadline ON programme (is_open, application_deadline);
CREATE FULLTEXT INDEX ftx_programme_name ON programme (programme_name);

CREATE TABLE programme_requirement (
    programme_id INT UNSIGNED NOT NULL,
    qual_type_id SMALLINT UNSIGNED NOT NULL,
    min_score    DECIMAL(6,2) NOT NULL,
    CONSTRAINT pk_programme_requirement PRIMARY KEY (programme_id, qual_type_id),
    CONSTRAINT fk_req_programme FOREIGN KEY (programme_id) REFERENCES programme (programme_id) ON DELETE CASCADE,
    CONSTRAINT fk_req_qual FOREIGN KEY (qual_type_id) REFERENCES qualification_type (qual_type_id),
    CONSTRAINT ck_req_min CHECK (min_score >= 0)
) ENGINE = InnoDB;

CREATE INDEX idx_req_qual ON programme_requirement (qual_type_id, min_score);

CREATE TABLE student_qualification (
    qualification_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    student_id       INT UNSIGNED NOT NULL,
    qual_type_id     SMALLINT UNSIGNED NOT NULL,
    score            DECIMAL(6,2) NOT NULL,
    year_obtained    YEAR NOT NULL,
    verified         TINYINT(1) NOT NULL DEFAULT 0,
    CONSTRAINT pk_student_qualification PRIMARY KEY (qualification_id),
    CONSTRAINT uq_student_qual UNIQUE (student_id, qual_type_id),
    CONSTRAINT fk_sq_student FOREIGN KEY (student_id) REFERENCES student (student_id) ON DELETE CASCADE,
    CONSTRAINT fk_sq_qual FOREIGN KEY (qual_type_id) REFERENCES qualification_type (qual_type_id),
    CONSTRAINT ck_sq_score CHECK (score >= 0)
) ENGINE = InnoDB;

CREATE INDEX idx_sq_qual_score ON student_qualification (qual_type_id, score);

CREATE TABLE course (
    course_id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    programme_id INT UNSIGNED NOT NULL,
    course_code  VARCHAR(12)  NOT NULL,
    course_title VARCHAR(150) NOT NULL,
    credits      TINYINT UNSIGNED NOT NULL,
    study_year   TINYINT UNSIGNED NOT NULL,
    semester     TINYINT UNSIGNED NOT NULL,
    capacity     SMALLINT UNSIGNED NOT NULL DEFAULT 120,
    CONSTRAINT pk_course PRIMARY KEY (course_id),
    CONSTRAINT uq_course_code UNIQUE (programme_id, course_code),
    CONSTRAINT fk_course_programme FOREIGN KEY (programme_id) REFERENCES programme (programme_id) ON DELETE CASCADE,
    CONSTRAINT ck_course_credits CHECK (credits BETWEEN 1 AND 12),
    CONSTRAINT ck_course_year CHECK (study_year BETWEEN 1 AND 8),
    CONSTRAINT ck_course_semester CHECK (semester BETWEEN 1 AND 3),
    CONSTRAINT ck_course_capacity CHECK (capacity > 0)
) ENGINE = InnoDB;

CREATE INDEX idx_course_programme_term ON course (programme_id, study_year, semester);

-- ---------------------------------------------------------------------
-- SECTION 4: APPLICATIONS, ENROLMENT AND COURSE REGISTRATION
-- ---------------------------------------------------------------------

CREATE TABLE application (
    application_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    student_id     INT UNSIGNED NOT NULL,
    programme_id   INT UNSIGNED NOT NULL,
    status         ENUM('draft','submitted','under_review','offered','rejected',
                        'accepted','declined','enrolled','withdrawn') NOT NULL DEFAULT 'draft',
    statement      TEXT NULL,
    submitted_at   DATETIME NULL,
    decided_at     DATETIME NULL,
    decision_note  VARCHAR(255) NULL,
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT pk_application PRIMARY KEY (application_id),
    CONSTRAINT uq_application_student_programme UNIQUE (student_id, programme_id),
    CONSTRAINT fk_app_student FOREIGN KEY (student_id) REFERENCES student (student_id),
    CONSTRAINT fk_app_programme FOREIGN KEY (programme_id) REFERENCES programme (programme_id)
) ENGINE = InnoDB;

CREATE INDEX idx_application_status_date ON application (status, submitted_at);
CREATE INDEX idx_application_programme ON application (programme_id, status);

CREATE TABLE application_status_history (
    history_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    application_id INT UNSIGNED NOT NULL,
    old_status     VARCHAR(20) NULL,
    new_status     VARCHAR(20) NOT NULL,
    changed_by     VARCHAR(100) NOT NULL,
    changed_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_status_history PRIMARY KEY (history_id),
    CONSTRAINT fk_history_application FOREIGN KEY (application_id) REFERENCES application (application_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE INDEX idx_history_application ON application_status_history (application_id, changed_at);

CREATE TABLE enrolment (
    enrolment_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
    application_id INT UNSIGNED NOT NULL,
    session_id     SMALLINT UNSIGNED NOT NULL,
    matric_number  VARCHAR(20) NOT NULL,
    enrolled_on    DATE NOT NULL,
    CONSTRAINT pk_enrolment PRIMARY KEY (enrolment_id),
    CONSTRAINT uq_enrolment_application UNIQUE (application_id),
    CONSTRAINT uq_enrolment_matric UNIQUE (matric_number),
    CONSTRAINT fk_enrolment_application FOREIGN KEY (application_id) REFERENCES application (application_id),
    CONSTRAINT fk_enrolment_session FOREIGN KEY (session_id) REFERENCES academic_session (session_id)
) ENGINE = InnoDB;

CREATE INDEX idx_enrolment_session ON enrolment (session_id);

CREATE TABLE course_registration (
    registration_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    enrolment_id    INT UNSIGNED NOT NULL,
    course_id       INT UNSIGNED NOT NULL,
    session_id      SMALLINT UNSIGNED NOT NULL,
    status          ENUM('registered','dropped','completed') NOT NULL DEFAULT 'registered',
    registered_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_course_registration PRIMARY KEY (registration_id),
    CONSTRAINT uq_course_registration UNIQUE (enrolment_id, course_id, session_id),
    CONSTRAINT fk_creg_enrolment FOREIGN KEY (enrolment_id) REFERENCES enrolment (enrolment_id),
    CONSTRAINT fk_creg_course FOREIGN KEY (course_id) REFERENCES course (course_id),
    CONSTRAINT fk_creg_session FOREIGN KEY (session_id) REFERENCES academic_session (session_id)
) ENGINE = InnoDB;

CREATE INDEX idx_creg_course_session ON course_registration (course_id, session_id, status);

-- ---------------------------------------------------------------------
-- SECTION 5: DOCUMENT VAULT
-- ---------------------------------------------------------------------

CREATE TABLE student_document (
    document_id  INT UNSIGNED NOT NULL AUTO_INCREMENT,
    student_id   INT UNSIGNED NOT NULL,
    doc_type_id  TINYINT UNSIGNED NOT NULL,
    file_name    VARCHAR(150) NOT NULL,
    file_path    VARCHAR(255) NOT NULL,
    mime_type    VARCHAR(50)  NOT NULL,
    file_size_kb INT UNSIGNED NOT NULL,
    sharing      ENUM('private','institutions','public') NOT NULL DEFAULT 'private',
    uploaded_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_student_document PRIMARY KEY (document_id),
    CONSTRAINT fk_doc_student FOREIGN KEY (student_id) REFERENCES student (student_id) ON DELETE CASCADE,
    CONSTRAINT fk_doc_type FOREIGN KEY (doc_type_id) REFERENCES document_type (doc_type_id),
    CONSTRAINT ck_doc_mime CHECK (mime_type IN ('application/pdf','image/jpeg','image/png')),
    CONSTRAINT ck_doc_size CHECK (file_size_kb > 0 AND file_size_kb <= 15360)
) ENGINE = InnoDB COMMENT = 'Metadata only: the files themselves belong in object storage';

CREATE INDEX idx_doc_student_sharing ON student_document (student_id, sharing);

CREATE TABLE application_document (
    application_id INT UNSIGNED NOT NULL,
    document_id    INT UNSIGNED NOT NULL,
    attached_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_application_document PRIMARY KEY (application_id, document_id),
    CONSTRAINT fk_ad_application FOREIGN KEY (application_id) REFERENCES application (application_id) ON DELETE CASCADE,
    CONSTRAINT fk_ad_document FOREIGN KEY (document_id) REFERENCES student_document (document_id) ON DELETE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SECTION 6: FEES, PAYMENTS AND SCHOLARSHIPS
-- ---------------------------------------------------------------------

CREATE TABLE fee_invoice (
    invoice_id     INT UNSIGNED NOT NULL AUTO_INCREMENT,
    application_id INT UNSIGNED NOT NULL,
    invoice_type   ENUM('application_fee','tuition_deposit','tuition','accommodation') NOT NULL,
    amount         DECIMAL(10,2) NOT NULL,
    currency       CHAR(3) NOT NULL,
    issued_on      DATE NOT NULL DEFAULT (CURDATE()),
    due_date       DATE NOT NULL,
    status         ENUM('issued','part_paid','paid','overdue','cancelled') NOT NULL DEFAULT 'issued',
    CONSTRAINT pk_fee_invoice PRIMARY KEY (invoice_id),
    CONSTRAINT fk_invoice_application FOREIGN KEY (application_id) REFERENCES application (application_id),
    CONSTRAINT ck_invoice_amount CHECK (amount > 0),
    CONSTRAINT ck_invoice_dates CHECK (due_date >= issued_on)
) ENGINE = InnoDB;

CREATE INDEX idx_invoice_application ON fee_invoice (application_id, invoice_type);
CREATE INDEX idx_invoice_status_due ON fee_invoice (status, due_date);

CREATE TABLE payment (
    payment_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    invoice_id INT UNSIGNED NOT NULL,
    amount     DECIMAL(10,2) NOT NULL,
    method     ENUM('card','bank_transfer','mobile_money','cash') NOT NULL,
    reference  VARCHAR(40) NOT NULL,
    paid_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_payment PRIMARY KEY (payment_id),
    CONSTRAINT uq_payment_reference UNIQUE (reference),
    CONSTRAINT fk_payment_invoice FOREIGN KEY (invoice_id) REFERENCES fee_invoice (invoice_id),
    CONSTRAINT ck_payment_amount CHECK (amount > 0)
) ENGINE = InnoDB;

CREATE INDEX idx_payment_invoice ON payment (invoice_id, paid_at);

CREATE TABLE scholarship (
    scholarship_id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
    institution_id       INT UNSIGNED NOT NULL,
    scholarship_name     VARCHAR(120)  NOT NULL,
    amount               DECIMAL(10,2) NOT NULL,
    currency             CHAR(3)       NOT NULL,
    seats                SMALLINT UNSIGNED NOT NULL,
    qual_type_id         SMALLINT UNSIGNED NULL,
    min_score            DECIMAL(6,2) NULL,
    application_deadline DATE NOT NULL,
    is_open              TINYINT(1) NOT NULL DEFAULT 1,
    CONSTRAINT pk_scholarship PRIMARY KEY (scholarship_id),
    CONSTRAINT uq_scholarship UNIQUE (institution_id, scholarship_name),
    CONSTRAINT fk_scholarship_institution FOREIGN KEY (institution_id) REFERENCES institution (institution_id) ON DELETE CASCADE,
    CONSTRAINT fk_scholarship_qual FOREIGN KEY (qual_type_id) REFERENCES qualification_type (qual_type_id),
    CONSTRAINT ck_scholarship_amount CHECK (amount > 0),
    CONSTRAINT ck_scholarship_seats CHECK (seats > 0),
    CONSTRAINT ck_scholarship_threshold CHECK ((qual_type_id IS NULL AND min_score IS NULL)
                                            OR (qual_type_id IS NOT NULL AND min_score IS NOT NULL))
) ENGINE = InnoDB;

CREATE TABLE scholarship_application (
    sa_id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    scholarship_id INT UNSIGNED NOT NULL,
    application_id INT UNSIGNED NOT NULL,
    status         ENUM('applied','awarded','declined','revoked') NOT NULL DEFAULT 'applied',
    requested_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    decided_at     DATETIME NULL,
    CONSTRAINT pk_scholarship_application PRIMARY KEY (sa_id),
    CONSTRAINT uq_scholarship_application UNIQUE (scholarship_id, application_id),
    CONSTRAINT fk_sa_scholarship FOREIGN KEY (scholarship_id) REFERENCES scholarship (scholarship_id) ON DELETE CASCADE,
    CONSTRAINT fk_sa_application FOREIGN KEY (application_id) REFERENCES application (application_id)
) ENGINE = InnoDB;

CREATE INDEX idx_sa_application ON scholarship_application (application_id);
CREATE INDEX idx_sa_status ON scholarship_application (scholarship_id, status);

-- ---------------------------------------------------------------------
-- SECTION 7: ONLINE ENTRANCE EXAMS
-- ---------------------------------------------------------------------

CREATE TABLE exam (
    exam_id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    institution_id   INT UNSIGNED NOT NULL,
    title            VARCHAR(150) NOT NULL,
    subject          VARCHAR(80)  NOT NULL,
    duration_minutes SMALLINT UNSIGNED NOT NULL,
    opens_at         DATETIME NOT NULL,
    closes_at        DATETIME NOT NULL,
    pass_mark        DECIMAL(5,2) NOT NULL DEFAULT 50.00,
    created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_exam PRIMARY KEY (exam_id),
    CONSTRAINT fk_exam_institution FOREIGN KEY (institution_id) REFERENCES institution (institution_id) ON DELETE CASCADE,
    CONSTRAINT ck_exam_duration CHECK (duration_minutes BETWEEN 5 AND 300),
    CONSTRAINT ck_exam_window CHECK (closes_at > opens_at),
    CONSTRAINT ck_exam_pass CHECK (pass_mark BETWEEN 0 AND 100)
) ENGINE = InnoDB;

CREATE TABLE exam_question (
    question_id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    exam_id        INT UNSIGNED NOT NULL,
    question_text  VARCHAR(500) NOT NULL,
    option_a       VARCHAR(255) NOT NULL,
    option_b       VARCHAR(255) NOT NULL,
    option_c       VARCHAR(255) NOT NULL,
    option_d       VARCHAR(255) NOT NULL,
    correct_option ENUM('A','B','C','D') NOT NULL,
    marks          TINYINT UNSIGNED NOT NULL DEFAULT 1,
    CONSTRAINT pk_exam_question PRIMARY KEY (question_id),
    CONSTRAINT fk_question_exam FOREIGN KEY (exam_id) REFERENCES exam (exam_id) ON DELETE CASCADE,
    CONSTRAINT ck_question_marks CHECK (marks BETWEEN 1 AND 10)
) ENGINE = InnoDB;

CREATE INDEX idx_question_exam ON exam_question (exam_id);

CREATE TABLE exam_assignment (
    exam_id     INT UNSIGNED NOT NULL,
    student_id  INT UNSIGNED NOT NULL,
    assigned_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_exam_assignment PRIMARY KEY (exam_id, student_id),
    CONSTRAINT fk_ea_exam FOREIGN KEY (exam_id) REFERENCES exam (exam_id) ON DELETE CASCADE,
    CONSTRAINT fk_ea_student FOREIGN KEY (student_id) REFERENCES student (student_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE exam_attempt (
    attempt_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
    exam_id      INT UNSIGNED NOT NULL,
    student_id   INT UNSIGNED NOT NULL,
    started_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    submitted_at DATETIME NULL,
    status       ENUM('in_progress','graded','expired') NOT NULL DEFAULT 'in_progress',
    score        DECIMAL(5,2) NULL,
    CONSTRAINT pk_exam_attempt PRIMARY KEY (attempt_id),
    CONSTRAINT uq_one_attempt UNIQUE (exam_id, student_id),
    CONSTRAINT fk_attempt_assignment FOREIGN KEY (exam_id, student_id)
        REFERENCES exam_assignment (exam_id, student_id) ON DELETE CASCADE,
    CONSTRAINT ck_attempt_score CHECK (score IS NULL OR score BETWEEN 0 AND 100)
) ENGINE = InnoDB;

CREATE INDEX idx_attempt_status ON exam_attempt (status, started_at);

CREATE TABLE attempt_answer (
    attempt_id    INT UNSIGNED NOT NULL,
    question_id   INT UNSIGNED NOT NULL,
    chosen_option ENUM('A','B','C','D') NOT NULL,
    answered_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_attempt_answer PRIMARY KEY (attempt_id, question_id),
    CONSTRAINT fk_answer_attempt FOREIGN KEY (attempt_id) REFERENCES exam_attempt (attempt_id) ON DELETE CASCADE,
    CONSTRAINT fk_answer_question FOREIGN KEY (question_id) REFERENCES exam_question (question_id) ON DELETE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SECTION 8: COMMUNITY, REWARDS, NOTIFICATIONS AND AUDITING
-- ---------------------------------------------------------------------

CREATE TABLE post (
    post_id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
    institution_id INT UNSIGNED NOT NULL,
    title          VARCHAR(150) NOT NULL,
    body           TEXT NOT NULL,
    audience       ENUM('public','institutions','private') NOT NULL DEFAULT 'public',
    like_count     INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Controlled denormalisation maintained by triggers',
    created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_post PRIMARY KEY (post_id),
    CONSTRAINT fk_post_institution FOREIGN KEY (institution_id) REFERENCES institution (institution_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE INDEX idx_post_audience_date ON post (audience, created_at);

CREATE TABLE post_like (
    post_id  INT UNSIGNED NOT NULL,
    user_id  INT UNSIGNED NOT NULL,
    liked_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_post_like PRIMARY KEY (post_id, user_id),
    CONSTRAINT fk_like_post FOREIGN KEY (post_id) REFERENCES post (post_id) ON DELETE CASCADE,
    CONSTRAINT fk_like_user FOREIGN KEY (user_id) REFERENCES app_user (user_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE TABLE coin_transaction (
    tx_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    student_id INT UNSIGNED NOT NULL,
    amount     INT NOT NULL,
    reason     VARCHAR(60) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_coin_tx PRIMARY KEY (tx_id),
    CONSTRAINT fk_coin_student FOREIGN KEY (student_id) REFERENCES student (student_id) ON DELETE CASCADE,
    CONSTRAINT ck_coin_amount CHECK (amount <> 0)
) ENGINE = InnoDB;

CREATE INDEX idx_coin_student ON coin_transaction (student_id, created_at);

CREATE TABLE notification (
    notification_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id         INT UNSIGNED NOT NULL,
    category        ENUM('application','payment','exam','scholarship','system') NOT NULL,
    title           VARCHAR(120) NOT NULL,
    message         VARCHAR(500) NOT NULL,
    is_read         TINYINT(1) NOT NULL DEFAULT 0,
    created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_notification PRIMARY KEY (notification_id),
    CONSTRAINT fk_notification_user FOREIGN KEY (user_id) REFERENCES app_user (user_id) ON DELETE CASCADE
) ENGINE = InnoDB;

CREATE INDEX idx_notification_inbox ON notification (user_id, is_read, created_at);

CREATE TABLE audit_log (
    log_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    table_name  VARCHAR(40)  NOT NULL,
    record_id   VARCHAR(40)  NOT NULL,
    action_type VARCHAR(20)  NOT NULL,
    db_user     VARCHAR(100) NOT NULL,
    details     JSON NULL,
    logged_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_audit_log PRIMARY KEY (log_id)
) ENGINE = InnoDB;

CREATE INDEX idx_audit_table_date ON audit_log (table_name, logged_at);

-- ---------------------------------------------------------------------
-- SECTION 9: STORED FUNCTIONS
-- ---------------------------------------------------------------------

DELIMITER $$

CREATE FUNCTION fn_is_eligible(p_student INT UNSIGNED, p_programme INT UNSIGNED)
RETURNS TINYINT(1)
READS SQL DATA
BEGIN
    -- Relational division: eligible when no requirement is missing or failed
    RETURN NOT EXISTS (
        SELECT 1
        FROM programme_requirement r
        LEFT JOIN student_qualification q
               ON q.student_id = p_student
              AND q.qual_type_id = r.qual_type_id
        WHERE r.programme_id = p_programme
          AND (q.score IS NULL OR q.score < r.min_score)
    );
END$$

CREATE FUNCTION fn_student_age(p_student INT UNSIGNED)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_age INT;
    SELECT TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE())
      INTO v_age
      FROM student
     WHERE student_id = p_student;
    RETURN v_age;
END$$

CREATE FUNCTION fn_full_name(p_student INT UNSIGNED)
RETURNS VARCHAR(121)
READS SQL DATA
BEGIN
    DECLARE v_name VARCHAR(121);
    SELECT CONCAT(first_name, ' ', last_name)
      INTO v_name
      FROM student
     WHERE student_id = p_student;
    RETURN v_name;
END$$

CREATE FUNCTION fn_grade_letter(p_pct DECIMAL(5,2))
RETURNS CHAR(1)
DETERMINISTIC
BEGIN
    RETURN CASE
        WHEN p_pct IS NULL THEN NULL
        WHEN p_pct >= 80 THEN 'A'
        WHEN p_pct >= 70 THEN 'B'
        WHEN p_pct >= 60 THEN 'C'
        WHEN p_pct >= 50 THEN 'D'
        ELSE 'F'
    END;
END$$

CREATE FUNCTION fn_valid_transition(p_old VARCHAR(20), p_new VARCHAR(20))
RETURNS TINYINT(1)
DETERMINISTIC
BEGIN
    -- State machine of the application life cycle
    RETURN CASE p_old
        WHEN 'draft'        THEN p_new IN ('submitted','withdrawn')
        WHEN 'submitted'    THEN p_new IN ('under_review','rejected','withdrawn')
        WHEN 'under_review' THEN p_new IN ('offered','rejected','withdrawn')
        WHEN 'offered'      THEN p_new IN ('accepted','declined','withdrawn')
        WHEN 'accepted'     THEN p_new IN ('enrolled','withdrawn')
        ELSE 0
    END;
END$$

CREATE FUNCTION fn_seats_remaining(p_programme INT UNSIGNED)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_seats INT;
    DECLARE v_taken INT;
    SELECT seats
      INTO v_seats
      FROM programme
     WHERE programme_id = p_programme;
    SELECT COUNT(*)
      INTO v_taken
      FROM enrolment e
      JOIN application a ON a.application_id = e.application_id
     WHERE a.programme_id = p_programme;
    RETURN v_seats - v_taken;
END$$

CREATE FUNCTION fn_invoice_balance(p_invoice INT UNSIGNED)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2);
    SELECT amount
      INTO v_amount
      FROM fee_invoice
     WHERE invoice_id = p_invoice;
    SELECT COALESCE(SUM(amount), 0)
      INTO v_paid
      FROM payment
     WHERE invoice_id = p_invoice;
    RETURN v_amount - v_paid;
END$$

CREATE FUNCTION fn_student_outstanding(p_student INT UNSIGNED, p_currency CHAR(3))
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2);
    SELECT COALESCE(SUM(i.amount - COALESCE(p.paid, 0)), 0)
      INTO v_total
      FROM fee_invoice i
      JOIN application a ON a.application_id = i.application_id
      LEFT JOIN (SELECT invoice_id, SUM(amount) AS paid
                   FROM payment
                  GROUP BY invoice_id) p ON p.invoice_id = i.invoice_id
     WHERE a.student_id = p_student
       AND i.currency = p_currency
       AND i.status <> 'cancelled';
    RETURN v_total;
END$$

CREATE FUNCTION fn_current_session()
RETURNS SMALLINT UNSIGNED
READS SQL DATA
BEGIN
    DECLARE v_session SMALLINT UNSIGNED;
    SELECT session_id
      INTO v_session
      FROM academic_session
     WHERE is_current = 1
     LIMIT 1;
    RETURN v_session;
END$$

CREATE FUNCTION fn_course_load(p_enrolment INT UNSIGNED, p_session SMALLINT UNSIGNED)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_credits INT;
    SELECT COALESCE(SUM(c.credits), 0)
      INTO v_credits
      FROM course_registration r
      JOIN course c ON c.course_id = r.course_id
     WHERE r.enrolment_id = p_enrolment
       AND r.session_id = p_session
       AND r.status = 'registered';
    RETURN v_credits;
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- SECTION 10: VIEWS
-- ---------------------------------------------------------------------

CREATE VIEW v_programme_catalog AS
SELECT p.programme_id,
       p.programme_name,
       i.institution_id,
       i.institution_name,
       c.country_name,
       i.city,
       lv.level_name,
       f.field_name,
       p.duration_years,
       p.tuition_fee,
       p.currency,
       p.intake_month,
       p.application_deadline,
       p.is_open,
       (SELECT COUNT(*)
          FROM programme_requirement r
         WHERE r.programme_id = p.programme_id) AS requirement_count
FROM programme p
JOIN institution i      ON i.institution_id = p.institution_id
JOIN country c          ON c.country_id = i.country_id
JOIN education_level lv ON lv.level_id = p.level_id
JOIN field_of_study f   ON f.field_id = p.field_id
WHERE i.approval_status = 'approved';

CREATE VIEW v_programme_requirements AS
SELECT p.programme_id,
       p.programme_name,
       i.institution_name,
       q.qual_name,
       r.min_score,
       q.max_score
FROM programme_requirement r
JOIN programme p          ON p.programme_id = r.programme_id
JOIN institution i        ON i.institution_id = p.institution_id
JOIN qualification_type q ON q.qual_type_id = r.qual_type_id;

CREATE VIEW v_student_profile AS
SELECT s.student_id,
       CONCAT(s.first_name, ' ', s.last_name) AS full_name,
       u.email,
       u.status AS account_status,
       u.email_verified,
       fn_student_age(s.student_id) AS age,
       s.gender,
       c.country_name,
       lv.level_name AS education_level,
       f.field_name AS preferred_field,
       s.coin_balance,
       (SELECT COUNT(*)
          FROM student_qualification q
         WHERE q.student_id = s.student_id) AS qualifications,
       (SELECT COUNT(*)
          FROM application a
         WHERE a.student_id = s.student_id) AS applications
FROM student s
JOIN app_user u            ON u.user_id = s.student_id
JOIN country c             ON c.country_id = s.country_id
JOIN education_level lv    ON lv.level_id = s.education_level_id
LEFT JOIN field_of_study f ON f.field_id = s.field_id;

CREATE VIEW v_student_programme_eligibility AS
SELECT s.student_id,
       p.programme_id,
       fn_is_eligible(s.student_id, p.programme_id) AS is_eligible
FROM student s
CROSS JOIN programme p
WHERE p.is_open = 1;

CREATE VIEW v_application_overview AS
SELECT a.application_id,
       a.status,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       sc.country_name AS student_country,
       p.programme_name,
       i.institution_name,
       ic.country_name AS institution_country,
       a.submitted_at,
       a.decided_at,
       a.decision_note
FROM application a
JOIN student s     ON s.student_id = a.student_id
JOIN country sc    ON sc.country_id = s.country_id
JOIN programme p   ON p.programme_id = a.programme_id
JOIN institution i ON i.institution_id = p.institution_id
JOIN country ic    ON ic.country_id = i.country_id;

CREATE VIEW v_institution_dashboard AS
SELECT i.institution_id,
       i.institution_name,
       c.country_name,
       i.approval_status,
       COUNT(DISTINCT p.programme_id)                        AS programmes,
       COUNT(a.application_id)                               AS total_applications,
       COALESCE(SUM(a.status = 'submitted'), 0)              AS submitted,
       COALESCE(SUM(a.status = 'under_review'), 0)           AS under_review,
       COALESCE(SUM(a.status = 'offered'), 0)                AS offered,
       COALESCE(SUM(a.status IN ('accepted','enrolled')), 0) AS accepted_or_enrolled,
       COALESCE(SUM(a.status = 'rejected'), 0)               AS rejected
FROM institution i
JOIN country c ON c.country_id = i.country_id
LEFT JOIN programme p   ON p.institution_id = i.institution_id
LEFT JOIN application a ON a.programme_id = p.programme_id
GROUP BY i.institution_id, i.institution_name, c.country_name, i.approval_status;

CREATE VIEW v_exam_results AS
SELECT t.attempt_id,
       e.exam_id,
       e.title AS exam_title,
       i.institution_name,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       t.status,
       t.score,
       fn_grade_letter(t.score) AS grade,
       CASE WHEN t.score IS NULL THEN NULL
            WHEN t.score >= e.pass_mark THEN 'PASS'
            ELSE 'FAIL' END AS outcome,
       t.started_at,
       t.submitted_at
FROM exam_attempt t
JOIN exam e        ON e.exam_id = t.exam_id
JOIN institution i ON i.institution_id = e.institution_id
JOIN student s     ON s.student_id = t.student_id;

CREATE VIEW v_public_posts AS
SELECT po.post_id,
       i.institution_name,
       c.country_name,
       po.title,
       po.body,
       po.like_count,
       po.created_at
FROM post po
JOIN institution i ON i.institution_id = po.institution_id
JOIN country c     ON c.country_id = i.country_id
WHERE po.audience = 'public'
  AND i.approval_status = 'approved';

CREATE VIEW v_coin_leaderboard AS
SELECT RANK() OVER (ORDER BY s.coin_balance DESC) AS position,
       CONCAT(s.first_name, ' ', LEFT(s.last_name, 1), '.') AS student,
       s.coin_balance
FROM student s
JOIN app_user u ON u.user_id = s.student_id
WHERE u.status = 'active';

CREATE VIEW v_enrolment_summary AS
SELECT e.enrolment_id,
       e.matric_number,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       sc.country_name AS student_country,
       p.programme_name,
       lv.level_name,
       i.institution_name,
       ases.session_label,
       e.enrolled_on
FROM enrolment e
JOIN application a      ON a.application_id = e.application_id
JOIN student s          ON s.student_id = a.student_id
JOIN country sc         ON sc.country_id = s.country_id
JOIN programme p        ON p.programme_id = a.programme_id
JOIN education_level lv ON lv.level_id = p.level_id
JOIN institution i      ON i.institution_id = p.institution_id
JOIN academic_session ases ON ases.session_id = e.session_id;

CREATE VIEW v_invoice_status AS
SELECT fi.invoice_id,
       fi.invoice_type,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       p.programme_name,
       i.institution_name,
       fi.amount,
       fi.currency,
       COALESCE(pay.paid, 0)              AS paid,
       fi.amount - COALESCE(pay.paid, 0)  AS balance,
       fi.issued_on,
       fi.due_date,
       fi.status
FROM fee_invoice fi
JOIN application a ON a.application_id = fi.application_id
JOIN student s     ON s.student_id = a.student_id
JOIN programme p   ON p.programme_id = a.programme_id
JOIN institution i ON i.institution_id = p.institution_id
LEFT JOIN (SELECT invoice_id, SUM(amount) AS paid
             FROM payment
            GROUP BY invoice_id) pay ON pay.invoice_id = fi.invoice_id;

CREATE VIEW v_student_finance AS
SELECT s.student_id,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       fi.currency,
       SUM(fi.amount)                                   AS billed,
       COALESCE(SUM(pay.paid), 0)                       AS paid,
       SUM(fi.amount) - COALESCE(SUM(pay.paid), 0)      AS outstanding
FROM student s
JOIN application a  ON a.student_id = s.student_id
JOIN fee_invoice fi ON fi.application_id = a.application_id AND fi.status <> 'cancelled'
LEFT JOIN (SELECT invoice_id, SUM(amount) AS paid
             FROM payment
            GROUP BY invoice_id) pay ON pay.invoice_id = fi.invoice_id
GROUP BY s.student_id, s.first_name, s.last_name, fi.currency;

CREATE VIEW v_scholarship_overview AS
SELECT sc.scholarship_id,
       sc.scholarship_name,
       i.institution_name,
       sc.amount,
       sc.currency,
       sc.seats,
       COALESCE(SUM(sa.status = 'awarded'), 0)           AS awarded,
       sc.seats - COALESCE(SUM(sa.status = 'awarded'), 0) AS seats_left,
       COUNT(sa.sa_id)                                   AS applicants,
       sc.application_deadline,
       sc.is_open
FROM scholarship sc
JOIN institution i ON i.institution_id = sc.institution_id
LEFT JOIN scholarship_application sa ON sa.scholarship_id = sc.scholarship_id
GROUP BY sc.scholarship_id, sc.scholarship_name, i.institution_name, sc.amount,
         sc.currency, sc.seats, sc.application_deadline, sc.is_open;

CREATE VIEW v_course_roster AS
SELECT c.course_id,
       c.course_code,
       c.course_title,
       c.credits,
       p.programme_name,
       ases.session_label,
       e.matric_number,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       r.status
FROM course_registration r
JOIN course c           ON c.course_id = r.course_id
JOIN programme p        ON p.programme_id = c.programme_id
JOIN enrolment e        ON e.enrolment_id = r.enrolment_id
JOIN application a      ON a.application_id = e.application_id
JOIN student s          ON s.student_id = a.student_id
JOIN academic_session ases ON ases.session_id = r.session_id;

CREATE VIEW v_programme_seat_availability AS
SELECT p.programme_id,
       p.programme_name,
       i.institution_name,
       p.seats,
       COUNT(e.enrolment_id)                          AS enrolled,
       p.seats - COUNT(e.enrolment_id)                AS seats_left,
       ROUND(COUNT(e.enrolment_id) * 100 / p.seats, 1) AS fill_rate_pct
FROM programme p
JOIN institution i ON i.institution_id = p.institution_id
LEFT JOIN application a ON a.programme_id = p.programme_id
LEFT JOIN enrolment e   ON e.application_id = a.application_id
GROUP BY p.programme_id, p.programme_name, i.institution_name, p.seats;

CREATE VIEW v_unread_notifications AS
SELECT n.user_id,
       u.email,
       COUNT(*)           AS unread,
       MAX(n.created_at)  AS latest
FROM notification n
JOIN app_user u ON u.user_id = n.user_id
WHERE n.is_read = 0
GROUP BY n.user_id, u.email;

CREATE VIEW v_enrolment_by_country AS
SELECT c.country_name,
       COUNT(DISTINCT e.enrolment_id) AS enrolled_students,
       COUNT(DISTINCT a.application_id) AS applications
FROM country c
JOIN student s          ON s.country_id = c.country_id
JOIN application a      ON a.student_id = s.student_id
LEFT JOIN enrolment e   ON e.application_id = a.application_id
GROUP BY c.country_name;

-- ---------------------------------------------------------------------
-- SECTION 11: STORED PROCEDURES
-- Every procedure that changes several rows runs in a transaction with an
-- exit handler that rolls back and re-raises the original error.
-- ---------------------------------------------------------------------

DELIMITER $$

-- ===== account management ============================================

CREATE PROCEDURE sp_register_student(
    IN  p_email         VARCHAR(120),
    IN  p_password_hash CHAR(64),
    IN  p_first         VARCHAR(60),
    IN  p_last          VARCHAR(60),
    IN  p_dob           DATE,
    IN  p_gender        VARCHAR(15),
    IN  p_phone         VARCHAR(25),
    IN  p_country       SMALLINT UNSIGNED,
    IN  p_level         TINYINT UNSIGNED,
    IN  p_field         SMALLINT UNSIGNED,
    OUT p_student_id    INT UNSIGNED)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        INSERT INTO app_user (email, password_hash, role_id, status)
        VALUES (p_email, p_password_hash,
                (SELECT role_id FROM role WHERE role_name = 'student'), 'pending');
        SET p_student_id = LAST_INSERT_ID();

        INSERT INTO student (student_id, first_name, last_name, date_of_birth, gender,
                             phone, country_id, education_level_id, field_id)
        VALUES (p_student_id, p_first, p_last, p_dob, p_gender, p_phone,
                p_country, p_level, p_field);
    COMMIT;
END$$

CREATE PROCEDURE sp_register_institution(
    IN  p_email         VARCHAR(120),
    IN  p_password_hash CHAR(64),
    IN  p_name          VARCHAR(200),
    IN  p_country       SMALLINT UNSIGNED,
    IN  p_city          VARCHAR(80),
    IN  p_website       VARCHAR(200),
    IN  p_type          VARCHAR(10),
    OUT p_institution_id INT UNSIGNED)
BEGIN
    DECLARE v_user INT UNSIGNED;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        INSERT INTO app_user (email, password_hash, role_id, status)
        VALUES (p_email, p_password_hash,
                (SELECT role_id FROM role WHERE role_name = 'institution'), 'pending');
        SET v_user = LAST_INSERT_ID();

        INSERT INTO institution (user_id, institution_name, country_id, city, website_url,
                                 institution_type, approval_status)
        VALUES (v_user, p_name, p_country, p_city, p_website, p_type, 'pending');
        SET p_institution_id = LAST_INSERT_ID();
    COMMIT;
END$$

CREATE PROCEDURE sp_register_guest(
    IN  p_email             VARCHAR(120),
    IN  p_password_hash     CHAR(64),
    IN  p_display_name      VARCHAR(60),
    IN  p_interest_country  SMALLINT UNSIGNED,
    OUT p_guest_id          INT UNSIGNED)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        INSERT INTO app_user (email, password_hash, role_id, status)
        VALUES (p_email, p_password_hash,
                (SELECT role_id FROM role WHERE role_name = 'guest'), 'pending');
        SET p_guest_id = LAST_INSERT_ID();

        INSERT INTO guest_profile (guest_id, display_name, interest_country_id)
        VALUES (p_guest_id, p_display_name, p_interest_country);
    COMMIT;
END$$

CREATE PROCEDURE sp_verify_email(IN p_user INT UNSIGNED)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM app_user WHERE user_id = p_user) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found';
    END IF;

    UPDATE app_user u
    JOIN role r ON r.role_id = u.role_id
       SET u.email_verified = 1,
           u.status = IF(r.role_name IN ('student','guest','admin') AND u.status = 'pending',
                         'active', u.status)
     WHERE u.user_id = p_user;
END$$

CREATE PROCEDURE sp_issue_verification_token(IN p_user INT UNSIGNED, OUT p_token CHAR(64))
BEGIN
    DECLARE v_verified TINYINT(1);
    DECLARE v_recent INT;
    -- Missing user IDs are handled by the explicit validation below.
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_verified = NULL;

    SET v_verified = NULL;
    SELECT email_verified INTO v_verified FROM app_user WHERE user_id = p_user;
    IF v_verified IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found';
    ELSEIF v_verified = 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email address is already verified';
    END IF;

    SELECT COUNT(*) INTO v_recent
      FROM email_verification
     WHERE user_id = p_user
       AND created_at > DATE_SUB(NOW(), INTERVAL 1 HOUR);
    IF v_recent >= 3 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Too many verification requests - try again later';
    END IF;

    -- Only the SHA-256 of the token is stored; the plain token is e-mailed to the user
    SET p_token = SHA2(CONCAT(UUID(), RAND(), p_user, NOW(6)), 256);
    INSERT INTO email_verification (user_id, token_hash, expires_at)
    VALUES (p_user, SHA2(p_token, 256), DATE_ADD(NOW(), INTERVAL 24 HOUR));
END$$

CREATE PROCEDURE sp_confirm_email(IN p_token CHAR(64))
BEGIN
    DECLARE v_id INT UNSIGNED;
    DECLARE v_user INT UNSIGNED;
    DECLARE v_expires DATETIME;
    DECLARE v_used DATETIME;
    -- Invalid or unknown tokens are converted into the procedure's own
    -- 'Invalid verification token' response.
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_id = NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET v_id = NULL;
    SELECT verification_id, user_id, expires_at, used_at
      INTO v_id, v_user, v_expires, v_used
      FROM email_verification
     WHERE token_hash = SHA2(p_token, 256);

    IF v_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid verification token';
    ELSEIF v_used IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Verification token has already been used';
    ELSEIF v_expires < NOW() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Verification token has expired';
    END IF;

    START TRANSACTION;
        UPDATE email_verification SET used_at = NOW() WHERE verification_id = v_id;
        CALL sp_verify_email(v_user);
    COMMIT;
END$$

CREATE PROCEDURE sp_authenticate(
    IN  p_email         VARCHAR(120),
    IN  p_password_hash CHAR(64),
    IN  p_ip            VARCHAR(45),
    OUT p_result        VARCHAR(20),
    OUT p_user_id       INT UNSIGNED)
BEGIN
    DECLARE v_id INT UNSIGNED;
    DECLARE v_hash CHAR(64);
    DECLARE v_status VARCHAR(20);
    DECLARE v_verified TINYINT(1);
    DECLARE v_failed TINYINT UNSIGNED;
    DECLARE v_locked DATETIME;
    -- An unknown email must produce the intended 'invalid' result rather than
    -- aborting the procedure with an unhandled NOT FOUND condition.
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_id = NULL;

    SET p_user_id = NULL;
    SET v_id = NULL;

    SELECT user_id, password_hash, status, email_verified, failed_login_count, locked_until
      INTO v_id, v_hash, v_status, v_verified, v_failed, v_locked
      FROM app_user
     WHERE email = p_email;

    IF v_id IS NULL THEN
        SET p_result = 'invalid';
        INSERT INTO login_log (user_id, email, success, failure_reason, ip_address)
        VALUES (NULL, p_email, 0, 'unknown_email', p_ip);
    ELSEIF v_locked IS NOT NULL AND v_locked > NOW() THEN
        SET p_result = 'locked';
        INSERT INTO login_log (user_id, email, success, failure_reason, ip_address)
        VALUES (v_id, p_email, 0, 'account_locked', p_ip);
    ELSEIF v_status IN ('suspended','deleted') THEN
        SET p_result = 'disabled';
        INSERT INTO login_log (user_id, email, success, failure_reason, ip_address)
        VALUES (v_id, p_email, 0, 'account_disabled', p_ip);
    ELSEIF v_hash <> p_password_hash THEN
        -- Five wrong passwords lock the account for 15 minutes
        IF v_failed + 1 >= 5 THEN
            UPDATE app_user
               SET failed_login_count = 0,
                   locked_until = DATE_ADD(NOW(), INTERVAL 15 MINUTE)
             WHERE user_id = v_id;
            SET p_result = 'locked';
        ELSE
            UPDATE app_user SET failed_login_count = failed_login_count + 1 WHERE user_id = v_id;
            SET p_result = 'invalid';
        END IF;
        INSERT INTO login_log (user_id, email, success, failure_reason, ip_address)
        VALUES (v_id, p_email, 0, 'wrong_password', p_ip);
    ELSEIF v_verified = 0 THEN
        SET p_result = 'unverified';
        INSERT INTO login_log (user_id, email, success, failure_reason, ip_address)
        VALUES (v_id, p_email, 0, 'email_not_verified', p_ip);
    ELSE
        UPDATE app_user
           SET failed_login_count = 0,
               locked_until = NULL,
               last_login_at = NOW()
         WHERE user_id = v_id;
        SET p_result = 'success';
        SET p_user_id = v_id;
        INSERT INTO login_log (user_id, email, success, failure_reason, ip_address)
        VALUES (v_id, p_email, 1, NULL, p_ip);
    END IF;
END$$

CREATE PROCEDURE sp_change_password(
    IN p_user     INT UNSIGNED,
    IN p_old_hash CHAR(64),
    IN p_new_hash CHAR(64))
BEGIN
    DECLARE v_hash CHAR(64);

    SELECT password_hash INTO v_hash FROM app_user WHERE user_id = p_user AND status = 'active';
    IF v_hash IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Active account not found';
    ELSEIF v_hash <> p_old_hash THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Current password is incorrect';
    ELSEIF p_new_hash = p_old_hash THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The new password must differ from the current password';
    END IF;

    UPDATE app_user SET password_hash = p_new_hash WHERE user_id = p_user;
    INSERT INTO audit_log (table_name, record_id, action_type, db_user, details)
    VALUES ('app_user', p_user, 'PASSWORD_CHANGE', CURRENT_USER(), JSON_OBJECT('user_id', p_user));
    INSERT INTO notification (user_id, category, title, message)
    VALUES (p_user, 'system', 'Password changed', 'Your password was changed. Contact support if this was not you.');
END$$

CREATE PROCEDURE sp_approve_institution(
    IN p_institution INT UNSIGNED,
    IN p_admin       INT UNSIGNED,
    IN p_decision    VARCHAR(10))
BEGIN
    DECLARE v_user INT UNSIGNED;
    DECLARE v_verified TINYINT(1);

    IF p_decision NOT IN ('approved','rejected') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Decision must be approved or rejected';
    END IF;

    IF NOT EXISTS (SELECT 1
                     FROM app_user u
                     JOIN role r ON r.role_id = u.role_id
                    WHERE u.user_id = p_admin
                      AND r.role_name = 'admin'
                      AND u.status = 'active') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an active administrator can approve institutions';
    END IF;

    SELECT user_id INTO v_user FROM institution WHERE institution_id = p_institution;
    IF v_user IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Institution not found or has no account to approve';
    END IF;

    SELECT email_verified INTO v_verified FROM app_user WHERE user_id = v_user;
    IF p_decision = 'approved' AND v_verified = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Institution email must be verified before approval';
    END IF;

    START TRANSACTION;
        UPDATE institution
           SET approval_status = p_decision,
               approved_by = p_admin,
               approved_at = NOW()
         WHERE institution_id = p_institution;

        UPDATE app_user
           SET status = IF(p_decision = 'approved', 'active', 'suspended')
         WHERE user_id = v_user;

        INSERT INTO notification (user_id, category, title, message)
        VALUES (v_user, 'system', 'Institution review completed',
                CONCAT('Your institution profile was ', p_decision, '.'));
    COMMIT;
END$$

CREATE PROCEDURE sp_withdraw_application_core(IN p_application INT UNSIGNED, IN p_actor VARCHAR(100))
BEGIN
    SET @app_actor = p_actor;
    UPDATE application SET status = 'withdrawn' WHERE application_id = p_application;
    SET @app_actor = NULL;

    UPDATE fee_invoice i
       SET i.status = 'cancelled'
     WHERE i.application_id = p_application
       AND i.status IN ('issued','overdue')
       AND NOT EXISTS (SELECT 1 FROM payment p WHERE p.invoice_id = i.invoice_id);
END$$

CREATE PROCEDURE sp_withdraw_application(IN p_application INT UNSIGNED, IN p_actor VARCHAR(100))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET @app_actor = NULL;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM application WHERE application_id = p_application) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application not found';
    END IF;

    START TRANSACTION;
        CALL sp_withdraw_application_core(p_application, p_actor);
    COMMIT;
END$$

CREATE PROCEDURE sp_deactivate_account(IN p_user INT UNSIGNED)
BEGIN
    DECLARE v_role VARCHAR(20);
    DECLARE v_app INT UNSIGNED;
    DECLARE v_done TINYINT DEFAULT 0;
    DECLARE cur CURSOR FOR
        SELECT application_id
          FROM application
         WHERE student_id = p_user
           AND status IN ('draft','submitted','under_review','offered','accepted');
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET @app_actor = NULL;
        RESIGNAL;
    END;

    SELECT r.role_name INTO v_role
      FROM app_user u
      JOIN role r ON r.role_id = u.role_id
     WHERE u.user_id = p_user AND u.status <> 'deleted';
    IF v_role IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Account not found or already deleted';
    END IF;

    START TRANSACTION;
        IF v_role = 'student' THEN
            OPEN cur;
            withdraw_loop: LOOP
                FETCH cur INTO v_app;
                IF v_done = 1 THEN
                    LEAVE withdraw_loop;
                END IF;
                CALL sp_withdraw_application_core(v_app, 'account deactivation');
            END LOOP;
            CLOSE cur;

            UPDATE student SET first_name = 'Deleted', last_name = 'User', phone = NULL
             WHERE student_id = p_user;
            DELETE FROM student_document WHERE student_id = p_user;
            DELETE FROM student_qualification WHERE student_id = p_user;
        END IF;

        UPDATE app_user
           SET status = 'deleted',
               email = CONCAT('deleted_', user_id, '@removed.invalid'),
               password_hash = SHA2(UUID(), 256),
               email_verified = 0
         WHERE user_id = p_user;

        INSERT INTO audit_log (table_name, record_id, action_type, db_user, details)
        VALUES ('app_user', p_user, 'ACCOUNT_DELETED', CURRENT_USER(), JSON_OBJECT('role', v_role));
    COMMIT;
END$$

-- ===== academic sessions =============================================

CREATE PROCEDURE sp_create_academic_session(
    IN  p_label   VARCHAR(9),
    IN  p_start   DATE,
    IN  p_end     DATE,
    OUT p_session SMALLINT UNSIGNED)
BEGIN
    INSERT INTO academic_session (session_label, start_date, end_date)
    VALUES (p_label, p_start, p_end);
    SET p_session = LAST_INSERT_ID();
END$$

CREATE PROCEDURE sp_set_current_session(IN p_session SMALLINT UNSIGNED)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM academic_session WHERE session_id = p_session) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Academic session not found';
    END IF;

    UPDATE academic_session
       SET is_current = IF(session_id = p_session, 1, 0)
     WHERE session_id > 0;
END$$

-- ===== qualifications, rewards and notifications =====================

CREATE PROCEDURE sp_add_qualification(
    IN p_student   INT UNSIGNED,
    IN p_qual_type SMALLINT UNSIGNED,
    IN p_score     DECIMAL(6,2),
    IN p_year      YEAR)
BEGIN
    INSERT INTO student_qualification (student_id, qual_type_id, score, year_obtained)
    VALUES (p_student, p_qual_type, p_score, p_year) AS new_row
    ON DUPLICATE KEY UPDATE score = new_row.score,
                            year_obtained = new_row.year_obtained,
                            verified = 0;
END$$

CREATE PROCEDURE sp_award_coins(
    IN p_student INT UNSIGNED,
    IN p_amount  INT,
    IN p_reason  VARCHAR(60))
BEGIN
    INSERT INTO coin_transaction (student_id, amount, reason)
    VALUES (p_student, p_amount, p_reason);
END$$

CREATE PROCEDURE sp_send_notification(
    IN p_user     INT UNSIGNED,
    IN p_category VARCHAR(20),
    IN p_title    VARCHAR(120),
    IN p_message  VARCHAR(500))
BEGIN
    INSERT INTO notification (user_id, category, title, message)
    VALUES (p_user, p_category, p_title, p_message);
END$$

CREATE PROCEDURE sp_mark_notifications_read(IN p_user INT UNSIGNED)
BEGIN
    UPDATE notification
       SET is_read = 1
     WHERE user_id = p_user
       AND is_read = 0;
    SELECT ROW_COUNT() AS notifications_marked_read;
END$$

-- ===== application workflow ==========================================

CREATE PROCEDURE sp_submit_application(
    IN  p_student        INT UNSIGNED,
    IN  p_programme      INT UNSIGNED,
    IN  p_statement      TEXT,
    OUT p_application_id INT UNSIGNED)
BEGIN
    DECLARE v_user_status VARCHAR(20);
    DECLARE v_open TINYINT(1);
    DECLARE v_deadline DATE;
    DECLARE v_inst_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT u.status INTO v_user_status
      FROM student s
      JOIN app_user u ON u.user_id = s.student_id
     WHERE s.student_id = p_student;
    IF v_user_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student not found';
    ELSEIF v_user_status <> 'active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student account is not active - verify your email first';
    END IF;

    SELECT p.is_open, p.application_deadline, i.approval_status
      INTO v_open, v_deadline, v_inst_status
      FROM programme p
      JOIN institution i ON i.institution_id = p.institution_id
     WHERE p.programme_id = p_programme;
    IF v_open IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Programme not found';
    ELSEIF v_inst_status <> 'approved' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Institution is not approved to receive applications';
    ELSEIF v_open = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Programme is closed for applications';
    ELSEIF v_deadline < CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application deadline has passed';
    END IF;

    IF fn_is_eligible(p_student, p_programme) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student is not eligible: qualification requirements not met';
    END IF;

    IF EXISTS (SELECT 1 FROM application WHERE student_id = p_student AND programme_id = p_programme) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student has already applied to this programme';
    END IF;

    START TRANSACTION;
        INSERT INTO application (student_id, programme_id, status, statement, submitted_at)
        VALUES (p_student, p_programme, 'submitted', p_statement, NOW());
        SET p_application_id = LAST_INSERT_ID();
        CALL sp_award_coins(p_student, 10, 'Application submitted');
    COMMIT;
END$$

CREATE PROCEDURE sp_update_application_status(
    IN p_application INT UNSIGNED,
    IN p_new_status  VARCHAR(20),
    IN p_note        VARCHAR(255),
    IN p_actor       VARCHAR(100))
BEGIN
    IF NOT EXISTS (SELECT 1 FROM application WHERE application_id = p_application) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application not found';
    END IF;

    SET @app_actor = p_actor;
    UPDATE application
       SET status = p_new_status,
           decision_note = COALESCE(p_note, decision_note)
     WHERE application_id = p_application;
    SET @app_actor = NULL;
END$$

CREATE PROCEDURE sp_enrol_student(
    IN  p_application INT UNSIGNED,
    IN  p_session     SMALLINT UNSIGNED,
    OUT p_matric      VARCHAR(20))
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_student INT UNSIGNED;
    DECLARE v_programme INT UNSIGNED;
    DECLARE v_institution INT UNSIGNED;
    DECLARE v_seats SMALLINT UNSIGNED;
    DECLARE v_fee DECIMAL(10,2);
    DECLARE v_currency CHAR(3);
    DECLARE v_taken INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET @app_actor = NULL;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM academic_session WHERE session_id = p_session) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Academic session not found';
    END IF;

    START TRANSACTION;
        SELECT a.status, a.student_id, a.programme_id, p.institution_id, p.tuition_fee, p.currency
          INTO v_status, v_student, v_programme, v_institution, v_fee, v_currency
          FROM application a
          JOIN programme p ON p.programme_id = a.programme_id
         WHERE a.application_id = p_application
           FOR UPDATE;

        IF v_status IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application not found';
        ELSEIF v_status <> 'accepted' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only accepted applications can be enrolled';
        END IF;

        -- Locking the programme row serialises concurrent enrolments for the last seat
        SELECT seats INTO v_seats FROM programme WHERE programme_id = v_programme FOR UPDATE;
        SELECT COUNT(*) INTO v_taken
          FROM enrolment e
          JOIN application a ON a.application_id = e.application_id
         WHERE a.programme_id = v_programme;
        IF v_taken >= v_seats THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No seats left on this programme';
        END IF;

        SET p_matric = CONCAT('SE', YEAR(CURDATE()), '-', LPAD(v_institution, 3, '0'), '-', LPAD(p_application, 5, '0'));
        INSERT INTO enrolment (application_id, session_id, matric_number, enrolled_on)
        VALUES (p_application, p_session, p_matric, CURDATE());

        SET @app_actor = 'sp_enrol_student';
        UPDATE application SET status = 'enrolled' WHERE application_id = p_application;
        SET @app_actor = NULL;

        IF v_fee > 0 THEN
            INSERT INTO fee_invoice (application_id, invoice_type, amount, currency, due_date)
            VALUES (p_application, 'tuition_deposit', ROUND(v_fee * 0.10, 2), v_currency,
                    DATE_ADD(CURDATE(), INTERVAL 30 DAY));
        END IF;

        CALL sp_award_coins(v_student, 50, 'Enrolment completed');
    COMMIT;
END$$

-- ===== course registration ===========================================

CREATE PROCEDURE sp_register_course(
    IN  p_enrolment    INT UNSIGNED,
    IN  p_course       INT UNSIGNED,
    IN  p_session      SMALLINT UNSIGNED,
    OUT p_registration INT UNSIGNED)
BEGIN
    DECLARE v_credits TINYINT UNSIGNED;
    DECLARE v_capacity SMALLINT UNSIGNED;
    DECLARE v_taken INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM academic_session WHERE session_id = p_session) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Academic session not found';
    END IF;

    START TRANSACTION;
        SELECT credits, capacity INTO v_credits, v_capacity
          FROM course
         WHERE course_id = p_course
           FOR UPDATE;
        IF v_credits IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Course not found';
        END IF;

        IF fn_course_load(p_enrolment, p_session) + v_credits > 30 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Credit limit of 30 per session exceeded';
        END IF;

        IF EXISTS (SELECT 1 FROM course_registration
                    WHERE enrolment_id = p_enrolment AND course_id = p_course
                      AND session_id = p_session AND status = 'registered') THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Already registered for this course';
        END IF;

        SELECT COUNT(*) INTO v_taken
          FROM course_registration
         WHERE course_id = p_course AND session_id = p_session AND status = 'registered';
        IF v_taken >= v_capacity THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Course is full';
        END IF;

        IF EXISTS (SELECT 1 FROM course_registration
                    WHERE enrolment_id = p_enrolment AND course_id = p_course
                      AND session_id = p_session AND status = 'dropped') THEN
            UPDATE course_registration
               SET status = 'registered', registered_at = NOW()
             WHERE enrolment_id = p_enrolment AND course_id = p_course AND session_id = p_session;
            SELECT registration_id INTO p_registration
              FROM course_registration
             WHERE enrolment_id = p_enrolment AND course_id = p_course AND session_id = p_session;
        ELSE
            INSERT INTO course_registration (enrolment_id, course_id, session_id)
            VALUES (p_enrolment, p_course, p_session);
            SET p_registration = LAST_INSERT_ID();
        END IF;
    COMMIT;
END$$

CREATE PROCEDURE sp_drop_course(IN p_registration INT UNSIGNED)
BEGIN
    UPDATE course_registration
       SET status = 'dropped'
     WHERE registration_id = p_registration
       AND status = 'registered';

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No active registration found to drop';
    END IF;
END$$

-- ===== fees and payments =============================================

CREATE PROCEDURE sp_issue_invoice(
    IN  p_application INT UNSIGNED,
    IN  p_type        VARCHAR(20),
    IN  p_amount      DECIMAL(10,2),
    IN  p_currency    CHAR(3),
    IN  p_due_days    INT,
    OUT p_invoice     INT UNSIGNED)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM application WHERE application_id = p_application) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application not found';
    END IF;
    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoice amount must be positive';
    END IF;
    IF NOT REGEXP_LIKE(p_currency, '^[A-Z]{3}$', 'c') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Currency must be a three-letter ISO code';
    END IF;
    IF p_due_days < 0 OR p_due_days > 365 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Due date must be within 0 to 365 days';
    END IF;

    INSERT INTO fee_invoice (application_id, invoice_type, amount, currency, due_date)
    VALUES (p_application, p_type, p_amount, p_currency, DATE_ADD(CURDATE(), INTERVAL p_due_days DAY));
    SET p_invoice = LAST_INSERT_ID();
END$$

CREATE PROCEDURE sp_record_payment(
    IN  p_invoice   INT UNSIGNED,
    IN  p_amount    DECIMAL(10,2),
    IN  p_method    VARCHAR(20),
    IN  p_reference VARCHAR(40),
    OUT p_payment   INT UNSIGNED)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        INSERT INTO payment (invoice_id, amount, method, reference)
        VALUES (p_invoice, p_amount, p_method, p_reference);
        SET p_payment = LAST_INSERT_ID();
    COMMIT;
END$$

CREATE PROCEDURE sp_cancel_invoice(IN p_invoice INT UNSIGNED, IN p_actor VARCHAR(100))
BEGIN
    DECLARE v_status VARCHAR(20);

    SELECT status INTO v_status FROM fee_invoice WHERE invoice_id = p_invoice;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoice not found';
    ELSEIF v_status IN ('paid','cancelled') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoice is already settled or cancelled';
    END IF;
    IF EXISTS (SELECT 1 FROM payment WHERE invoice_id = p_invoice) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An invoice with payments cannot be cancelled';
    END IF;

    UPDATE fee_invoice SET status = 'cancelled' WHERE invoice_id = p_invoice;
    INSERT INTO audit_log (table_name, record_id, action_type, db_user, details)
    VALUES ('fee_invoice', p_invoice, 'CANCELLED', CURRENT_USER(), JSON_OBJECT('actor', p_actor));
END$$

-- ===== scholarships ==================================================

CREATE PROCEDURE sp_apply_scholarship(
    IN  p_application INT UNSIGNED,
    IN  p_scholarship INT UNSIGNED,
    OUT p_sa          INT UNSIGNED)
BEGIN
    DECLARE v_student INT UNSIGNED;
    DECLARE v_status VARCHAR(20);
    DECLARE v_app_inst INT UNSIGNED;
    DECLARE v_sch_inst INT UNSIGNED;
    DECLARE v_open TINYINT(1);
    DECLARE v_deadline DATE;
    DECLARE v_qual SMALLINT UNSIGNED;
    DECLARE v_min DECIMAL(6,2);
    DECLARE v_score DECIMAL(6,2);

    SELECT a.student_id, a.status, p.institution_id
      INTO v_student, v_status, v_app_inst
      FROM application a
      JOIN programme p ON p.programme_id = a.programme_id
     WHERE a.application_id = p_application;
    IF v_student IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application not found';
    END IF;

    SELECT institution_id, is_open, application_deadline, qual_type_id, min_score
      INTO v_sch_inst, v_open, v_deadline, v_qual, v_min
      FROM scholarship
     WHERE scholarship_id = p_scholarship;
    IF v_sch_inst IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship not found';
    ELSEIF v_open = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship is closed';
    ELSEIF v_deadline < CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship deadline has passed';
    END IF;

    IF v_qual IS NOT NULL THEN
        SELECT score INTO v_score
          FROM student_qualification
         WHERE student_id = v_student AND qual_type_id = v_qual;
        IF v_score IS NULL OR v_score < v_min THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship qualification threshold not met';
        END IF;
    END IF;

    INSERT INTO scholarship_application (scholarship_id, application_id)
    VALUES (p_scholarship, p_application);
    SET p_sa = LAST_INSERT_ID();
END$$

CREATE PROCEDURE sp_decide_scholarship(
    IN p_sa       INT UNSIGNED,
    IN p_decision VARCHAR(10),
    IN p_actor    VARCHAR(100))
BEGIN
    DECLARE v_scholarship INT UNSIGNED;
    DECLARE v_student INT UNSIGNED;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET @app_actor = NULL;
        RESIGNAL;
    END;

    IF p_decision NOT IN ('awarded','declined','revoked') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Decision must be awarded, declined or revoked';
    END IF;

    START TRANSACTION;
        SELECT sa.scholarship_id, a.student_id
          INTO v_scholarship, v_student
          FROM scholarship_application sa
          JOIN application a ON a.application_id = sa.application_id
         WHERE sa.sa_id = p_sa;
        IF v_scholarship IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Scholarship application not found';
        END IF;

        -- Lock the scholarship so concurrent awards cannot exceed its seats
        SELECT scholarship_id INTO v_scholarship
          FROM scholarship
         WHERE scholarship_id = v_scholarship
           FOR UPDATE;

        SET @app_actor = p_actor;
        UPDATE scholarship_application SET status = p_decision WHERE sa_id = p_sa;
        SET @app_actor = NULL;

        IF p_decision = 'awarded' THEN
            CALL sp_award_coins(v_student, 25, 'Scholarship awarded');
        END IF;
    COMMIT;
END$$

-- ===== discovery and reporting =======================================

CREATE PROCEDURE sp_student_eligible_programmes(
    IN p_student INT UNSIGNED,
    IN p_country SMALLINT UNSIGNED,
    IN p_field   SMALLINT UNSIGNED)
BEGIN
    SELECT pr.programme_id,
           pr.programme_name,
           i.institution_name,
           c.country_name,
           lv.level_name,
           f.field_name,
           pr.tuition_fee,
           pr.currency,
           pr.application_deadline,
           fn_seats_remaining(pr.programme_id) AS seats_left,
           EXISTS (SELECT 1
                     FROM application a
                    WHERE a.student_id = p_student
                      AND a.programme_id = pr.programme_id) AS already_applied
    FROM programme pr
    JOIN institution i      ON i.institution_id = pr.institution_id
    JOIN country c          ON c.country_id = i.country_id
    JOIN education_level lv ON lv.level_id = pr.level_id
    JOIN field_of_study f   ON f.field_id = pr.field_id
    WHERE pr.is_open = 1
      AND pr.application_deadline >= CURDATE()
      AND i.approval_status = 'approved'
      AND fn_is_eligible(p_student, pr.programme_id) = 1
      AND (p_country IS NULL OR i.country_id = p_country)
      AND (p_field   IS NULL OR pr.field_id = p_field)
    ORDER BY pr.tuition_fee, pr.programme_name;
END$$

CREATE PROCEDURE sp_institution_applications(IN p_institution INT UNSIGNED, IN p_status VARCHAR(20))
BEGIN
    SELECT a.application_id,
           a.status,
           CONCAT(s.first_name, ' ', s.last_name) AS student_name,
           c.country_name AS student_country,
           p.programme_name,
           a.submitted_at,
           (SELECT COUNT(*)
              FROM application_document ad
             WHERE ad.application_id = a.application_id) AS documents_attached
    FROM application a
    JOIN programme p ON p.programme_id = a.programme_id
    JOIN student s   ON s.student_id = a.student_id
    JOIN country c   ON c.country_id = s.country_id
    WHERE p.institution_id = p_institution
      AND (p_status IS NULL OR a.status = p_status)
    ORDER BY a.submitted_at DESC;
END$$

CREATE PROCEDURE sp_programme_match(IN p_programme INT UNSIGNED)
BEGIN
    -- Talent discovery: students who satisfy every requirement and have not applied yet
    SELECT s.student_id,
           CONCAT(s.first_name, ' ', s.last_name) AS student_name,
           c.country_name,
           lv.level_name AS education_level,
           (SELECT COUNT(*)
              FROM student_document d
             WHERE d.student_id = s.student_id
               AND d.sharing <> 'private') AS shared_documents
    FROM student s
    JOIN app_user u         ON u.user_id = s.student_id AND u.status = 'active'
    JOIN country c          ON c.country_id = s.country_id
    JOIN education_level lv ON lv.level_id = s.education_level_id
    WHERE fn_is_eligible(s.student_id, p_programme) = 1
      AND NOT EXISTS (SELECT 1
                        FROM application a
                       WHERE a.student_id = s.student_id
                         AND a.programme_id = p_programme)
    ORDER BY s.last_name, s.first_name;
END$$

CREATE PROCEDURE sp_enrolment_statistics(IN p_session SMALLINT UNSIGNED)
BEGIN
    SELECT i.institution_name,
           p.programme_name,
           p.seats,
           COUNT(e.enrolment_id) AS enrolled,
           ROUND(COUNT(e.enrolment_id) * 100 / p.seats, 1) AS fill_rate_pct
    FROM programme p
    JOIN institution i       ON i.institution_id = p.institution_id
    LEFT JOIN application a  ON a.programme_id = p.programme_id
    LEFT JOIN enrolment e    ON e.application_id = a.application_id
                            AND (p_session IS NULL OR e.session_id = p_session)
    GROUP BY p.programme_id, i.institution_name, p.programme_name, p.seats
    ORDER BY enrolled DESC, p.programme_name;
END$$

CREATE PROCEDURE sp_revenue_report(
    IN p_institution INT UNSIGNED,
    IN p_from        DATE,
    IN p_to          DATE)
BEGIN
    SELECT DATE_FORMAT(py.paid_at, '%Y-%m') AS month_paid,
           fi.currency,
           fi.invoice_type,
           COUNT(*)       AS payments,
           SUM(py.amount) AS collected
    FROM payment py
    JOIN fee_invoice fi ON fi.invoice_id = py.invoice_id
    JOIN application a  ON a.application_id = fi.application_id
    JOIN programme p    ON p.programme_id = a.programme_id
    WHERE p.institution_id = p_institution
      AND DATE(py.paid_at) BETWEEN p_from AND p_to
    GROUP BY DATE_FORMAT(py.paid_at, '%Y-%m'), fi.currency, fi.invoice_type
    ORDER BY month_paid, fi.currency, fi.invoice_type;
END$$

-- ===== online exams ==================================================

CREATE PROCEDURE sp_assign_exam(IN p_exam INT UNSIGNED, IN p_student INT UNSIGNED)
BEGIN
    DECLARE v_institution INT UNSIGNED;

    SELECT institution_id INTO v_institution FROM exam WHERE exam_id = p_exam;
    IF v_institution IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Exam not found';
    END IF;

    IF NOT EXISTS (SELECT 1
                     FROM application a
                     JOIN programme p ON p.programme_id = a.programme_id
                    WHERE a.student_id = p_student
                      AND p.institution_id = v_institution
                      AND a.status IN ('submitted','under_review','offered','accepted')) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student has no active application to this institution';
    END IF;

    IF EXISTS (SELECT 1 FROM exam_assignment WHERE exam_id = p_exam AND student_id = p_student) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Exam already assigned to this student';
    END IF;

    INSERT INTO exam_assignment (exam_id, student_id) VALUES (p_exam, p_student);
END$$

CREATE PROCEDURE sp_start_attempt(
    IN  p_exam    INT UNSIGNED,
    IN  p_student INT UNSIGNED,
    OUT p_attempt INT UNSIGNED)
BEGIN
    DECLARE v_opens DATETIME;
    DECLARE v_closes DATETIME;

    SELECT opens_at, closes_at INTO v_opens, v_closes FROM exam WHERE exam_id = p_exam;
    IF v_opens IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Exam not found';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM exam_assignment WHERE exam_id = p_exam AND student_id = p_student) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Exam has not been assigned to this student';
    END IF;
    IF NOW() < v_opens OR NOW() > v_closes THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Exam window is not open';
    END IF;
    IF EXISTS (SELECT 1 FROM exam_attempt WHERE exam_id = p_exam AND student_id = p_student) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only one attempt is allowed per exam';
    END IF;

    INSERT INTO exam_attempt (exam_id, student_id) VALUES (p_exam, p_student);
    SET p_attempt = LAST_INSERT_ID();
END$$

CREATE PROCEDURE sp_save_answer(
    IN p_attempt  INT UNSIGNED,
    IN p_question INT UNSIGNED,
    IN p_option   CHAR(1))
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_started DATETIME;
    DECLARE v_minutes SMALLINT UNSIGNED;

    SELECT t.status, t.started_at, e.duration_minutes
      INTO v_status, v_started, v_minutes
      FROM exam_attempt t
      JOIN exam e ON e.exam_id = t.exam_id
     WHERE t.attempt_id = p_attempt;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attempt not found';
    ELSEIF v_status <> 'in_progress' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attempt is already closed';
    ELSEIF NOW() > DATE_ADD(v_started, INTERVAL v_minutes MINUTE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Time limit exceeded - answer not saved';
    END IF;

    INSERT INTO attempt_answer (attempt_id, question_id, chosen_option)
    VALUES (p_attempt, p_question, p_option) AS new_row
    ON DUPLICATE KEY UPDATE chosen_option = new_row.chosen_option,
                            answered_at = NOW();
END$$

CREATE PROCEDURE sp_grade_attempt(IN p_attempt INT UNSIGNED, IN p_final_status VARCHAR(10))
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_exam INT UNSIGNED;
    DECLARE v_student INT UNSIGNED;
    DECLARE v_pass DECIMAL(5,2);
    DECLARE v_total INT;
    DECLARE v_earned INT;
    DECLARE v_score DECIMAL(5,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        SELECT t.status, t.exam_id, t.student_id, e.pass_mark
          INTO v_status, v_exam, v_student, v_pass
          FROM exam_attempt t
          JOIN exam e ON e.exam_id = t.exam_id
         WHERE t.attempt_id = p_attempt
           FOR UPDATE;

        IF v_status IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attempt not found';
        ELSEIF v_status <> 'in_progress' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attempt has already been finalised';
        END IF;

        SELECT COALESCE(SUM(marks), 0) INTO v_total FROM exam_question WHERE exam_id = v_exam;
        IF v_total = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Exam has no questions';
        END IF;

        SELECT COALESCE(SUM(q.marks), 0) INTO v_earned
          FROM attempt_answer aa
          JOIN exam_question q ON q.question_id = aa.question_id
         WHERE aa.attempt_id = p_attempt
           AND aa.chosen_option = q.correct_option;
        SET v_score = ROUND(v_earned * 100 / v_total, 2);

        UPDATE exam_attempt
           SET status = p_final_status,
               submitted_at = NOW(),
               score = v_score
         WHERE attempt_id = p_attempt;

        IF p_final_status = 'graded' AND v_score >= v_pass THEN
            CALL sp_award_coins(v_student, 20, 'Passed an exam');
        END IF;
    COMMIT;
END$$

CREATE PROCEDURE sp_submit_attempt(IN p_attempt INT UNSIGNED)
BEGIN
    DECLARE v_started DATETIME;
    DECLARE v_minutes SMALLINT UNSIGNED;

    SELECT t.started_at, e.duration_minutes
      INTO v_started, v_minutes
      FROM exam_attempt t
      JOIN exam e ON e.exam_id = t.exam_id
     WHERE t.attempt_id = p_attempt;

    IF v_started IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attempt not found';
    END IF;

    -- A 60-second grace period is allowed; later submissions are recorded as expired
    IF NOW() > DATE_ADD(v_started, INTERVAL (v_minutes * 60 + 60) SECOND) THEN
        CALL sp_grade_attempt(p_attempt, 'expired');
    ELSE
        CALL sp_grade_attempt(p_attempt, 'graded');
    END IF;
END$$

CREATE PROCEDURE sp_expire_attempts()
BEGIN
    DECLARE v_id INT UNSIGNED;
    DECLARE v_done TINYINT DEFAULT 0;
    DECLARE cur CURSOR FOR
        SELECT t.attempt_id
          FROM exam_attempt t
          JOIN exam e ON e.exam_id = t.exam_id
         WHERE t.status = 'in_progress'
           AND DATE_ADD(t.started_at, INTERVAL e.duration_minutes MINUTE) < NOW();
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_id;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;
        CALL sp_grade_attempt(v_id, 'expired');
    END LOOP;
    CLOSE cur;
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- SECTION 12: TRIGGERS
-- Rules enforced on every write, whichever program or user performs it.
-- ---------------------------------------------------------------------

DELIMITER $$

-- ===== students and qualifications ===================================

CREATE TRIGGER trg_student_bi BEFORE INSERT ON student FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(20);

    SELECT r.role_name INTO v_role
      FROM app_user u
      JOIN role r ON r.role_id = u.role_id
     WHERE u.user_id = NEW.student_id;

    IF v_role IS NULL OR v_role <> 'student' THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'A student profile can only belong to an account with the student role';
    END IF;
    IF TIMESTAMPDIFF(YEAR, NEW.date_of_birth, CURDATE()) < 15 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student must be at least 15 years old';
    END IF;
END$$

CREATE TRIGGER trg_student_bu BEFORE UPDATE ON student FOR EACH ROW
BEGIN
    IF NEW.date_of_birth <> OLD.date_of_birth
       AND TIMESTAMPDIFF(YEAR, NEW.date_of_birth, CURDATE()) < 15 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student must be at least 15 years old';
    END IF;
END$$

CREATE TRIGGER trg_sq_bi BEFORE INSERT ON student_qualification FOR EACH ROW
BEGIN
    DECLARE v_max DECIMAL(6,2);
    SELECT max_score INTO v_max FROM qualification_type WHERE qual_type_id = NEW.qual_type_id;
    IF NEW.score > v_max THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Score exceeds the maximum for this qualification type';
    END IF;
END$$

CREATE TRIGGER trg_sq_bu BEFORE UPDATE ON student_qualification FOR EACH ROW
BEGIN
    DECLARE v_max DECIMAL(6,2);
    SELECT max_score INTO v_max FROM qualification_type WHERE qual_type_id = NEW.qual_type_id;
    IF NEW.score > v_max THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Score exceeds the maximum for this qualification type';
    END IF;
END$$

-- ===== programmes, requirements and sessions =========================

CREATE TRIGGER trg_req_bi BEFORE INSERT ON programme_requirement FOR EACH ROW
BEGIN
    DECLARE v_max DECIMAL(6,2);
    SELECT max_score INTO v_max FROM qualification_type WHERE qual_type_id = NEW.qual_type_id;
    IF NEW.min_score > v_max THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Required minimum exceeds the maximum for this qualification type';
    END IF;
END$$

CREATE TRIGGER trg_programme_bi BEFORE INSERT ON programme FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT approval_status INTO v_status FROM institution WHERE institution_id = NEW.institution_id;
    IF v_status <> 'approved' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only approved institutions can publish programmes';
    END IF;
END$$

CREATE TRIGGER trg_programme_bu BEFORE UPDATE ON programme FOR EACH ROW
BEGIN
    DECLARE v_enrolled INT;

    IF NEW.seats < OLD.seats THEN
        SELECT COUNT(*) INTO v_enrolled
          FROM enrolment e
          JOIN application a ON a.application_id = e.application_id
         WHERE a.programme_id = OLD.programme_id;
        IF NEW.seats < v_enrolled THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seats cannot be reduced below the number already enrolled';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_session_bi BEFORE INSERT ON academic_session FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1
                 FROM academic_session
                WHERE NEW.start_date < end_date
                  AND NEW.end_date > start_date) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Academic sessions must not overlap';
    END IF;
END$$

CREATE TRIGGER trg_session_bu BEFORE UPDATE ON academic_session FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1
                 FROM academic_session
                WHERE session_id <> OLD.session_id
                  AND NEW.start_date < end_date
                  AND NEW.end_date > start_date) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Academic sessions must not overlap';
    END IF;
END$$

-- ===== application life cycle ========================================

CREATE TRIGGER trg_application_bi BEFORE INSERT ON application FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);

    IF NEW.status NOT IN ('draft','submitted') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new application must start as draft or submitted';
    END IF;

    SELECT i.approval_status INTO v_status
      FROM programme p
      JOIN institution i ON i.institution_id = p.institution_id
     WHERE p.programme_id = NEW.programme_id;
    IF v_status IS NULL OR v_status <> 'approved' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Institution is not approved to receive applications';
    END IF;

    IF NEW.status = 'submitted' AND NEW.submitted_at IS NULL THEN
        SET NEW.submitted_at = NOW();
    END IF;
END$$

CREATE TRIGGER trg_application_bu BEFORE UPDATE ON application FOR EACH ROW
BEGIN
    DECLARE v_msg VARCHAR(128);

    IF NEW.student_id <> OLD.student_id OR NEW.programme_id <> OLD.programme_id THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'An application cannot be moved to another student or programme';
    END IF;

    IF NEW.status <> OLD.status THEN
        IF fn_valid_transition(OLD.status, NEW.status) = 0 THEN
            -- MESSAGE_TEXT must be a variable when it is built dynamically
            SET v_msg = CONCAT('Invalid status transition: ', OLD.status, ' -> ', NEW.status);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
        IF NEW.status = 'submitted' AND NEW.submitted_at IS NULL THEN
            SET NEW.submitted_at = NOW();
        END IF;
        IF NEW.status IN ('offered','rejected') THEN
            SET NEW.decided_at = NOW();
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_application_ai AFTER INSERT ON application FOR EACH ROW
BEGIN
    INSERT INTO application_status_history (application_id, old_status, new_status, changed_by)
    VALUES (NEW.application_id, NULL, NEW.status, COALESCE(@app_actor, CURRENT_USER()));
END$$

CREATE TRIGGER trg_application_au AFTER UPDATE ON application FOR EACH ROW
BEGIN
    IF NEW.status <> OLD.status THEN
        INSERT INTO application_status_history (application_id, old_status, new_status, changed_by)
        VALUES (NEW.application_id, OLD.status, NEW.status, COALESCE(@app_actor, CURRENT_USER()));

        INSERT INTO notification (user_id, category, title, message)
        VALUES (NEW.student_id, 'application', 'Application status updated',
                CONCAT('Your application #', NEW.application_id, ' changed from ',
                       OLD.status, ' to ', NEW.status, '.'));
    END IF;
END$$

CREATE TRIGGER trg_application_bd BEFORE DELETE ON application FOR EACH ROW
BEGIN
    IF OLD.status <> 'draft' THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Only draft applications can be deleted - withdraw the application instead';
    END IF;
END$$

-- ===== documents =====================================================

CREATE TRIGGER trg_appdoc_bi BEFORE INSERT ON application_document FOR EACH ROW
BEGIN
    DECLARE v_app_student INT UNSIGNED;
    DECLARE v_doc_student INT UNSIGNED;
    DECLARE v_sharing VARCHAR(20);

    SELECT student_id INTO v_app_student FROM application WHERE application_id = NEW.application_id;
    SELECT student_id, sharing INTO v_doc_student, v_sharing
      FROM student_document
     WHERE document_id = NEW.document_id;

    IF v_app_student IS NULL OR v_doc_student IS NULL OR v_app_student <> v_doc_student THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A document can only be attached to its owner''s own application';
    END IF;
    IF v_sharing = 'private' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Private documents cannot be attached - change the sharing level first';
    END IF;
END$$

CREATE TRIGGER trg_document_au AFTER UPDATE ON student_document FOR EACH ROW
BEGIN
    IF NEW.sharing <> OLD.sharing THEN
        INSERT INTO audit_log (table_name, record_id, action_type, db_user, details)
        VALUES ('student_document', NEW.document_id, 'SHARING_CHANGE',
                COALESCE(@app_actor, CURRENT_USER()),
                JSON_OBJECT('student_id', NEW.student_id, 'old', OLD.sharing, 'new', NEW.sharing));
    END IF;
END$$

-- ===== course registration ===========================================

CREATE TRIGGER trg_creg_bi BEFORE INSERT ON course_registration FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_enrolled_programme INT UNSIGNED;
    DECLARE v_course_programme INT UNSIGNED;
    DECLARE v_capacity SMALLINT UNSIGNED;
    DECLARE v_taken INT;

    SELECT a.status, a.programme_id INTO v_status, v_enrolled_programme
      FROM enrolment e
      JOIN application a ON a.application_id = e.application_id
     WHERE e.enrolment_id = NEW.enrolment_id;

    SELECT programme_id, capacity INTO v_course_programme, v_capacity
      FROM course
     WHERE course_id = NEW.course_id;

    IF v_status IS NULL OR v_status <> 'enrolled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only enrolled students can register for courses';
    END IF;
    IF v_enrolled_programme <> v_course_programme THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The course does not belong to the enrolled programme';
    END IF;

    SELECT COUNT(*) INTO v_taken
      FROM course_registration
     WHERE course_id = NEW.course_id
       AND session_id = NEW.session_id
       AND status = 'registered';
    IF v_taken >= v_capacity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Course is full';
    END IF;
END$$

-- ===== invoices and payments =========================================

CREATE TRIGGER trg_invoice_bi BEFORE INSERT ON fee_invoice FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);

    SELECT status INTO v_status FROM application WHERE application_id = NEW.application_id;
    IF v_status IN ('rejected','declined','withdrawn') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoices cannot be issued for closed applications';
    END IF;
    IF NEW.invoice_type IN ('tuition_deposit','tuition') AND v_status NOT IN ('accepted','enrolled') THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Tuition invoices require an accepted or enrolled application';
    END IF;
END$$

CREATE TRIGGER trg_invoice_ai AFTER INSERT ON fee_invoice FOR EACH ROW
BEGIN
    INSERT INTO notification (user_id, category, title, message)
    SELECT a.student_id, 'payment', 'New invoice issued',
           CONCAT('Invoice #', NEW.invoice_id, ' for ', NEW.amount, ' ', NEW.currency,
                  ' is due on ', NEW.due_date, '.')
      FROM application a
     WHERE a.application_id = NEW.application_id;
END$$

CREATE TRIGGER trg_payment_bi BEFORE INSERT ON payment FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2);

    -- The locking read serialises concurrent payments on the same invoice
    SELECT status, amount INTO v_status, v_amount
      FROM fee_invoice
     WHERE invoice_id = NEW.invoice_id
       FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoice not found';
    ELSEIF v_status IN ('paid','cancelled') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invoice is already settled or cancelled';
    END IF;

    SELECT COALESCE(SUM(amount), 0) INTO v_paid FROM payment WHERE invoice_id = NEW.invoice_id;
    IF v_paid + NEW.amount > v_amount THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment exceeds the outstanding balance';
    END IF;
END$$

CREATE TRIGGER trg_payment_ai AFTER INSERT ON payment FOR EACH ROW
BEGIN
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2);

    SELECT amount INTO v_amount FROM fee_invoice WHERE invoice_id = NEW.invoice_id;
    SELECT SUM(amount) INTO v_paid FROM payment WHERE invoice_id = NEW.invoice_id;

    UPDATE fee_invoice
       SET status = IF(v_paid >= v_amount, 'paid', 'part_paid')
     WHERE invoice_id = NEW.invoice_id;

    INSERT INTO notification (user_id, category, title, message)
    SELECT a.student_id, 'payment', 'Payment received',
           CONCAT('Payment ', NEW.reference, ' of ', NEW.amount, ' was applied to invoice #', NEW.invoice_id, '.')
      FROM fee_invoice i
      JOIN application a ON a.application_id = i.application_id
     WHERE i.invoice_id = NEW.invoice_id;
END$$

-- ===== scholarships ==================================================

CREATE TRIGGER trg_sa_bi BEFORE INSERT ON scholarship_application FOR EACH ROW
BEGIN
    DECLARE v_app_institution INT UNSIGNED;
    DECLARE v_sch_institution INT UNSIGNED;
    DECLARE v_status VARCHAR(20);

    SELECT p.institution_id, a.status INTO v_app_institution, v_status
      FROM application a
      JOIN programme p ON p.programme_id = a.programme_id
     WHERE a.application_id = NEW.application_id;
    SELECT institution_id INTO v_sch_institution
      FROM scholarship
     WHERE scholarship_id = NEW.scholarship_id;

    IF v_app_institution <> v_sch_institution THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'The scholarship and the application belong to different institutions';
    END IF;
    IF v_status IN ('draft','rejected','declined','withdrawn') THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Scholarships require a submitted, offered, accepted or enrolled application';
    END IF;
    IF NEW.status <> 'applied' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new scholarship application must start as applied';
    END IF;
END$$

CREATE TRIGGER trg_sa_bu BEFORE UPDATE ON scholarship_application FOR EACH ROW
BEGIN
    DECLARE v_seats SMALLINT UNSIGNED;
    DECLARE v_awarded INT;
    DECLARE v_msg VARCHAR(128);

    IF NEW.status <> OLD.status THEN
        IF NOT ((OLD.status = 'applied' AND NEW.status IN ('awarded','declined'))
             OR (OLD.status = 'awarded' AND NEW.status = 'revoked')) THEN
            SET v_msg = CONCAT('Invalid scholarship decision: ', OLD.status, ' -> ', NEW.status);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;

        IF NEW.status = 'awarded' THEN
            SELECT seats INTO v_seats FROM scholarship WHERE scholarship_id = OLD.scholarship_id;
            SELECT COUNT(*) INTO v_awarded
              FROM scholarship_application
             WHERE scholarship_id = OLD.scholarship_id
               AND status = 'awarded';
            IF v_awarded >= v_seats THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No scholarship awards left';
            END IF;
        END IF;
        SET NEW.decided_at = NOW();
    END IF;
END$$

CREATE TRIGGER trg_sa_au AFTER UPDATE ON scholarship_application FOR EACH ROW
BEGIN
    IF NEW.status <> OLD.status THEN
        INSERT INTO audit_log (table_name, record_id, action_type, db_user, details)
        VALUES ('scholarship_application', NEW.sa_id, 'DECISION',
                COALESCE(@app_actor, CURRENT_USER()),
                JSON_OBJECT('scholarship_id', NEW.scholarship_id, 'old', OLD.status, 'new', NEW.status));

        INSERT INTO notification (user_id, category, title, message)
        SELECT a.student_id, 'scholarship', 'Scholarship decision',
               CONCAT('Your scholarship application #', NEW.sa_id, ' is now ', NEW.status, '.')
          FROM application a
         WHERE a.application_id = NEW.application_id;
    END IF;
END$$

-- ===== exams =========================================================

CREATE TRIGGER trg_answer_bi BEFORE INSERT ON attempt_answer FOR EACH ROW
BEGIN
    DECLARE v_attempt_exam INT UNSIGNED;
    DECLARE v_question_exam INT UNSIGNED;

    SELECT exam_id INTO v_attempt_exam FROM exam_attempt WHERE attempt_id = NEW.attempt_id;
    SELECT exam_id INTO v_question_exam FROM exam_question WHERE question_id = NEW.question_id;

    IF v_attempt_exam IS NULL OR v_question_exam IS NULL OR v_attempt_exam <> v_question_exam THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The question does not belong to the exam of this attempt';
    END IF;
END$$

CREATE TRIGGER trg_attempt_au AFTER UPDATE ON exam_attempt FOR EACH ROW
BEGIN
    IF OLD.status = 'in_progress' AND NEW.status IN ('graded','expired') THEN
        INSERT INTO notification (user_id, category, title, message)
        VALUES (NEW.student_id, 'exam', 'Exam result available',
                CONCAT('Your attempt #', NEW.attempt_id, ' was ', NEW.status,
                       ' with a score of ', NEW.score, '%.'));
    END IF;
END$$

-- ===== community and rewards =========================================

CREATE TRIGGER trg_post_bi BEFORE INSERT ON post FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT approval_status INTO v_status FROM institution WHERE institution_id = NEW.institution_id;
    IF v_status <> 'approved' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only approved institutions can publish posts';
    END IF;
END$$

CREATE TRIGGER trg_like_bi BEFORE INSERT ON post_like FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(20);
    DECLARE v_status VARCHAR(20);
    DECLARE v_audience VARCHAR(20);

    SELECT r.role_name, u.status INTO v_role, v_status
      FROM app_user u
      JOIN role r ON r.role_id = u.role_id
     WHERE u.user_id = NEW.user_id;
    IF v_role IS NULL OR v_role NOT IN ('student','institution') OR v_status <> 'active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only active students and approved institutions can like posts';
    END IF;

    SELECT audience INTO v_audience FROM post WHERE post_id = NEW.post_id;
    IF v_audience = 'private' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Private posts cannot be liked';
    END IF;
END$$

CREATE TRIGGER trg_like_ai AFTER INSERT ON post_like FOR EACH ROW
BEGIN
    UPDATE post SET like_count = like_count + 1 WHERE post_id = NEW.post_id;
END$$

CREATE TRIGGER trg_like_ad AFTER DELETE ON post_like FOR EACH ROW
BEGIN
    UPDATE post SET like_count = like_count - 1 WHERE post_id = OLD.post_id AND like_count > 0;
END$$

CREATE TRIGGER trg_coin_bi BEFORE INSERT ON coin_transaction FOR EACH ROW
BEGIN
    DECLARE v_balance INT;

    -- The locking read stops concurrent spends from overdrawing the balance
    SELECT coin_balance INTO v_balance
      FROM student
     WHERE student_id = NEW.student_id
       FOR UPDATE;

    IF v_balance + NEW.amount < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient coin balance';
    END IF;
END$$

CREATE TRIGGER trg_coin_ai AFTER INSERT ON coin_transaction FOR EACH ROW
BEGIN
    UPDATE student SET coin_balance = coin_balance + NEW.amount WHERE student_id = NEW.student_id;
END$$

-- ===== audit =========================================================

CREATE TRIGGER trg_institution_au AFTER UPDATE ON institution FOR EACH ROW
BEGIN
    IF NEW.approval_status <> OLD.approval_status THEN
        INSERT INTO audit_log (table_name, record_id, action_type, db_user, details)
        VALUES ('institution', NEW.institution_id, 'APPROVAL_CHANGE', CURRENT_USER(),
                JSON_OBJECT('old', OLD.approval_status, 'new', NEW.approval_status, 'by_user', NEW.approved_by));
    END IF;
END$$

CREATE TRIGGER trg_app_user_au AFTER UPDATE ON app_user FOR EACH ROW
BEGIN
    IF NEW.status <> OLD.status THEN
        INSERT INTO audit_log (table_name, record_id, action_type, db_user, details)
        VALUES ('app_user', NEW.user_id, 'STATUS_CHANGE', CURRENT_USER(),
                JSON_OBJECT('old', OLD.status, 'new', NEW.status));
    END IF;
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- SECTION 13: SCHEDULED EVENTS
-- Require the event scheduler: SET GLOBAL event_scheduler = ON;
-- ---------------------------------------------------------------------

DELIMITER $$

CREATE EVENT ev_expire_exam_attempts
    ON SCHEDULE EVERY 5 MINUTE
    COMMENT 'Auto-submits attempts whose time limit has passed'
DO
BEGIN
    CALL sp_expire_attempts();
END$$

CREATE EVENT ev_close_past_deadline_programmes
    ON SCHEDULE EVERY 1 DAY STARTS (CURRENT_TIMESTAMP + INTERVAL 1 HOUR)
    COMMENT 'Closes programmes whose application deadline has passed'
DO
BEGIN
    UPDATE programme SET is_open = 0 WHERE is_open = 1 AND application_deadline < CURDATE();
    UPDATE scholarship SET is_open = 0 WHERE is_open = 1 AND application_deadline < CURDATE();
END$$

CREATE EVENT ev_mark_overdue_invoices
    ON SCHEDULE EVERY 1 DAY STARTS (CURRENT_TIMESTAMP + INTERVAL 2 HOUR)
    COMMENT 'Flags unpaid invoices past their due date and notifies the student'
DO
BEGIN
    INSERT INTO notification (user_id, category, title, message)
    SELECT a.student_id, 'payment', 'Invoice overdue',
           CONCAT('Invoice #', i.invoice_id, ' was due on ', i.due_date, ' and is now overdue.')
      FROM fee_invoice i
      JOIN application a ON a.application_id = i.application_id
     WHERE i.status IN ('issued','part_paid')
       AND i.due_date < CURDATE();

    UPDATE fee_invoice
       SET status = 'overdue'
     WHERE status IN ('issued','part_paid')
       AND due_date < CURDATE();
END$$

CREATE EVENT ev_purge_notifications
    ON SCHEDULE EVERY 1 WEEK STARTS (CURRENT_TIMESTAMP + INTERVAL 3 HOUR)
    COMMENT 'Deletes read notifications older than 90 days'
DO
BEGIN
    DELETE FROM notification
     WHERE is_read = 1
       AND created_at < DATE_SUB(NOW(), INTERVAL 90 DAY);
END$$

CREATE EVENT ev_purge_verification_tokens
    ON SCHEDULE EVERY 1 DAY STARTS (CURRENT_TIMESTAMP + INTERVAL 4 HOUR)
    COMMENT 'Deletes verification tokens expired for more than 7 days'
DO
BEGIN
    DELETE FROM email_verification
     WHERE expires_at < DATE_SUB(NOW(), INTERVAL 7 DAY);
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- SECTION 27: SECURITY - ROLES, ACCOUNTS AND LEAST-PRIVILEGE GRANTS
-- MySQL has no row-level security, so row isolation is enforced by routing
-- operations through stored procedures that take the caller's identity.
-- Replace the demonstration passwords before any real deployment.
-- ---------------------------------------------------------------------

CREATE ROLE IF NOT EXISTS 'enrolment_admin_role',
                          'enrolment_institution_role',
                          'enrolment_student_role',
                          'enrolment_guest_role',
                          'enrolment_finance_role';

GRANT ALL PRIVILEGES ON student_enrolment_db.* TO 'enrolment_admin_role';

GRANT SELECT ON student_enrolment_db.v_programme_catalog          TO 'enrolment_institution_role', 'enrolment_student_role', 'enrolment_guest_role';
GRANT SELECT ON student_enrolment_db.v_programme_requirements     TO 'enrolment_institution_role', 'enrolment_student_role', 'enrolment_guest_role';
GRANT SELECT ON student_enrolment_db.v_public_posts               TO 'enrolment_institution_role', 'enrolment_student_role', 'enrolment_guest_role';
GRANT SELECT ON student_enrolment_db.v_programme_seat_availability TO 'enrolment_institution_role', 'enrolment_student_role', 'enrolment_guest_role';
GRANT SELECT ON student_enrolment_db.v_scholarship_overview       TO 'enrolment_institution_role', 'enrolment_student_role', 'enrolment_guest_role';
GRANT SELECT ON student_enrolment_db.v_coin_leaderboard           TO 'enrolment_student_role';
GRANT SELECT ON student_enrolment_db.v_institution_dashboard      TO 'enrolment_institution_role';
GRANT SELECT ON student_enrolment_db.v_exam_results               TO 'enrolment_institution_role';
GRANT SELECT ON student_enrolment_db.v_course_roster             TO 'enrolment_institution_role';
GRANT SELECT ON student_enrolment_db.v_enrolment_summary          TO 'enrolment_institution_role';
GRANT SELECT ON student_enrolment_db.v_invoice_status             TO 'enrolment_finance_role';
GRANT SELECT ON student_enrolment_db.v_student_finance            TO 'enrolment_finance_role';

GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_register_guest              TO 'enrolment_guest_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_register_student            TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_register_institution        TO 'enrolment_institution_role';

GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_authenticate                TO 'enrolment_guest_role', 'enrolment_student_role', 'enrolment_institution_role', 'enrolment_finance_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_issue_verification_token    TO 'enrolment_guest_role', 'enrolment_student_role', 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_confirm_email               TO 'enrolment_guest_role', 'enrolment_student_role', 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_change_password             TO 'enrolment_student_role', 'enrolment_institution_role', 'enrolment_finance_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_mark_notifications_read     TO 'enrolment_student_role', 'enrolment_institution_role';

GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_add_qualification           TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_submit_application          TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_withdraw_application         TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_student_eligible_programmes TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_apply_scholarship           TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_register_course             TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_drop_course                 TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_start_attempt               TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_save_answer                 TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_submit_attempt              TO 'enrolment_student_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_deactivate_account          TO 'enrolment_student_role';

GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_institution_applications    TO 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_programme_match             TO 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_update_application_status   TO 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_assign_exam                 TO 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_enrol_student               TO 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_decide_scholarship          TO 'enrolment_institution_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_enrolment_statistics        TO 'enrolment_institution_role';

GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_issue_invoice               TO 'enrolment_finance_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_record_payment              TO 'enrolment_finance_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_cancel_invoice              TO 'enrolment_finance_role';
GRANT EXECUTE ON PROCEDURE student_enrolment_db.sp_revenue_report              TO 'enrolment_finance_role';

CREATE USER IF NOT EXISTS 'enrol_admin'@'localhost'           IDENTIFIED BY 'Admin#Enrol2026';
CREATE USER IF NOT EXISTS 'enrol_student_app'@'localhost'     IDENTIFIED BY 'Student#Enrol2026';
CREATE USER IF NOT EXISTS 'enrol_institution_app'@'localhost' IDENTIFIED BY 'Inst#Enrol2026';
CREATE USER IF NOT EXISTS 'enrol_guest_app'@'localhost'       IDENTIFIED BY 'Guest#Enrol2026';
CREATE USER IF NOT EXISTS 'enrol_finance_app'@'localhost'     IDENTIFIED BY 'Finance#Enrol2026';

GRANT 'enrolment_admin_role'       TO 'enrol_admin'@'localhost';
GRANT 'enrolment_student_role'     TO 'enrol_student_app'@'localhost';
GRANT 'enrolment_institution_role' TO 'enrol_institution_app'@'localhost';
GRANT 'enrolment_guest_role'       TO 'enrol_guest_app'@'localhost';
GRANT 'enrolment_finance_role'     TO 'enrol_finance_app'@'localhost';

SET DEFAULT ROLE ALL TO 'enrol_admin'@'localhost',
                        'enrol_student_app'@'localhost',
                        'enrol_institution_app'@'localhost',
                        'enrol_guest_app'@'localhost',
                        'enrol_finance_app'@'localhost';

-- ---------------------------------------------------------------------
-- SECTION 14: REFERENCE DATA
-- ---------------------------------------------------------------------

INSERT INTO role (role_name, description) VALUES
    ('admin', 'Platform administrator who approves institutions'),
    ('student', 'Applicant who records qualifications and applies to programmes'),
    ('institution', 'University account that publishes programmes and reviews applications'),
    ('guest', 'Visitor who explores institutions and requirements');

INSERT INTO country (iso_code, country_name, region) VALUES
    ('IE', 'Ireland', 'Europe'),
    ('GB', 'United Kingdom', 'Europe'),
    ('CA', 'Canada', 'North America'),
    ('CN', 'China', 'Asia'),
    ('US', 'United States', 'North America'),
    ('GH', 'Ghana', 'Africa'),
    ('NG', 'Nigeria', 'Africa'),
    ('KE', 'Kenya', 'Africa'),
    ('AU', 'Australia', 'Oceania'),
    ('DE', 'Germany', 'Europe'),
    ('FR', 'France', 'Europe'),
    ('JP', 'Japan', 'Asia'),
    ('ZA', 'South Africa', 'Africa'),
    ('IN', 'India', 'Asia'),
    ('NL', 'Netherlands', 'Europe'),
    ('IT', 'Italy', 'Europe'),
    ('ES', 'Spain', 'Europe'),
    ('PT', 'Portugal', 'Europe'),
    ('SE', 'Sweden', 'Europe'),
    ('NO', 'Norway', 'Europe'),
    ('DK', 'Denmark', 'Europe'),
    ('FI', 'Finland', 'Europe'),
    ('CH', 'Switzerland', 'Europe'),
    ('AT', 'Austria', 'Europe'),
    ('BE', 'Belgium', 'Europe'),
    ('PL', 'Poland', 'Europe'),
    ('TR', 'Turkey', 'Asia'),
    ('EG', 'Egypt', 'Africa'),
    ('MA', 'Morocco', 'Africa'),
    ('TZ', 'Tanzania', 'Africa'),
    ('UG', 'Uganda', 'Africa'),
    ('RW', 'Rwanda', 'Africa'),
    ('ET', 'Ethiopia', 'Africa'),
    ('SN', 'Senegal', 'Africa'),
    ('BR', 'Brazil', 'South America'),
    ('MX', 'Mexico', 'North America'),
    ('AR', 'Argentina', 'South America'),
    ('CL', 'Chile', 'South America'),
    ('CO', 'Colombia', 'South America'),
    ('SG', 'Singapore', 'Asia'),
    ('MY', 'Malaysia', 'Asia'),
    ('KR', 'South Korea', 'Asia'),
    ('PK', 'Pakistan', 'Asia'),
    ('BD', 'Bangladesh', 'Asia'),
    ('NZ', 'New Zealand', 'Oceania');

INSERT INTO education_level (level_name, rank_order) VALUES
    ('High School', 1),
    ('Diploma', 2),
    ('Bachelor''s Degree', 3),
    ('Master''s Degree', 4),
    ('Doctorate', 5);

INSERT INTO field_of_study (field_name) VALUES
    ('Computer Science'),
    ('Engineering'),
    ('Business & Economics'),
    ('Medicine & Health'),
    ('Law'),
    ('Arts & Humanities'),
    ('Natural Sciences'),
    ('Social Sciences'),
    ('Education'),
    ('Environmental & Atmospheric Science'),
    ('Mathematics & Statistics'),
    ('Agriculture & Food Science'),
    ('Architecture & Design'),
    ('Psychology'),
    ('Communication & Media');

INSERT INTO qualification_type (qual_name, max_score, description) VALUES
    ('High School Average (%)', 100.00, 'Overall final-year average as a percentage'),
    ('A-Level Points (best 3, UCAS)', 168.00, 'A* = 56, A = 48, B = 40, C = 32 per subject'),
    ('IB Diploma Total', 45.00, 'International Baccalaureate total points'),
    ('IELTS Overall Band', 9.00, 'English proficiency'),
    ('TOEFL iBT Total', 120.00, 'English proficiency'),
    ('Bachelor GPA (4.0 scale)', 4.00, 'Undergraduate cumulative GPA'),
    ('Mathematics Grade (%)', 100.00, 'Final school mathematics result'),
    ('HSK Total Score', 300.00, 'Chinese proficiency test'),
    ('SAT Total', 1600.00, 'Standardised admissions test'),
    ('Portfolio Score (%)', 100.00, 'Assessment of an applicant portfolio');

INSERT INTO document_type (type_name) VALUES
    ('Academic Transcript'),
    ('Passport'),
    ('Curriculum Vitae'),
    ('Recommendation Letter'),
    ('Personal Statement'),
    ('Certificate'),
    ('Birth Certificate'),
    ('Financial Statement');

CALL sp_create_academic_session('2026/2027', '2026-09-01', '2027-06-30', @ses_prev);
CALL sp_create_academic_session('2027/2028', '2027-09-01', '2028-06-30', @ses_cur);
CALL sp_create_academic_session('2028/2029', '2028-09-01', '2029-06-30', @ses_next);
CALL sp_set_current_session(@ses_cur);


-- ---------------------------------------------------------------------
-- SECTION 15: ADMINISTRATOR AND INSTITUTIONS
-- ---------------------------------------------------------------------

INSERT INTO app_user (email, password_hash, role_id, status, email_verified)
VALUES ('admin@enrolment.example', SHA2('Admin@2026', 256),
        (SELECT role_id FROM role WHERE role_name = 'admin'), 'active', 1);
SET @admin = LAST_INSERT_ID();

CALL sp_register_institution('admissions@tcd.example', SHA2('Inst@TCD', 256), 'Trinity College Dublin', 1, 'Dublin', 'https://www.tcd.ie', 'public', @i_tcd);
CALL sp_register_institution('admissions@setu.example', SHA2('Inst@SETU', 256), 'South East Technological University (SETU)', 1, 'Waterford', 'https://www.setu.ie', 'public', @i_setu);
CALL sp_register_institution('admissions@ox.example', SHA2('Inst@OX', 256), 'University of Oxford', 2, 'Oxford', 'https://www.ox.ac.uk', 'public', @i_ox);
CALL sp_register_institution('admissions@utoronto.example', SHA2('Inst@UT', 256), 'University of Toronto', 3, 'Toronto', 'https://www.utoronto.ca', 'public', @i_ut);
CALL sp_register_institution('admissions@nuist.example', SHA2('Inst@NUIST', 256), 'Nanjing University of Information Science and Technology', 4, 'Nanjing', 'https://www.nuist.edu.cn', 'public', @i_nuist);
CALL sp_register_institution('admissions@ug.example', SHA2('Inst@UG', 256), 'University of Ghana', 6, 'Accra', 'https://www.ug.edu.gh', 'public', @i_ug);
CALL sp_register_institution('admissions@uct.example', SHA2('Inst@UCT', 256), 'University of Cape Town', 13, 'Cape Town', 'https://www.uct.ac.za', 'public', @i_uct);
CALL sp_register_institution('admissions@tum.example', SHA2('Inst@TUM', 256), 'Technical University of Munich', 10, 'Munich', 'https://www.tum.de', 'public', @i_tum);
CALL sp_register_institution('admissions@unimelb.example', SHA2('Inst@UM', 256), 'University of Melbourne', 9, 'Melbourne', 'https://www.unimelb.edu.au', 'public', @i_um);
CALL sp_register_institution('info@lakeview.example', SHA2('Inst@LV', 256), 'Lakeview Institute of Technology', 5, 'Austin', 'https://lakeview.example', 'private', @i_lake);

CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_tcd));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_setu));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_ox));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_ut));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_nuist));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_ug));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_uct));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_tum));
CALL sp_verify_email((SELECT user_id FROM institution WHERE institution_id = @i_um));

CALL sp_approve_institution(@i_tcd, @admin, 'approved');
CALL sp_approve_institution(@i_setu, @admin, 'approved');
CALL sp_approve_institution(@i_ox, @admin, 'approved');
CALL sp_approve_institution(@i_ut, @admin, 'approved');
CALL sp_approve_institution(@i_nuist, @admin, 'approved');
CALL sp_approve_institution(@i_ug, @admin, 'approved');
CALL sp_approve_institution(@i_uct, @admin, 'approved');
CALL sp_approve_institution(@i_tum, @admin, 'approved');
CALL sp_approve_institution(@i_um, @admin, 'approved');

INSERT INTO institution (institution_name, country_id, city, website_url, email_domain, institution_type, approval_status) VALUES
    ('University of Nairobi', 8, 'Nairobi', 'https://www.uonbi.ac.ke', 'uonbi.ac.ke', 'public', 'listed'),
    ('Indian Institute of Technology Bombay', 14, 'Mumbai', 'https://www.iitb.ac.in', 'iitb.ac.in', 'public', 'listed'),
    ('University of Lagos', 7, 'Lagos', 'https://unilag.edu.ng', 'unilag.edu.ng', 'public', 'listed'),
    ('Makerere University', 31, 'Kampala', 'https://www.mak.ac.ug', 'mak.ac.ug', 'public', 'listed'),
    ('University of Dar es Salaam', 30, 'Dar es Salaam', 'https://www.udsm.ac.tz', 'udsm.ac.tz', 'public', 'listed'),
    ('Cairo University', 28, 'Giza', 'https://cu.edu.eg', 'cu.edu.eg', 'public', 'listed'),
    ('Mohammed V University', 29, 'Rabat', 'https://www.um5.ac.ma', 'um5.ac.ma', 'public', 'listed'),
    ('University of Rwanda', 32, 'Kigali', 'https://www.ur.ac.rw', 'ur.ac.rw', 'public', 'listed'),
    ('Addis Ababa University', 33, 'Addis Ababa', 'https://www.aau.edu.et', 'aau.edu.et', 'public', 'listed'),
    ('Cheikh Anta Diop University', 34, 'Dakar', 'https://www.ucad.sn', 'ucad.sn', 'public', 'listed'),
    ('University of Sao Paulo', 35, 'Sao Paulo', 'https://www5.usp.br', 'usp.br', 'public', 'listed'),
    ('National Autonomous University of Mexico', 36, 'Mexico City', 'https://www.unam.mx', 'unam.mx', 'public', 'listed'),
    ('University of Buenos Aires', 37, 'Buenos Aires', 'https://www.uba.ar', 'uba.ar', 'public', 'listed'),
    ('University of Chile', 38, 'Santiago', 'https://www.uchile.cl', 'uchile.cl', 'public', 'listed'),
    ('National University of Colombia', 39, 'Bogota', 'https://unal.edu.co', 'unal.edu.co', 'public', 'listed'),
    ('National University of Singapore', 40, 'Singapore', 'https://www.nus.edu.sg', 'nus.edu.sg', 'public', 'listed'),
    ('University of Malaya', 41, 'Kuala Lumpur', 'https://www.um.edu.my', 'um.edu.my', 'public', 'listed'),
    ('Seoul National University', 42, 'Seoul', 'https://www.snu.ac.kr', 'snu.ac.kr', 'public', 'listed'),
    ('University of Tokyo', 12, 'Tokyo', 'https://www.u-tokyo.ac.jp', 'u-tokyo.ac.jp', 'public', 'listed'),
    ('Kyoto University', 12, 'Kyoto', 'https://www.kyoto-u.ac.jp', 'kyoto-u.ac.jp', 'public', 'listed'),
    ('Peking University', 4, 'Beijing', 'https://english.pku.edu.cn', 'pku.edu.cn', 'public', 'listed'),
    ('Tsinghua University', 4, 'Beijing', 'https://www.tsinghua.edu.cn', 'tsinghua.edu.cn', 'public', 'listed'),
    ('University of Edinburgh', 2, 'Edinburgh', 'https://www.ed.ac.uk', 'ed.ac.uk', 'public', 'listed'),
    ('Imperial College London', 2, 'London', 'https://www.imperial.ac.uk', 'imperial.ac.uk', 'public', 'listed'),
    ('McGill University', 3, 'Montreal', 'https://www.mcgill.ca', 'mcgill.ca', 'public', 'listed'),
    ('University of British Columbia', 3, 'Vancouver', 'https://www.ubc.ca', 'ubc.ca', 'public', 'listed'),
    ('ETH Zurich', 23, 'Zurich', 'https://ethz.ch', 'ethz.ch', 'public', 'listed'),
    ('University of Vienna', 24, 'Vienna', 'https://www.univie.ac.at', 'univie.ac.at', 'public', 'listed'),
    ('KU Leuven', 25, 'Leuven', 'https://www.kuleuven.be', 'kuleuven.be', 'public', 'listed'),
    ('Utrecht University', 15, 'Utrecht', 'https://www.uu.nl', 'uu.nl', 'public', 'listed'),
    ('Lund University', 19, 'Lund', 'https://www.lunduniversity.lu.se', 'lu.se', 'public', 'listed'),
    ('University of Auckland', 45, 'Auckland', 'https://www.auckland.ac.nz', 'auckland.ac.nz', 'public', 'listed');


-- ---------------------------------------------------------------------
-- SECTION 16: FACULTIES AND DEPARTMENTS
-- ---------------------------------------------------------------------

INSERT INTO faculty (institution_id, faculty_name)
SELECT i.institution_id, f.faculty_name
FROM institution i
CROSS JOIN (
    SELECT 'Faculty of Science and Technology' AS faculty_name
    UNION ALL
    SELECT 'Faculty of Business and Law' AS faculty_name
    UNION ALL
    SELECT 'Faculty of Health and Medicine' AS faculty_name
    UNION ALL
    SELECT 'Faculty of Arts and Social Sciences' AS faculty_name
) f
WHERE i.approval_status = 'approved';

INSERT INTO department (faculty_id, department_name)
SELECT faculty_id, d.department_name
FROM faculty
CROSS JOIN (
    SELECT 'Department of Computer Science' AS department_name
    UNION ALL
    SELECT 'Department of Engineering' AS department_name
    UNION ALL
    SELECT 'Department of Natural Sciences' AS department_name
    UNION ALL
    SELECT 'Department of Environmental & Atmospheric Science' AS department_name
    UNION ALL
    SELECT 'Department of Mathematics & Statistics' AS department_name
    UNION ALL
    SELECT 'Department of Agriculture & Food Science' AS department_name
    UNION ALL
    SELECT 'Department of Architecture & Design' AS department_name
) d
WHERE faculty_name = 'Faculty of Science and Technology';

INSERT INTO department (faculty_id, department_name)
SELECT faculty_id, d.department_name
FROM faculty
CROSS JOIN (
    SELECT 'Department of Business & Economics' AS department_name
    UNION ALL
    SELECT 'Department of Law' AS department_name
) d
WHERE faculty_name = 'Faculty of Business and Law';

INSERT INTO department (faculty_id, department_name)
SELECT faculty_id, d.department_name
FROM faculty
CROSS JOIN (
    SELECT 'Department of Medicine & Health' AS department_name
    UNION ALL
    SELECT 'Department of Psychology' AS department_name
) d
WHERE faculty_name = 'Faculty of Health and Medicine';

INSERT INTO department (faculty_id, department_name)
SELECT faculty_id, d.department_name
FROM faculty
CROSS JOIN (
    SELECT 'Department of Arts & Humanities' AS department_name
    UNION ALL
    SELECT 'Department of Social Sciences' AS department_name
    UNION ALL
    SELECT 'Department of Education' AS department_name
    UNION ALL
    SELECT 'Department of Communication & Media' AS department_name
) d
WHERE faculty_name = 'Faculty of Arts and Social Sciences';


-- ---------------------------------------------------------------------
-- SECTION 17: PROGRAMMES, REQUIREMENTS AND COURSES
-- Programme identifiers 1 to 42 follow the order of the rows below.
-- ---------------------------------------------------------------------

INSERT INTO programme (institution_id, programme_name, level_id, field_id, duration_years, tuition_fee, currency, intake_month, seats, application_deadline, description) VALUES
    (@i_tcd, 'BSc Computer Science', 3, 1, 4.0, 21000, 'EUR', 9, 120, DATE_ADD(CURDATE(), INTERVAL 150 DAY), 'Four-year honours degree in computing'),
    (@i_tcd, 'MSc Data Science', 4, 1, 1.0, 24000, 'EUR', 9, 40, DATE_ADD(CURDATE(), INTERVAL 120 DAY), 'Taught masters in data analytics'),
    (@i_tcd, 'LLB Law', 3, 5, 4.0, 22000, 'EUR', 9, 60, DATE_ADD(CURDATE(), INTERVAL 150 DAY), 'Undergraduate law degree'),
    (@i_setu, 'BSc Software Systems Development', 3, 1, 4.0, 13500, 'EUR', 9, 80, DATE_ADD(CURDATE(), INTERVAL 200 DAY), 'Applied software engineering'),
    (@i_setu, 'BEng Mechanical Engineering', 3, 2, 4.0, 13500, 'EUR', 9, 60, DATE_ADD(CURDATE(), INTERVAL 200 DAY), 'Mechanical design and manufacturing'),
    (@i_setu, 'Higher Diploma in Business', 2, 3, 2.0, 9000, 'EUR', 9, 50, DATE_ADD(CURDATE(), INTERVAL 200 DAY), 'Two-year business diploma'),
    (@i_ox, 'BA Computer Science', 3, 1, 3.0, 38000, 'GBP', 10, 30, DATE_ADD(CURDATE(), INTERVAL 90 DAY), 'Highly selective undergraduate course'),
    (@i_ox, 'MSc Advanced Computer Science', 4, 1, 1.0, 36000, 'GBP', 10, 35, DATE_ADD(CURDATE(), INTERVAL 90 DAY), 'One-year research-led masters'),
    (@i_ox, 'BA Economics and Management', 3, 3, 3.0, 38000, 'GBP', 10, 40, DATE_ADD(CURDATE(), INTERVAL 90 DAY), 'Joint economics and business degree'),
    (@i_ut, 'BSc Computer Science', 3, 1, 4.0, 60000, 'CAD', 9, 150, DATE_ADD(CURDATE(), INTERVAL 100 DAY), 'Faculty of Arts and Science'),
    (@i_ut, 'BASc Engineering Science', 3, 2, 4.0, 62000, 'CAD', 9, 100, DATE_ADD(CURDATE(), INTERVAL 100 DAY), 'Broad, mathematics-intensive engineering'),
    (@i_ut, 'MEng Electrical and Computer Engineering', 4, 2, 1.5, 58000, 'CAD', 9, 60, DATE_ADD(CURDATE(), INTERVAL 100 DAY), 'Professional masters'),
    (@i_nuist, 'BEng Atmospheric Science', 3, 10, 4.0, 24000, 'CNY', 9, 40, DATE_ADD(CURDATE(), INTERVAL 160 DAY), 'Meteorology and climate, taught in English'),
    (@i_nuist, 'BEng Computer Science and Technology', 3, 1, 4.0, 26000, 'CNY', 9, 60, DATE_ADD(CURDATE(), INTERVAL 160 DAY), 'International programme taught in English'),
    (@i_nuist, 'MSc Software Engineering', 4, 1, 2.5, 30000, 'CNY', 9, 30, DATE_ADD(CURDATE(), INTERVAL 160 DAY), 'Graduate software engineering'),
    (@i_ug, 'BSc Computer Science', 3, 1, 4.0, 4500, 'USD', 8, 100, DATE_ADD(CURDATE(), INTERVAL 130 DAY), 'Undergraduate computing'),
    (@i_ug, 'MBChB Medicine', 3, 4, 6.0, 9000, 'USD', 8, 40, DATE_ADD(CURDATE(), INTERVAL 130 DAY), 'Medical degree'),
    (@i_ug, 'LLB Law', 3, 5, 4.0, 5200, 'USD', 8, 50, DATE_ADD(CURDATE(), INTERVAL 130 DAY), 'Undergraduate law degree'),
    (@i_tcd, 'BSc Business and Economics', 3, 3, 4.0, 20000, 'EUR', 9, 90, DATE_ADD(CURDATE(), INTERVAL 150 DAY), 'Business, economics and finance'),
    (@i_tcd, 'MSc Environmental Science', 4, 10, 1.0, 23000, 'EUR', 9, 25, DATE_ADD(CURDATE(), INTERVAL 120 DAY), 'Climate and environmental systems'),
    (@i_setu, 'BSc Nursing', 3, 4, 4.0, 12000, 'EUR', 9, 70, DATE_ADD(CURDATE(), INTERVAL 200 DAY), 'Registered general nursing'),
    (@i_setu, 'BSc Mathematics and Statistics', 3, 11, 4.0, 13000, 'EUR', 9, 40, DATE_ADD(CURDATE(), INTERVAL 200 DAY), 'Applied mathematics and data analysis'),
    (@i_ox, 'BA Law', 3, 5, 3.0, 38000, 'GBP', 10, 35, DATE_ADD(CURDATE(), INTERVAL 90 DAY), 'Jurisprudence'),
    (@i_ox, 'MSc Mathematical Modelling', 4, 11, 1.0, 36000, 'GBP', 10, 25, DATE_ADD(CURDATE(), INTERVAL 90 DAY), 'Modelling and computation'),
    (@i_ut, 'BSc Life Sciences', 3, 7, 4.0, 59000, 'CAD', 9, 120, DATE_ADD(CURDATE(), INTERVAL 100 DAY), 'Biology, chemistry and health sciences'),
    (@i_ut, 'Master of Business Administration', 4, 3, 2.0, 75000, 'CAD', 9, 80, DATE_ADD(CURDATE(), INTERVAL 100 DAY), 'General management'),
    (@i_nuist, 'BEng Electronic Information Engineering', 3, 2, 4.0, 25000, 'CNY', 9, 50, DATE_ADD(CURDATE(), INTERVAL 160 DAY), 'Electronics and communications'),
    (@i_nuist, 'MSc Environmental Science', 4, 10, 2.5, 28000, 'CNY', 9, 25, DATE_ADD(CURDATE(), INTERVAL 160 DAY), 'Environmental monitoring and modelling'),
    (@i_ug, 'BA Economics', 3, 3, 4.0, 4800, 'USD', 8, 80, DATE_ADD(CURDATE(), INTERVAL 130 DAY), 'Economic theory and policy'),
    (@i_ug, 'BSc Agricultural Science', 3, 12, 4.0, 4200, 'USD', 8, 60, DATE_ADD(CURDATE(), INTERVAL 130 DAY), 'Crop and soil science'),
    (@i_uct, 'BSc Computer Science', 3, 1, 3.0, 7500, 'USD', 2, 120, DATE_ADD(CURDATE(), INTERVAL 140 DAY), 'Computing and software engineering'),
    (@i_uct, 'BSc Actuarial Science', 3, 11, 3.0, 8200, 'USD', 2, 40, DATE_ADD(CURDATE(), INTERVAL 140 DAY), 'Risk and financial mathematics'),
    (@i_uct, 'LLB Law', 3, 5, 4.0, 7000, 'USD', 2, 80, DATE_ADD(CURDATE(), INTERVAL 140 DAY), 'Undergraduate law degree'),
    (@i_tum, 'BSc Informatics', 3, 1, 3.0, 3000, 'EUR', 10, 150, DATE_ADD(CURDATE(), INTERVAL 170 DAY), 'Foundations of computer science'),
    (@i_tum, 'MSc Robotics', 4, 2, 2.0, 3000, 'EUR', 10, 40, DATE_ADD(CURDATE(), INTERVAL 170 DAY), 'Robotics, cognition and intelligence'),
    (@i_tum, 'BSc Mechanical Engineering', 3, 2, 3.0, 3000, 'EUR', 10, 120, DATE_ADD(CURDATE(), INTERVAL 170 DAY), 'Mechanical engineering fundamentals'),
    (@i_um, 'Bachelor of Science', 3, 7, 3.0, 46000, 'AUD', 3, 200, DATE_ADD(CURDATE(), INTERVAL 180 DAY), 'Flexible science degree'),
    (@i_um, 'Master of Data Science', 4, 1, 2.0, 52000, 'AUD', 3, 60, DATE_ADD(CURDATE(), INTERVAL 180 DAY), 'Applied data science'),
    (@i_um, 'Bachelor of Commerce', 3, 3, 3.0, 45000, 'AUD', 3, 180, DATE_ADD(CURDATE(), INTERVAL 180 DAY), 'Business and finance'),
    (@i_um, 'Doctor of Medicine', 4, 4, 4.0, 80000, 'AUD', 3, 50, DATE_ADD(CURDATE(), INTERVAL 180 DAY), 'Graduate-entry medicine'),
    (@i_ug, 'BSc Architecture', 3, 13, 4.0, 4600, 'USD', 8, 30, DATE_ADD(CURDATE(), INTERVAL 130 DAY), 'Architectural design and technology'),
    (@i_tum, 'BSc Architecture', 3, 13, 3.0, 3000, 'EUR', 10, 45, DATE_ADD(CURDATE(), INTERVAL 170 DAY), 'Architecture and urban design');

UPDATE programme p
JOIN field_of_study f ON f.field_id = p.field_id
JOIN department d     ON d.department_name = CONCAT('Department of ', f.field_name)
JOIN faculty fa       ON fa.faculty_id = d.faculty_id AND fa.institution_id = p.institution_id
   SET p.department_id = d.department_id
 WHERE p.programme_id > 0;

INSERT INTO programme_requirement (programme_id, qual_type_id, min_score) VALUES
    (1, 1, 80),
    (1, 7, 75),
    (1, 4, 6.5),
    (2, 6, 3.0),
    (2, 4, 7.0),
    (3, 1, 85),
    (3, 4, 7.0),
    (4, 1, 60),
    (4, 4, 6.0),
    (5, 1, 65),
    (5, 7, 60),
    (5, 4, 6.0),
    (6, 1, 55),
    (7, 2, 144),
    (7, 4, 7.0),
    (8, 6, 3.6),
    (8, 4, 7.5),
    (9, 2, 144),
    (9, 4, 7.0),
    (10, 1, 85),
    (10, 7, 80),
    (10, 4, 6.5),
    (11, 1, 88),
    (11, 7, 85),
    (11, 4, 6.5),
    (12, 6, 3.3),
    (12, 4, 6.5),
    (13, 1, 70),
    (13, 4, 5.5),
    (14, 1, 70),
    (14, 7, 65),
    (14, 4, 5.5),
    (15, 6, 2.8),
    (15, 4, 6.0),
    (16, 1, 65),
    (16, 7, 60),
    (17, 1, 85),
    (17, 7, 70),
    (18, 1, 75),
    (19, 1, 78),
    (19, 7, 70),
    (19, 4, 6.5),
    (20, 6, 3.0),
    (20, 4, 6.5),
    (21, 1, 65),
    (21, 4, 6.0),
    (22, 1, 70),
    (22, 7, 75),
    (22, 4, 6.0),
    (23, 2, 152),
    (23, 4, 7.5),
    (24, 6, 3.5),
    (24, 4, 7.0),
    (25, 1, 82),
    (25, 7, 75),
    (25, 4, 6.5),
    (26, 6, 3.0),
    (26, 4, 7.0),
    (27, 1, 70),
    (27, 7, 65),
    (27, 4, 5.5),
    (28, 6, 2.8),
    (28, 4, 6.0),
    (29, 1, 65),
    (29, 7, 55),
    (30, 1, 60),
    (31, 1, 75),
    (31, 7, 70),
    (31, 4, 6.5),
    (32, 1, 80),
    (32, 7, 85),
    (32, 4, 6.5),
    (33, 1, 75),
    (33, 4, 6.5),
    (34, 1, 80),
    (34, 7, 85),
    (34, 4, 6.5),
    (35, 6, 3.2),
    (35, 4, 6.5),
    (36, 1, 78),
    (36, 7, 80),
    (36, 4, 6.5),
    (37, 1, 80),
    (37, 4, 6.5),
    (38, 6, 3.0),
    (38, 4, 6.5),
    (39, 1, 78),
    (39, 4, 6.5),
    (40, 6, 3.5),
    (40, 4, 7.0),
    (41, 1, 65),
    (41, 10, 60),
    (42, 1, 75),
    (42, 10, 70),
    (42, 4, 6.5);

INSERT INTO course (programme_id, course_code, course_title, credits, study_year, semester) VALUES
    (1, 'CS1010', 'Introduction to Programming', 10, 1, 1),
    (1, 'CS1020', 'Discrete Mathematics', 5, 1, 1),
    (1, 'CS1030', 'Computer Systems', 5, 1, 2),
    (1, 'CS1040', 'Data Structures and Algorithms', 10, 1, 2),
    (1, 'CS1050', 'Computer Graphics', 5, 1, 2),
    (4, 'SD1001', 'Programming Fundamentals', 10, 1, 1),
    (4, 'SD1002', 'Web Development', 5, 1, 1),
    (4, 'SD1003', 'Relational Databases', 5, 1, 2),
    (4, 'SD1004', 'Software Testing', 5, 1, 2),
    (5, 'ME1001', 'Engineering Mathematics', 10, 1, 1),
    (5, 'ME1002', 'Statics and Dynamics', 5, 1, 1),
    (5, 'ME1003', 'Materials Science', 5, 1, 2),
    (5, 'ME1004', 'Technical Drawing', 5, 1, 2),
    (10, 'CSC108', 'Introduction to Computer Programming', 6, 1, 1),
    (10, 'CSC148', 'Introduction to Computer Science', 6, 1, 2),
    (10, 'MAT137', 'Calculus', 6, 1, 1),
    (10, 'MAT223', 'Linear Algebra', 6, 1, 2),
    (13, 'AS1001', 'Atmospheric Physics', 10, 1, 1),
    (13, 'AS1002', 'Meteorological Instruments', 5, 1, 1),
    (13, 'AS1003', 'Climate Systems', 5, 1, 2),
    (13, 'AS1004', 'Calculus for Scientists', 10, 1, 2),
    (14, 'CST101', 'Programming in C', 10, 1, 1),
    (14, 'CST102', 'Linear Algebra', 5, 1, 1),
    (14, 'CST103', 'Computer Organisation', 5, 1, 2),
    (14, 'CST104', 'Academic English Writing', 5, 1, 2),
    (16, 'UGCS101', 'Introduction to Computer Science', 10, 1, 1),
    (16, 'UGCS102', 'Programming I', 10, 1, 1),
    (16, 'UGCS103', 'Mathematics for Computing', 5, 1, 2),
    (16, 'UGCS104', 'Communication Skills', 5, 1, 2),
    (31, 'CSC1015', 'Introduction to Computer Science', 12, 1, 1),
    (31, 'CSC1016', 'Data Structures', 12, 1, 2),
    (31, 'MAM1000', 'Mathematics I', 9, 1, 1),
    (31, 'INF1002', 'Information Systems', 6, 1, 2),
    (34, 'IN0001', 'Introduction to Informatics', 8, 1, 1),
    (34, 'IN0002', 'Discrete Structures', 8, 1, 1),
    (34, 'IN0003', 'Computer Architecture', 6, 1, 2),
    (34, 'MA0901', 'Linear Algebra', 8, 1, 2);


-- ---------------------------------------------------------------------
-- SECTION 18: STUDENTS AND GUESTS
-- ---------------------------------------------------------------------

CALL sp_register_student('ama.mensah@example.com', SHA2('Pass@Ama1', 256), 'Ama', 'Mensah', '2006-03-14', 'female', '+233 24 555 0101', 6, 1, 1, @s1);
CALL sp_register_student('kwame.boateng@example.com', SHA2('Pass@Kwame1', 256), 'Kwame', 'Boateng', '2005-11-02', 'male', '+233 20 555 0102', 6, 1, 2, @s2);
CALL sp_register_student('chidi.okafor@example.com', SHA2('Pass@Chidi1', 256), 'Chidi', 'Okafor', '2004-07-21', 'male', '+234 80 555 0103', 7, 1, 1, @s3);
CALL sp_register_student('fatima.bello@example.com', SHA2('Pass@Fatima1', 256), 'Fatima', 'Bello', '2005-01-30', 'female', '+234 81 555 0104', 7, 1, 4, @s4);
CALL sp_register_student('li.wei@example.com', SHA2('Pass@Li1', 256), 'Li', 'Wei', '2002-09-09', 'male', '+86 138 5550 0105', 4, 3, 1, @s5);
CALL sp_register_student('priya.sharma@example.com', SHA2('Pass@Priya1', 256), 'Priya', 'Sharma', '2003-05-18', 'female', '+91 98 5550 0106', 14, 3, 2, @s6);
CALL sp_register_student('liam.obrien@example.com', SHA2('Pass@Liam1', 256), 'Liam', 'O''Brien', '2006-12-01', 'male', '+353 85 555 0107', 1, 1, 3, @s7);
CALL sp_register_student('aisha.khan@example.com', SHA2('Pass@Aisha1', 256), 'Aisha', 'Khan', '2006-02-27', 'female', '+44 7700 900108', 2, 1, 1, @s8);
CALL sp_register_student('daniel.kim@example.com', SHA2('Pass@Daniel1', 256), 'Daniel', 'Kim', '2005-08-08', 'male', '+1 416 555 0109', 3, 1, 2, @s9);
CALL sp_register_student('zanele.dlamini@example.com', SHA2('Pass@Zanele1', 256), 'Zanele', 'Dlamini', '2004-04-04', 'female', '+27 82 555 0110', 13, 1, 7, @s10);
CALL sp_register_student('mohamed.hassan@example.com', SHA2('Pass@Mohamed1', 256), 'Mohamed', 'Hassan', '2005-10-10', 'male', '+254 72 555 0111', 8, 2, 3, @s11);
CALL sp_register_student('elena.fischer@example.com', SHA2('Pass@Elena1', 256), 'Elena', 'Fischer', '2006-06-06', 'female', '+49 151 5550 0112', 10, 1, 5, @s12);
CALL sp_register_student('tunde.adeyemi@example.com', SHA2('Pass@Tunde1', 256), 'Tunde', 'Adeyemi', '2005-04-12', 'male', '+234 80 555 0113', 7, 1, 2, @s13);
CALL sp_register_student('grace.njeri@example.com', SHA2('Pass@Grace1', 256), 'Grace', 'Njeri', '2006-01-19', 'female', '+254 72 555 0114', 8, 1, 4, @s14);
CALL sp_register_student('yuki.tanaka@example.com', SHA2('Pass@Yuki1', 256), 'Yuki', 'Tanaka', '2003-07-07', 'female', '+81 90 5550 0115', 12, 3, 1, @s15);
CALL sp_register_student('carlos.mendes@example.com', SHA2('Pass@Carlos1', 256), 'Carlos', 'Mendes', '2005-09-23', 'male', '+55 11 5550 0116', 35, 1, 13, @s16);
CALL sp_register_student('sara.ahmed@example.com', SHA2('Pass@Sara1', 256), 'Sara', 'Ahmed', '2004-12-15', 'female', '+20 100 555 0117', 28, 3, 3, @s17);
CALL sp_register_student('kofi.asante@example.com', SHA2('Pass@Kofi1', 256), 'Kofi', 'Asante', '2004-02-11', 'male', '+233 24 555 0118', 6, 1, 12, @s18);
CALL sp_register_student('nina.petrova@example.com', SHA2('Pass@Nina1', 256), 'Nina', 'Petrova', '2006-05-30', 'female', '+48 600 555 119', 26, 1, 11, @s19);
CALL sp_register_student('omar.farouk@example.com', SHA2('Pass@Omar1', 256), 'Omar', 'Farouk', '2003-10-03', 'male', '+212 600 555 120', 29, 3, 1, @s20);
CALL sp_register_student('emma.larsson@example.com', SHA2('Pass@Emma1', 256), 'Emma', 'Larsson', '2005-03-21', 'female', '+46 70 555 0121', 19, 1, 7, @s21);
CALL sp_register_student('hiro.sato@example.com', SHA2('Pass@Hiro1', 256), 'Hiro', 'Sato', '2006-08-14', 'male', '+81 90 5550 0122', 12, 1, 2, @s22);
CALL sp_register_student('amara.diallo@example.com', SHA2('Pass@Amara1', 256), 'Amara', 'Diallo', '2005-06-02', 'female', '+221 77 555 0123', 34, 1, 5, @s23);
CALL sp_register_student('jonas.weber@example.com', SHA2('Pass@Jonas1', 256), 'Jonas', 'Weber', '2002-11-27', 'male', '+41 79 555 0124', 23, 3, 2, @s24);
CALL sp_register_student('lucia.fernandez@example.com', SHA2('Pass@Lucia1', 256), 'Lucia', 'Fernandez', '2006-04-09', 'female', '+34 600 555 125', 17, 1, 13, @s25);
CALL sp_register_student('peter.kamau@example.com', SHA2('Pass@Peter1', 256), 'Peter', 'Kamau', '2005-12-24', 'male', '+254 72 555 0126', 8, 1, 1, @s26);
CALL sp_register_student('mei.lin@example.com', SHA2('Pass@Mei1', 256), 'Mei', 'Lin', '2003-02-17', 'female', '+65 9123 0127', 40, 3, 3, @s27);
CALL sp_register_student('ahmed.rahman@example.com', SHA2('Pass@Ahmed1', 256), 'Ahmed', 'Rahman', '2004-09-05', 'male', '+880 17 5550 0128', 44, 1, 2, @s28);
CALL sp_register_student('olivia.brown@example.com', SHA2('Pass@Olivia1', 256), 'Olivia', 'Brown', '2006-10-18', 'female', '+64 21 555 0129', 45, 1, 4, @s29);
CALL sp_register_student('samuel.tesfaye@example.com', SHA2('Pass@Samuel1', 256), 'Samuel', 'Tesfaye', '2004-08-29', 'male', '+251 91 555 0130', 33, 1, 1, @s30);

CALL sp_verify_email(@s1);
CALL sp_verify_email(@s2);
CALL sp_verify_email(@s3);
CALL sp_verify_email(@s4);
CALL sp_verify_email(@s5);
CALL sp_verify_email(@s6);
CALL sp_verify_email(@s7);
CALL sp_verify_email(@s8);
CALL sp_verify_email(@s9);
CALL sp_verify_email(@s10);
CALL sp_verify_email(@s11);
CALL sp_verify_email(@s12);
CALL sp_verify_email(@s13);
CALL sp_verify_email(@s14);
CALL sp_verify_email(@s15);
CALL sp_verify_email(@s16);
CALL sp_verify_email(@s17);
CALL sp_verify_email(@s18);
CALL sp_verify_email(@s19);
CALL sp_verify_email(@s20);
CALL sp_verify_email(@s21);
CALL sp_verify_email(@s22);
CALL sp_verify_email(@s23);
CALL sp_verify_email(@s24);
CALL sp_verify_email(@s25);
CALL sp_verify_email(@s26);
CALL sp_verify_email(@s27);

CALL sp_issue_verification_token(@s28, @tok28);
CALL sp_confirm_email(@tok28);
CALL sp_issue_verification_token(@s29, @tok29);
CALL sp_confirm_email(@tok29);
CALL sp_issue_verification_token(@s30, @tok30);
CALL sp_confirm_email(@tok30);

INSERT INTO student_target_country (student_id, country_id) VALUES
    (@s1, 1),
    (@s1, 3),
    (@s1, 4),
    (@s2, 1),
    (@s2, 4),
    (@s3, 1),
    (@s3, 2),
    (@s4, 6),
    (@s4, 1),
    (@s5, 2),
    (@s5, 1),
    (@s6, 3),
    (@s6, 1),
    (@s7, 1),
    (@s8, 2),
    (@s8, 3),
    (@s9, 3),
    (@s10, 1),
    (@s10, 4),
    (@s11, 6),
    (@s12, 1),
    (@s13, 1),
    (@s13, 10),
    (@s14, 6),
    (@s14, 9),
    (@s15, 9),
    (@s15, 10),
    (@s16, 10),
    (@s16, 6),
    (@s17, 3),
    (@s18, 6),
    (@s19, 10),
    (@s19, 13),
    (@s20, 1),
    (@s20, 4),
    (@s21, 3),
    (@s21, 9),
    (@s22, 10),
    (@s23, 13),
    (@s23, 6),
    (@s24, 2),
    (@s25, 10),
    (@s26, 13),
    (@s27, 3),
    (@s27, 9),
    (@s28, 4),
    (@s28, 1),
    (@s29, 9),
    (@s29, 6),
    (@s30, 13),
    (@s30, 1);

CALL sp_register_guest('explorer.one@example.com', SHA2('Pass@Guest1', 256), 'Explorer One', 1, @g1);
CALL sp_register_guest('explorer.two@example.com', SHA2('Pass@Guest2', 256), 'Explorer Two', 4, @g2);
CALL sp_register_guest('explorer.three@example.com', SHA2('Pass@Guest3', 256), 'Explorer Three', 3, @g3);
CALL sp_verify_email(@g1);
CALL sp_verify_email(@g2);
CALL sp_verify_email(@g3);


-- ---------------------------------------------------------------------
-- SECTION 19: QUALIFICATIONS
-- Qualification types: 1 school average, 2 A-level, 4 IELTS, 6 GPA, 7 mathematics, 10 portfolio
-- ---------------------------------------------------------------------

CALL sp_add_qualification(@s1, 1, 88, 2024);
CALL sp_add_qualification(@s1, 7, 85, 2024);
CALL sp_add_qualification(@s1, 4, 7.0, 2025);
CALL sp_add_qualification(@s2, 1, 72, 2023);
CALL sp_add_qualification(@s2, 7, 68, 2023);
CALL sp_add_qualification(@s2, 4, 6.0, 2025);
CALL sp_add_qualification(@s3, 1, 80, 2022);
CALL sp_add_qualification(@s3, 7, 78, 2022);
CALL sp_add_qualification(@s3, 4, 6.5, 2025);
CALL sp_add_qualification(@s4, 1, 90, 2023);
CALL sp_add_qualification(@s4, 7, 70, 2023);
CALL sp_add_qualification(@s4, 4, 7.5, 2025);
CALL sp_add_qualification(@s5, 6, 3.7, 2024);
CALL sp_add_qualification(@s5, 4, 7.5, 2025);
CALL sp_add_qualification(@s6, 6, 3.4, 2024);
CALL sp_add_qualification(@s6, 4, 7.0, 2025);
CALL sp_add_qualification(@s7, 1, 78, 2024);
CALL sp_add_qualification(@s7, 4, 8.0, 2024);
CALL sp_add_qualification(@s8, 2, 152, 2024);
CALL sp_add_qualification(@s8, 1, 92, 2024);
CALL sp_add_qualification(@s8, 7, 95, 2024);
CALL sp_add_qualification(@s8, 4, 8.5, 2025);
CALL sp_add_qualification(@s9, 1, 91, 2023);
CALL sp_add_qualification(@s9, 7, 90, 2023);
CALL sp_add_qualification(@s9, 4, 6.5, 2025);
CALL sp_add_qualification(@s10, 1, 76, 2022);
CALL sp_add_qualification(@s10, 7, 70, 2022);
CALL sp_add_qualification(@s10, 4, 6.5, 2025);
CALL sp_add_qualification(@s11, 1, 68, 2023);
CALL sp_add_qualification(@s11, 7, 62, 2023);
CALL sp_add_qualification(@s12, 1, 83, 2024);
CALL sp_add_qualification(@s12, 4, 7.0, 2025);
CALL sp_add_qualification(@s13, 1, 77, 2023);
CALL sp_add_qualification(@s13, 7, 72, 2023);
CALL sp_add_qualification(@s13, 4, 6.5, 2025);
CALL sp_add_qualification(@s14, 1, 88, 2024);
CALL sp_add_qualification(@s14, 7, 76, 2024);
CALL sp_add_qualification(@s14, 4, 7.0, 2025);
CALL sp_add_qualification(@s15, 6, 3.5, 2024);
CALL sp_add_qualification(@s15, 4, 7.0, 2025);
CALL sp_add_qualification(@s16, 1, 78, 2023);
CALL sp_add_qualification(@s16, 10, 75, 2024);
CALL sp_add_qualification(@s16, 4, 6.5, 2025);
CALL sp_add_qualification(@s17, 6, 3.2, 2024);
CALL sp_add_qualification(@s17, 4, 7.0, 2025);
CALL sp_add_qualification(@s18, 1, 70, 2022);
CALL sp_add_qualification(@s18, 7, 60, 2022);
CALL sp_add_qualification(@s19, 1, 85, 2024);
CALL sp_add_qualification(@s19, 7, 90, 2024);
CALL sp_add_qualification(@s19, 4, 7.5, 2025);
CALL sp_add_qualification(@s20, 6, 3.3, 2024);
CALL sp_add_qualification(@s20, 4, 6.5, 2025);
CALL sp_add_qualification(@s21, 1, 84, 2023);
CALL sp_add_qualification(@s21, 7, 78, 2023);
CALL sp_add_qualification(@s21, 4, 7.5, 2025);
CALL sp_add_qualification(@s22, 1, 82, 2024);
CALL sp_add_qualification(@s22, 7, 88, 2024);
CALL sp_add_qualification(@s22, 4, 6.5, 2025);
CALL sp_add_qualification(@s23, 1, 79, 2023);
CALL sp_add_qualification(@s23, 4, 7.0, 2025);
CALL sp_add_qualification(@s24, 6, 3.6, 2024);
CALL sp_add_qualification(@s24, 4, 7.5, 2025);
CALL sp_add_qualification(@s25, 1, 80, 2024);
CALL sp_add_qualification(@s25, 10, 80, 2024);
CALL sp_add_qualification(@s25, 4, 6.5, 2025);
CALL sp_add_qualification(@s26, 1, 76, 2023);
CALL sp_add_qualification(@s26, 7, 72, 2023);
CALL sp_add_qualification(@s26, 4, 6.5, 2025);
CALL sp_add_qualification(@s27, 6, 3.4, 2024);
CALL sp_add_qualification(@s27, 4, 7.5, 2025);
CALL sp_add_qualification(@s28, 1, 74, 2022);
CALL sp_add_qualification(@s28, 7, 70, 2022);
CALL sp_add_qualification(@s28, 4, 6.0, 2025);
CALL sp_add_qualification(@s29, 1, 86, 2024);
CALL sp_add_qualification(@s29, 7, 70, 2024);
CALL sp_add_qualification(@s29, 4, 7.5, 2025);
CALL sp_add_qualification(@s30, 1, 81, 2023);
CALL sp_add_qualification(@s30, 7, 80, 2023);
CALL sp_add_qualification(@s30, 4, 6.5, 2025);
UPDATE student_qualification SET verified = 1 WHERE student_id IN (@s1, @s3, @s5, @s8, @s10, @s14, @s19, @s24);


-- ---------------------------------------------------------------------
-- SECTION 20: DOCUMENT VAULT
-- ---------------------------------------------------------------------

INSERT INTO student_document (student_id, doc_type_id, file_name, file_path, mime_type, file_size_kb, sharing) VALUES
    (@s1, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s1, '/', 'transcript.pdf'), 'application/pdf', 737, 'institutions'),
    (@s2, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s2, '/', 'transcript.pdf'), 'application/pdf', 774, 'institutions'),
    (@s3, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s3, '/', 'transcript.pdf'), 'application/pdf', 811, 'institutions'),
    (@s4, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s4, '/', 'transcript.pdf'), 'application/pdf', 848, 'institutions'),
    (@s5, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s5, '/', 'transcript.pdf'), 'application/pdf', 885, 'institutions'),
    (@s6, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s6, '/', 'transcript.pdf'), 'application/pdf', 922, 'institutions'),
    (@s7, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s7, '/', 'transcript.pdf'), 'application/pdf', 959, 'institutions'),
    (@s8, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s8, '/', 'transcript.pdf'), 'application/pdf', 996, 'institutions'),
    (@s9, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s9, '/', 'transcript.pdf'), 'application/pdf', 1033, 'institutions'),
    (@s10, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s10, '/', 'transcript.pdf'), 'application/pdf', 1070, 'institutions'),
    (@s11, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s11, '/', 'transcript.pdf'), 'application/pdf', 707, 'public'),
    (@s12, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s12, '/', 'transcript.pdf'), 'application/pdf', 744, 'institutions'),
    (@s13, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s13, '/', 'transcript.pdf'), 'application/pdf', 781, 'institutions'),
    (@s14, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s14, '/', 'transcript.pdf'), 'application/pdf', 818, 'institutions'),
    (@s15, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s15, '/', 'transcript.pdf'), 'application/pdf', 855, 'institutions'),
    (@s16, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s16, '/', 'transcript.pdf'), 'application/pdf', 892, 'institutions'),
    (@s17, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s17, '/', 'transcript.pdf'), 'application/pdf', 929, 'institutions'),
    (@s18, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s18, '/', 'transcript.pdf'), 'application/pdf', 966, 'institutions'),
    (@s19, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s19, '/', 'transcript.pdf'), 'application/pdf', 1003, 'institutions'),
    (@s20, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s20, '/', 'transcript.pdf'), 'application/pdf', 1040, 'institutions'),
    (@s21, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s21, '/', 'transcript.pdf'), 'application/pdf', 1077, 'institutions'),
    (@s22, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s22, '/', 'transcript.pdf'), 'application/pdf', 714, 'institutions'),
    (@s23, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s23, '/', 'transcript.pdf'), 'application/pdf', 751, 'institutions'),
    (@s24, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s24, '/', 'transcript.pdf'), 'application/pdf', 788, 'institutions'),
    (@s25, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s25, '/', 'transcript.pdf'), 'application/pdf', 825, 'institutions'),
    (@s26, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s26, '/', 'transcript.pdf'), 'application/pdf', 862, 'institutions'),
    (@s27, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s27, '/', 'transcript.pdf'), 'application/pdf', 899, 'institutions'),
    (@s28, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s28, '/', 'transcript.pdf'), 'application/pdf', 936, 'institutions'),
    (@s29, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s29, '/', 'transcript.pdf'), 'application/pdf', 973, 'institutions'),
    (@s30, 1, 'transcript.pdf', CONCAT('studentDocuments/', @s30, '/', 'transcript.pdf'), 'application/pdf', 1010, 'institutions'),
    (@s1, 2, 'passport.jpg', CONCAT('studentDocuments/', @s1, '/', 'passport.jpg'), 'image/jpeg', 1500, 'private'),
    (@s1, 3, 'cv.pdf', CONCAT('studentDocuments/', @s1, '/', 'cv.pdf'), 'application/pdf', 210, 'public'),
    (@s2, 4, 'reference.pdf', CONCAT('studentDocuments/', @s2, '/', 'reference.pdf'), 'application/pdf', 150, 'institutions'),
    (@s3, 3, 'cv.pdf', CONCAT('studentDocuments/', @s3, '/', 'cv.pdf'), 'application/pdf', 190, 'public'),
    (@s4, 6, 'certificate.png', CONCAT('studentDocuments/', @s4, '/', 'certificate.png'), 'image/png', 640, 'institutions'),
    (@s5, 4, 'reference.pdf', CONCAT('studentDocuments/', @s5, '/', 'reference.pdf'), 'application/pdf', 170, 'institutions'),
    (@s5, 3, 'cv.pdf', CONCAT('studentDocuments/', @s5, '/', 'cv.pdf'), 'application/pdf', 230, 'public'),
    (@s8, 5, 'statement.pdf', CONCAT('studentDocuments/', @s8, '/', 'statement.pdf'), 'application/pdf', 120, 'institutions'),
    (@s10, 2, 'passport.jpg', CONCAT('studentDocuments/', @s10, '/', 'passport.jpg'), 'image/jpeg', 1400, 'private'),
    (@s14, 5, 'statement.pdf', CONCAT('studentDocuments/', @s14, '/', 'statement.pdf'), 'application/pdf', 135, 'institutions'),
    (@s16, 6, 'portfolio.pdf', CONCAT('studentDocuments/', @s16, '/', 'portfolio.pdf'), 'application/pdf', 9800, 'institutions'),
    (@s25, 6, 'portfolio.pdf', CONCAT('studentDocuments/', @s25, '/', 'portfolio.pdf'), 'application/pdf', 10400, 'institutions'),
    (@s17, 8, 'bank_statement.pdf', CONCAT('studentDocuments/', @s17, '/', 'bank_statement.pdf'), 'application/pdf', 320, 'private'),
    (@s21, 7, 'birth_certificate.pdf', CONCAT('studentDocuments/', @s21, '/', 'birth_certificate.pdf'), 'application/pdf', 280, 'private');

CALL sp_award_coins(@s1, 15, 'Profile completed');
CALL sp_award_coins(@s5, 15, 'Profile completed');
CALL sp_award_coins(@s8, 15, 'Profile completed');
CALL sp_award_coins(@s14, 15, 'Profile completed');


-- ---------------------------------------------------------------------
-- SECTION 21: APPLICATIONS
-- Applications are submitted through sp_submit_application, which validates
-- eligibility, deadlines and institution approval before inserting.
-- ---------------------------------------------------------------------

CALL sp_submit_application(@s1, 1, 'I want to build software that serves African communities.', @a1);
CALL sp_submit_application(@s1, 10, 'Toronto''s research culture attracts me.', @a2);
CALL sp_submit_application(@s3, 1, 'Computing has been my passion since secondary school.', @a3);
CALL sp_submit_application(@s2, 5, 'I enjoy designing and building mechanical systems.', @a4);
CALL sp_submit_application(@s5, 8, 'I wish to continue my research in advanced computing.', @a5);
CALL sp_submit_application(@s5, 2, 'Data science will extend my software background.', @a6);
CALL sp_submit_application(@s6, 12, 'Electrical engineering with a computing focus.', @a7);
CALL sp_submit_application(@s8, 7, 'Oxford''s tutorial system is my ideal way to learn.', @a8);
CALL sp_submit_application(@s9, 11, 'Engineering Science fits my mathematics strengths.', @a9);
CALL sp_submit_application(@s10, 13, 'Climate change is the defining issue of my generation.', @a10);
CALL sp_submit_application(@s4, 17, 'I aim to become a doctor serving rural clinics.', @a11);
CALL sp_submit_application(@s7, 6, 'A practical business qualification suits my plans.', @a12);
CALL sp_submit_application(@s2, 14, 'NUIST offers a strong international computing programme.', @a13);
CALL sp_submit_application(@s11, 16, 'I want a career in software development.', @a14);
CALL sp_submit_application(@s13, 5, 'Mechanical engineering is the foundation of modern industry.', @a15);
CALL sp_submit_application(@s13, 27, 'Electronic systems fascinate me.', @a16);
CALL sp_submit_application(@s14, 17, 'Medicine is my lifelong ambition.', @a17);
CALL sp_submit_application(@s14, 37, 'A broad science degree keeps my options open.', @a18);
CALL sp_submit_application(@s15, 38, 'I want to specialise in data science.', @a19);
CALL sp_submit_application(@s15, 35, 'Robotics combines my interests in software and hardware.', @a20);
CALL sp_submit_application(@s16, 41, 'Architecture is how I want to shape cities.', @a21);
CALL sp_submit_application(@s16, 42, 'Munich offers world-class architecture education.', @a22);
CALL sp_submit_application(@s17, 26, 'An MBA will prepare me for leadership.', @a23);
CALL sp_submit_application(@s18, 30, 'I want to improve farming in my community.', @a24);
CALL sp_submit_application(@s19, 22, 'I enjoy applied mathematics.', @a25);
CALL sp_submit_application(@s19, 34, 'Informatics is a perfect fit for my mathematics background.', @a26);
CALL sp_submit_application(@s20, 28, 'Environmental monitoring is my research interest.', @a27);
CALL sp_submit_application(@s21, 25, 'Life sciences connect biology with health.', @a28);
CALL sp_submit_application(@s22, 36, 'Mechanical engineering suits my practical mindset.', @a29);
CALL sp_submit_application(@s23, 33, 'Law is my path to justice work.', @a30);
CALL sp_submit_application(@s24, 24, 'I want to apply mathematics to real-world problems.', @a31);
CALL sp_submit_application(@s25, 42, 'I have built a design portfolio over three years.', @a32);
CALL sp_submit_application(@s26, 31, 'Software engineering in Cape Town is my goal.', @a33);
CALL sp_submit_application(@s27, 26, 'The MBA will broaden my business expertise.', @a34);
CALL sp_submit_application(@s28, 27, 'Electronic engineering drives modern communications.', @a35);
CALL sp_submit_application(@s29, 21, 'Nursing is a calling for me.', @a36);
CALL sp_submit_application(@s30, 16, 'Computer science will help me build solutions for Ethiopia.', @a37);
CALL sp_submit_application(@s12, 18, 'Studying law in Accra is a great opportunity.', @a38);
CALL sp_submit_application(@s7, 4, 'I enjoy programming and building software.', @a39);

INSERT INTO application (student_id, programme_id, status, statement)
VALUES (@s9, 10, 'draft', 'Draft - still working on my statement.');

INSERT INTO application_document (application_id, document_id)
SELECT a.application_id, d.document_id
FROM application a
JOIN student_document d ON d.student_id = a.student_id
WHERE d.sharing <> 'private'
  AND d.doc_type_id IN (1, 4, 6);


-- ---------------------------------------------------------------------
-- SECTION 22: FEES, SCHOLARSHIPS AND REVIEW STAGE
-- ---------------------------------------------------------------------

CALL sp_issue_invoice(@a1,  'application_fee', 50.00,  'EUR', 14, @inv_a1);
CALL sp_issue_invoice(@a2,  'application_fee', 100.00, 'CAD', 14, @inv_a2);
CALL sp_issue_invoice(@a3,  'application_fee', 50.00,  'EUR', 14, @inv_a3);
CALL sp_issue_invoice(@a5,  'application_fee', 75.00,  'GBP', 14, @inv_a5);
CALL sp_issue_invoice(@a8,  'application_fee', 75.00,  'GBP', 14, @inv_a8);
CALL sp_issue_invoice(@a12, 'application_fee', 50.00,  'EUR', 14, @inv_a12);
CALL sp_issue_invoice(@a10, 'application_fee', 400.00, 'CNY', 14, @inv_a10);
CALL sp_issue_invoice(@a19, 'application_fee', 100.00, 'AUD', 14, @inv_a19);

CALL sp_record_payment(@inv_a1,  50.00,  'card',          'PAY-2026-0001', @pay1);
CALL sp_record_payment(@inv_a2,  100.00, 'bank_transfer', 'PAY-2026-0002', @pay2);
CALL sp_record_payment(@inv_a3,  20.00,  'mobile_money',  'PAY-2026-0003', @pay3);
CALL sp_record_payment(@inv_a5,  75.00,  'card',          'PAY-2026-0004', @pay4);
CALL sp_record_payment(@inv_a10, 400.00, 'bank_transfer', 'PAY-2026-0005', @pay5);

UPDATE fee_invoice
   SET issued_on = DATE_SUB(CURDATE(), INTERVAL 30 DAY),
       due_date  = DATE_SUB(CURDATE(), INTERVAL 10 DAY),
       status    = 'overdue'
 WHERE invoice_id = @inv_a8;

INSERT INTO scholarship (institution_id, scholarship_name, amount, currency, seats, qual_type_id, min_score, application_deadline) VALUES
    (@i_tcd,   'Global Excellence Award',            5000.00,  'EUR', 2,  1,    85, DATE_ADD(CURDATE(), INTERVAL 120 DAY)),
    (@i_setu,  'STEM Access Bursary',                2500.00,  'EUR', 5,  NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 150 DAY)),
    (@i_ox,    'Oxford Merit Scholarship',           12000.00, 'GBP', 1,  NULL, NULL, DATE_ADD(CURDATE(), INTERVAL 80 DAY)),
    (@i_ut,    'International Leaders Award',        10000.00, 'CAD', 3,  1,    90, DATE_ADD(CURDATE(), INTERVAL 90 DAY)),
    (@i_nuist, 'International Student Scholarship',  20000.00, 'CNY', 10, 1,    70, DATE_ADD(CURDATE(), INTERVAL 140 DAY)),
    (@i_ug,    'Women in STEM Scholarship',          1500.00,  'USD', 4,  1,    80, DATE_ADD(CURDATE(), INTERVAL 120 DAY)),
    (@i_tum,   'Excellence Grant',                   3000.00,  'EUR', 3,  1,    85, DATE_ADD(CURDATE(), INTERVAL 150 DAY));
SET @sch_tcd   = (SELECT scholarship_id FROM scholarship WHERE institution_id = @i_tcd);
SET @sch_setu  = (SELECT scholarship_id FROM scholarship WHERE institution_id = @i_setu);
SET @sch_ox    = (SELECT scholarship_id FROM scholarship WHERE institution_id = @i_ox);
SET @sch_ut    = (SELECT scholarship_id FROM scholarship WHERE institution_id = @i_ut);
SET @sch_nuist = (SELECT scholarship_id FROM scholarship WHERE institution_id = @i_nuist);
SET @sch_ug    = (SELECT scholarship_id FROM scholarship WHERE institution_id = @i_ug);
SET @sch_tum   = (SELECT scholarship_id FROM scholarship WHERE institution_id = @i_tum);

CALL sp_apply_scholarship(@a1,  @sch_tcd,   @sa1);
CALL sp_apply_scholarship(@a4,  @sch_setu,  @sa2);
CALL sp_apply_scholarship(@a8,  @sch_ox,    @sa3);
CALL sp_apply_scholarship(@a5,  @sch_ox,    @sa4);
CALL sp_apply_scholarship(@a9,  @sch_ut,    @sa5);
CALL sp_apply_scholarship(@a10, @sch_nuist, @sa6);
CALL sp_apply_scholarship(@a13, @sch_nuist, @sa7);
CALL sp_apply_scholarship(@a11, @sch_ug,    @sa8);
CALL sp_apply_scholarship(@a17, @sch_ug,    @sa9);
CALL sp_apply_scholarship(@a26, @sch_tum,   @sa10);

CALL sp_update_application_status(@a1, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a2, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a3, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a4, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a5, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a6, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a8, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a10, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a11, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a13, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a15, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a16, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a17, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a19, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a20, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a23, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a24, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a25, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a26, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a27, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a28, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a29, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a30, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a31, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a33, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a35, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a36, 'under_review', 'Documents received', 'Admissions office');
CALL sp_update_application_status(@a37, 'under_review', 'Documents received', 'Admissions office');

-- ---------------------------------------------------------------------
-- SECTION 23: ONLINE EXAMS
-- ---------------------------------------------------------------------

INSERT INTO exam (institution_id, title, subject, duration_minutes, opens_at, closes_at, pass_mark) VALUES
    (@i_tcd,   'Mathematics Placement Test',          'Mathematics', 30, DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_ADD(NOW(), INTERVAL 30 DAY), 60),
    (@i_ut,    'English Reading and Logic Assessment', 'English',     45, DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_ADD(NOW(), INTERVAL 30 DAY), 50),
    (@i_nuist, 'Programming Aptitude Test',           'Computing',   40, DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_ADD(NOW(), INTERVAL 30 DAY), 50);
SET @e1 = (SELECT exam_id FROM exam WHERE title = 'Mathematics Placement Test');
SET @e2 = (SELECT exam_id FROM exam WHERE title = 'English Reading and Logic Assessment');
SET @e3 = (SELECT exam_id FROM exam WHERE title = 'Programming Aptitude Test');

INSERT INTO exam_question (exam_id, question_text, option_a, option_b, option_c, option_d, correct_option, marks) VALUES
    (@e1, 'What is 15% of 200?', '20', '25', '30', '35', 'C', 1),
    (@e1, 'Solve for x: 2x + 6 = 14', '3', '4', '5', '6', 'B', 1),
    (@e1, 'What is the derivative of x^3?', 'x^2', '3x', '3x^2', 'x^3/3', 'C', 1),
    (@e1, 'What is the value of log10(1000)?', '2', '3', '10', '100', 'B', 1),
    (@e1, 'The interior angles of a triangle add up to:', '90 degrees', '180 degrees', '270 degrees', '360 degrees', 'B', 1),
    (@e2, 'Choose the grammatically correct sentence.', 'She do not like tea.', 'She does not likes tea.', 'She does not like tea.', 'She not like tea.', 'C', 1),
    (@e2, 'Select the word closest in meaning to "scarce".', 'Plentiful', 'Rare', 'Heavy', 'Loud', 'B', 1),
    (@e2, 'All birds have feathers. A penguin is a bird. Therefore:', 'A penguin has feathers', 'A penguin can fly', 'Feathers mean flight', 'Some birds are fish', 'A', 1),
    (@e2, 'Which word completes: "The committee ___ its decision."', 'announce', 'announcing', 'have announced', 'announced', 'D', 1),
    (@e2, 'Pick the antonym of "benevolent".', 'Kind', 'Generous', 'Malevolent', 'Calm', 'C', 1),
    (@e3, 'Which data structure uses first-in, first-out order?', 'Stack', 'Queue', 'Tree', 'Graph', 'B', 1),
    (@e3, 'What is the output of 7 % 3 in most languages?', '0', '1', '2', '3', 'B', 1),
    (@e3, 'Which complexity describes binary search?', 'O(n)', 'O(n log n)', 'O(log n)', 'O(1)', 'C', 1),
    (@e3, 'Which keyword usually declares a constant in JavaScript?', 'var', 'let', 'const', 'def', 'C', 1),
    (@e3, 'Which of these is a relational database?', 'MySQL', 'Redis', 'Neo4j', 'Memcached', 'A', 1);

CALL sp_assign_exam(@e1, @s1);
CALL sp_assign_exam(@e1, @s3);
CALL sp_assign_exam(@e2, @s1);
CALL sp_assign_exam(@e3, @s10);
CALL sp_assign_exam(@e3, @s2);
CALL sp_assign_exam(@e3, @s28);

SET @q1 = (SELECT MIN(question_id) FROM exam_question WHERE exam_id = @e1);
SET @q3 = (SELECT MIN(question_id) FROM exam_question WHERE exam_id = @e3);

CALL sp_start_attempt(@e1, @s1, @t1);
CALL sp_save_answer(@t1, @q1,     'C');
CALL sp_save_answer(@t1, @q1 + 1, 'B');
CALL sp_save_answer(@t1, @q1 + 2, 'C');
CALL sp_save_answer(@t1, @q1 + 3, 'B');
CALL sp_save_answer(@t1, @q1 + 4, 'A');
CALL sp_submit_attempt(@t1);

CALL sp_start_attempt(@e1, @s3, @t2);
CALL sp_save_answer(@t2, @q1,     'C');
CALL sp_save_answer(@t2, @q1 + 1, 'A');
CALL sp_save_answer(@t2, @q1 + 2, 'C');
CALL sp_save_answer(@t2, @q1 + 3, 'A');
CALL sp_save_answer(@t2, @q1 + 4, 'B');
CALL sp_submit_attempt(@t2);

CALL sp_start_attempt(@e3, @s10, @t3);
CALL sp_save_answer(@t3, @q3,     'B');
CALL sp_save_answer(@t3, @q3 + 1, 'B');
CALL sp_save_answer(@t3, @q3 + 2, 'C');
CALL sp_save_answer(@t3, @q3 + 3, 'C');
CALL sp_save_answer(@t3, @q3 + 4, 'A');
CALL sp_submit_attempt(@t3);

CALL sp_start_attempt(@e3, @s2, @t4);
CALL sp_save_answer(@t4, @q3,     'A');
CALL sp_save_answer(@t4, @q3 + 1, 'B');
CALL sp_save_answer(@t4, @q3 + 2, 'A');
CALL sp_save_answer(@t4, @q3 + 3, 'C');
CALL sp_save_answer(@t4, @q3 + 4, 'D');
CALL sp_submit_attempt(@t4);


-- ---------------------------------------------------------------------
-- SECTION 24: DECISIONS, ENROLMENT AND SCHOLARSHIP AWARDS
-- ---------------------------------------------------------------------

CALL sp_update_application_status(@a1, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a1, 'accepted', 'Offer accepted by student', 'Ama Mensah');
CALL sp_update_application_status(@a4, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a4, 'accepted', 'Offer accepted by student', 'Kwame Boateng');
CALL sp_update_application_status(@a10, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a10, 'accepted', 'Offer accepted by student', 'Zanele Dlamini');
CALL sp_update_application_status(@a25, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a25, 'accepted', 'Offer accepted by student', 'Nina Petrova');
CALL sp_update_application_status(@a31, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a31, 'accepted', 'Offer accepted by student', 'Jonas Weber');
CALL sp_update_application_status(@a33, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a33, 'accepted', 'Offer accepted by student', 'Peter Kamau');
CALL sp_update_application_status(@a37, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a37, 'accepted', 'Offer accepted by student', 'Samuel Tesfaye');
CALL sp_update_application_status(@a29, 'offered', 'Offer made - congratulations', 'Admissions office');
CALL sp_update_application_status(@a29, 'accepted', 'Offer accepted by student', 'Hiro Sato');

CALL sp_enrol_student(@a1,  @ses_cur, @m1);
CALL sp_enrol_student(@a4,  @ses_cur, @m2);
CALL sp_enrol_student(@a10, @ses_cur, @m3);
CALL sp_enrol_student(@a25, @ses_cur, @m4);
CALL sp_enrol_student(@a31, @ses_cur, @m5);
CALL sp_enrol_student(@a33, @ses_cur, @m6);
CALL sp_enrol_student(@a37, @ses_cur, @m7);
CALL sp_enrol_student(@a29, @ses_cur, @m8);

CALL sp_update_application_status(@a2, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a2, 'declined', 'Student chose another offer', 'Ama Mensah');
CALL sp_update_application_status(@a3, 'rejected', 'Programme oversubscribed', 'Admissions office');
CALL sp_update_application_status(@a6, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a6, 'accepted', 'Offer accepted by student', 'Li Wei');
CALL sp_update_application_status(@a8, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a13, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a15, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a19, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a20, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a20, 'accepted', 'Offer accepted by student', 'Yuki Tanaka');
CALL sp_update_application_status(@a23, 'rejected', 'Entry requirements not met on review', 'Admissions office');
CALL sp_update_application_status(@a26, 'offered', 'Offer made', 'Admissions office');
CALL sp_update_application_status(@a27, 'offered', 'Offer made', 'Admissions office');
CALL sp_withdraw_application(@a12, 'Liam O''Brien');
CALL sp_withdraw_application(@a24, 'Kofi Asante');

CALL sp_decide_scholarship(@sa1, 'awarded',  'Scholarship committee');
CALL sp_decide_scholarship(@sa2, 'awarded',  'Scholarship committee');
CALL sp_decide_scholarship(@sa3, 'awarded',  'Scholarship committee');
CALL sp_decide_scholarship(@sa6, 'awarded',  'Scholarship committee');
CALL sp_decide_scholarship(@sa8, 'awarded',  'Scholarship committee');
CALL sp_decide_scholarship(@sa7, 'declined', 'Scholarship committee');


-- ---------------------------------------------------------------------
-- SECTION 25: PAYMENTS ON DEPOSIT INVOICES AND COURSE REGISTRATION
-- ---------------------------------------------------------------------

SET @dep_a1  = (SELECT invoice_id FROM fee_invoice WHERE application_id = @a1  AND invoice_type = 'tuition_deposit');
SET @dep_a4  = (SELECT invoice_id FROM fee_invoice WHERE application_id = @a4  AND invoice_type = 'tuition_deposit');
SET @dep_a10 = (SELECT invoice_id FROM fee_invoice WHERE application_id = @a10 AND invoice_type = 'tuition_deposit');
SET @dep_a25 = (SELECT invoice_id FROM fee_invoice WHERE application_id = @a25 AND invoice_type = 'tuition_deposit');
SET @dep_a31 = (SELECT invoice_id FROM fee_invoice WHERE application_id = @a31 AND invoice_type = 'tuition_deposit');

CALL sp_record_payment(@dep_a1,  2100.00, 'card',          'PAY-2026-0101', @pay6);
CALL sp_record_payment(@dep_a10, 1200.00, 'bank_transfer', 'PAY-2026-0102', @pay7);
CALL sp_record_payment(@dep_a25, 650.00,  'card',          'PAY-2026-0103', @pay8);
CALL sp_record_payment(@dep_a31, 1800.00, 'bank_transfer', 'PAY-2026-0104', @pay9);
CALL sp_record_payment(@dep_a4,  500.00,  'cash',          'PAY-2026-0105', @pay10);

SET @en1 = (SELECT enrolment_id FROM enrolment WHERE application_id = @a1);
SET @en2 = (SELECT enrolment_id FROM enrolment WHERE application_id = @a4);
SET @en3 = (SELECT enrolment_id FROM enrolment WHERE application_id = @a10);
SET @en6 = (SELECT enrolment_id FROM enrolment WHERE application_id = @a33);
SET @en7 = (SELECT enrolment_id FROM enrolment WHERE application_id = @a37);

CALL sp_register_course(@en1, (SELECT course_id FROM course WHERE course_code = 'CS1010'), @ses_cur, @r1);
CALL sp_register_course(@en1, (SELECT course_id FROM course WHERE course_code = 'CS1020'), @ses_cur, @r2);
CALL sp_register_course(@en1, (SELECT course_id FROM course WHERE course_code = 'CS1030'), @ses_cur, @r3);
CALL sp_register_course(@en1, (SELECT course_id FROM course WHERE course_code = 'CS1040'), @ses_cur, @r4);
CALL sp_register_course(@en2, (SELECT course_id FROM course WHERE course_code = 'ME1001'), @ses_cur, @r5);
CALL sp_register_course(@en2, (SELECT course_id FROM course WHERE course_code = 'ME1002'), @ses_cur, @r6);
CALL sp_register_course(@en2, (SELECT course_id FROM course WHERE course_code = 'ME1003'), @ses_cur, @r7);
CALL sp_register_course(@en3, (SELECT course_id FROM course WHERE course_code = 'AS1001'), @ses_cur, @r8);
CALL sp_register_course(@en3, (SELECT course_id FROM course WHERE course_code = 'AS1002'), @ses_cur, @r9);
CALL sp_register_course(@en6, (SELECT course_id FROM course WHERE course_code = 'CSC1015'), @ses_cur, @r10);
CALL sp_register_course(@en6, (SELECT course_id FROM course WHERE course_code = 'MAM1000'), @ses_cur, @r11);
CALL sp_register_course(@en7, (SELECT course_id FROM course WHERE course_code = 'UGCS101'), @ses_cur, @r12);
CALL sp_register_course(@en7, (SELECT course_id FROM course WHERE course_code = 'UGCS102'), @ses_cur, @r13);
CALL sp_register_course(@en7, (SELECT course_id FROM course WHERE course_code = 'UGCS103'), @ses_cur, @r14);
CALL sp_drop_course(@r14);

-- ---------------------------------------------------------------------
-- SECTION 26: COMMUNITY POSTS, LIKES AND LOGIN ACTIVITY
-- ---------------------------------------------------------------------

INSERT INTO post (institution_id, title, body, audience) VALUES
    (@i_tcd,   'Open Day 2027',                      'Join us online to meet lecturers and explore our computing, law and science programmes.', 'public'),
    (@i_ut,    'Engineering Science scholarships',   'Entrance awards are available for outstanding international applicants.', 'public'),
    (@i_nuist, 'Welcome, international students!',   'Our English-taught programmes in atmospheric science and computing are open for applications.', 'public'),
    (@i_setu,  'Partner-university briefing',        'Internal briefing for approved institutions about credit transfer.', 'institutions'),
    (@i_tcd,   'Scholarship deadline reminder',      'Remember to attach your transcript before the deadline.', 'public'),
    (@i_ox,    'Admissions interviews',              'Shortlisted applicants will be invited to online interviews next month.', 'public'),
    (@i_ug,    'Orientation week',                   'New students are invited to orientation week before lectures begin.', 'public'),
    (@i_uct,   'Residence applications open',        'Apply for university residence once you have accepted your offer.', 'public'),
    (@i_tum,   'Tuition-free for international students', 'Most programmes charge only a small semester contribution.', 'public'),
    (@i_um,    'Virtual campus tour',                'Explore our campus and meet current students in a live session.', 'public');

INSERT INTO post_like (post_id, user_id)
VALUES (1, @s1), (1, @s2), (1, @s5), (2, @s9), (2, @s6), (3, @s2), (3, @s10), (3, @s5), (5, @s3),
       (6, @s8), (6, @s24), (7, @s1), (7, @s4), (8, @s26), (9, @s19), (9, @s22), (10, @s21), (10, @s29),
       (3, (SELECT user_id FROM institution WHERE institution_id = @i_tcd));

CALL sp_authenticate('ama.mensah@example.com',    SHA2('Pass@Ama1', 256),    '196.61.20.14',  @auth_result, @auth_user);
CALL sp_authenticate('kwame.boateng@example.com', SHA2('Pass@Kwame1', 256),  '196.61.20.31',  @auth_result, @auth_user);
CALL sp_authenticate('kwame.boateng@example.com', SHA2('WrongPass', 256),    '196.61.20.31',  @auth_result, @auth_user);
CALL sp_authenticate('li.wei@example.com',        SHA2('Pass@Li1', 256),     '202.119.48.10', @auth_result, @auth_user);
CALL sp_authenticate('unknown.person@example.com',SHA2('Guess', 256),        '203.0.113.77',  @auth_result, @auth_user);
CALL sp_mark_notifications_read(@s1);

-- ---------------------------------------------------------------------
-- SECTION 28: SELF-TEST SUITE
-- CALL sp_selftest();  attacks every business rule with an invalid
-- operation and verifies integrity invariants. Rejected operations leave
-- the data unchanged, so the suite can be run repeatedly.
-- ---------------------------------------------------------------------

DELIMITER $$

CREATE PROCEDURE sp_selftest()
BEGIN
    DECLARE v_msg TEXT DEFAULT '';

    DROP TEMPORARY TABLE IF EXISTS t_results;
    CREATE TEMPORARY TABLE t_results (
        test_no   INT AUTO_INCREMENT PRIMARY KEY,
        category  VARCHAR(20),
        test_name VARCHAR(140),
        expected  VARCHAR(90),
        actual    VARCHAR(255),
        result    VARCHAR(4)
    ) ENGINE = InnoDB;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Eligibility', 'Ineligible student (school average 83 < 85) cannot apply to LLB Law at Trinity', 'error: not eligible', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%not eligible%', 'PASS', 'FAIL'));
        END;
        CALL sp_submit_application((SELECT user_id FROM app_user WHERE email='elena.fischer@example.com'), 3, 'test', @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Eligibility', 'Ineligible student (school average 83 < 85) cannot apply to LLB Law at Trinity', 'error: not eligible', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Eligibility', 'Duplicate application to the same programme is refused', 'error: already applied', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%already applied%', 'PASS', 'FAIL'));
        END;
        CALL sp_submit_application((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), 1, 'test', @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Eligibility', 'Duplicate application to the same programme is refused', 'error: already applied', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Eligibility', 'Student with a missing qualification (no IELTS) is not eligible', 'error: not eligible', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%not eligible%', 'PASS', 'FAIL'));
        END;
        CALL sp_submit_application((SELECT user_id FROM app_user WHERE email='mohamed.hassan@example.com'), 1, 'test', @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Eligibility', 'Student with a missing qualification (no IELTS) is not eligible', 'error: not eligible', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Workflow', 'Illegal status jump rejected -> offered is refused', 'error: Invalid status transition', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Invalid status transition%', 'PASS', 'FAIL'));
        END;
        UPDATE application SET status = 'offered' WHERE student_id = (SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com') AND programme_id = 1;
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Workflow', 'Illegal status jump rejected -> offered is refused', 'error: Invalid status transition', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Workflow', 'An application cannot be moved to another programme', 'error: cannot be moved', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%cannot be moved%', 'PASS', 'FAIL'));
        END;
        UPDATE application SET programme_id = 2 WHERE student_id = (SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id = 1;
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Workflow', 'An application cannot be moved to another programme', 'error: cannot be moved', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Workflow', 'A non-draft application cannot be deleted', 'error: Only draft', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Only draft%', 'PASS', 'FAIL'));
        END;
        DELETE FROM application WHERE student_id = (SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id = 1;
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Workflow', 'A non-draft application cannot be deleted', 'error: Only draft', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Workflow', 'Only an accepted application can be enrolled', 'error: Only accepted', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Only accepted%', 'PASS', 'FAIL'));
        END;
        CALL sp_enrol_student((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='li.wei@example.com') AND programme_id=8), (SELECT session_id FROM academic_session WHERE is_current = 1), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Workflow', 'Only an accepted application can be enrolled', 'error: Only accepted', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Workflow', 'Enrolment into an unknown academic session is refused', 'error: Academic session not found', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Academic session not found%', 'PASS', 'FAIL'));
        END;
        CALL sp_enrol_student((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='li.wei@example.com') AND programme_id=2), 9999, @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Workflow', 'Enrolment into an unknown academic session is refused', 'error: Academic session not found', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Workflow', 'An enrolled application cannot be withdrawn', 'error: Invalid status transition', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Invalid status transition%', 'PASS', 'FAIL'));
        END;
        CALL sp_withdraw_application((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1), 'test');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Workflow', 'An enrolled application cannot be withdrawn', 'error: Invalid status transition', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Qualification score above the scale maximum (IELTS 12) is refused', 'error: exceeds the maximum', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%exceeds the maximum%', 'PASS', 'FAIL'));
        END;
        CALL sp_add_qualification((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), 4, 12.0, 2025);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Qualification score above the scale maximum (IELTS 12) is refused', 'error: exceeds the maximum', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Under-age registration is refused', 'error: at least 15', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%at least 15%', 'PASS', 'FAIL'));
        END;
        CALL sp_register_student('kid@example.com', SHA2('x',256), 'Tiny', 'Tim', DATE_SUB(CURDATE(), INTERVAL 10 YEAR), 'male', NULL, 1, 1, 1, @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Under-age registration is refused', 'error: at least 15', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Duplicate e-mail address is refused (UNIQUE constraint)', 'error: Duplicate entry', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Duplicate entry%', 'PASS', 'FAIL'));
        END;
        CALL sp_register_guest('ama.mensah@example.com', SHA2('x',256), 'Clone', 1, @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Duplicate e-mail address is refused (UNIQUE constraint)', 'error: Duplicate entry', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Malformed e-mail address is refused (CHECK constraint)', 'error: ck_app_user_email', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%ck_app_user_email%', 'PASS', 'FAIL'));
        END;
        INSERT INTO app_user (email, password_hash, role_id) VALUES ('not-an-email', SHA2('x',256), 2);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Malformed e-mail address is refused (CHECK constraint)', 'error: ck_app_user_email', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Forbidden file type is refused (CHECK constraint)', 'error: ck_doc_mime', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%ck_doc_mime%', 'PASS', 'FAIL'));
        END;
        INSERT INTO student_document (student_id, doc_type_id, file_name, file_path, mime_type, file_size_kb) VALUES ((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), 1, 'x.exe', 'p', 'application/x-msdownload', 10);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Forbidden file type is refused (CHECK constraint)', 'error: ck_doc_mime', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Changing a date of birth to an under-age value is refused', 'error: at least 15', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%at least 15%', 'PASS', 'FAIL'));
        END;
        UPDATE student SET date_of_birth = DATE_SUB(CURDATE(), INTERVAL 5 YEAR) WHERE student_id = (SELECT user_id FROM app_user WHERE email='ama.mensah@example.com');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Changing a date of birth to an under-age value is refused', 'error: at least 15', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'A requirement above the scale maximum is refused', 'error: exceeds the maximum', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%exceeds the maximum%', 'PASS', 'FAIL'));
        END;
        INSERT INTO programme_requirement (programme_id, qual_type_id, min_score) VALUES (6, 4, 12.0);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'A requirement above the scale maximum is refused', 'error: exceeds the maximum', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Seats cannot be reduced below the number already enrolled', 'error: Seats cannot be reduced', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Seats cannot be reduced%', 'PASS', 'FAIL'));
        END;
        UPDATE programme SET seats = 0 WHERE programme_id = 1;
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Seats cannot be reduced below the number already enrolled', 'error: Seats cannot be reduced', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Validation', 'Overlapping academic sessions are refused', 'error: must not overlap', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%must not overlap%', 'PASS', 'FAIL'));
        END;
        CALL sp_create_academic_session('2027/2029', '2027-10-01', '2028-05-01', @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Validation', 'Overlapping academic sessions are refused', 'error: must not overlap', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Documents', 'A private document cannot be attached to an application', 'error: Private documents', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Private documents%', 'PASS', 'FAIL'));
        END;
        INSERT INTO application_document (application_id, document_id) SELECT (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1), document_id FROM student_document WHERE file_name = 'passport.jpg' AND student_id = (SELECT user_id FROM app_user WHERE email='ama.mensah@example.com');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Documents', 'A private document cannot be attached to an application', 'error: Private documents', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Documents', 'Another student''s document cannot be attached', 'error: owner', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%owner%', 'PASS', 'FAIL'));
        END;
        INSERT INTO application_document (application_id, document_id) SELECT (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1), document_id FROM student_document WHERE student_id = (SELECT user_id FROM app_user WHERE email='kwame.boateng@example.com') LIMIT 1;
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Documents', 'Another student''s document cannot be attached', 'error: owner', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Rewards', 'The coin balance cannot go negative', 'error: Insufficient coin balance', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Insufficient coin balance%', 'PASS', 'FAIL'));
        END;
        CALL sp_award_coins((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), -100000, 'overdraft test');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Rewards', 'The coin balance cannot go negative', 'error: Insufficient coin balance', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Community', 'Guests cannot like posts', 'error: Only active students', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Only active students%', 'PASS', 'FAIL'));
        END;
        INSERT INTO post_like (post_id, user_id) VALUES (1, (SELECT user_id FROM app_user WHERE email='explorer.one@example.com'));
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Community', 'Guests cannot like posts', 'error: Only active students', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Community', 'A user cannot like the same post twice (composite primary key)', 'error: Duplicate entry', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Duplicate entry%', 'PASS', 'FAIL'));
        END;
        INSERT INTO post_like (post_id, user_id) VALUES (1, (SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'));
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Community', 'A user cannot like the same post twice (composite primary key)', 'error: Duplicate entry', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Institutions', 'An unapproved institution cannot publish programmes', 'error: Only approved', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Only approved%', 'PASS', 'FAIL'));
        END;
        INSERT INTO programme (institution_id, programme_name, level_id, field_id, duration_years, tuition_fee, intake_month, seats, application_deadline) SELECT institution_id, 'Test', 3, 1, 3, 1000, 9, 10, DATE_ADD(CURDATE(), INTERVAL 30 DAY) FROM institution WHERE approval_status = 'pending' LIMIT 1;
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Institutions', 'An unapproved institution cannot publish programmes', 'error: Only approved', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Institutions', 'An unapproved institution cannot publish posts', 'error: Only approved institutions can publish posts', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Only approved institutions can publish posts%', 'PASS', 'FAIL'));
        END;
        INSERT INTO post (institution_id, title, body) SELECT institution_id, 'x', 'y' FROM institution WHERE approval_status = 'pending' LIMIT 1;
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Institutions', 'An unapproved institution cannot publish posts', 'error: Only approved institutions can publish posts', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Institutions', 'Non-administrators cannot approve institutions', 'error: administrator', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%administrator%', 'PASS', 'FAIL'));
        END;
        CALL sp_approve_institution((SELECT institution_id FROM institution WHERE approval_status = 'pending' LIMIT 1), (SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), 'approved');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Institutions', 'Non-administrators cannot approve institutions', 'error: administrator', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Exams', 'A student cannot be assigned an exam without an active application', 'error: no active application', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%no active application%', 'PASS', 'FAIL'));
        END;
        CALL sp_assign_exam(2, (SELECT user_id FROM app_user WHERE email='elena.fischer@example.com'));
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Exams', 'A student cannot be assigned an exam without an active application', 'error: no active application', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Exams', 'A second attempt at the same exam is blocked', 'error: Only one attempt', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Only one attempt%', 'PASS', 'FAIL'));
        END;
        CALL sp_start_attempt(1, (SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Exams', 'A second attempt at the same exam is blocked', 'error: Only one attempt', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Exams', 'Answers cannot be changed after grading', 'error: already closed', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%already closed%', 'PASS', 'FAIL'));
        END;
        CALL sp_save_answer(1, 1, 'A');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Exams', 'Answers cannot be changed after grading', 'error: already closed', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Exams', 'An answer cannot reference a question from another exam (trigger)', 'error: does not belong', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%does not belong%', 'PASS', 'FAIL'));
        END;
        INSERT INTO attempt_answer (attempt_id, question_id, chosen_option) VALUES (1, 10, 'A');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Exams', 'An answer cannot reference a question from another exam (trigger)', 'error: does not belong', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Exams', 'A finalised attempt cannot be graded twice', 'error: already been finalised', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%already been finalised%', 'PASS', 'FAIL'));
        END;
        CALL sp_grade_attempt(1, 'graded');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Exams', 'A finalised attempt cannot be graded twice', 'error: already been finalised', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'A payment above the outstanding balance is refused', 'error: exceeds the outstanding balance', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%exceeds the outstanding balance%', 'PASS', 'FAIL'));
        END;
        CALL sp_record_payment((SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com') AND programme_id=1) AND invoice_type='application_fee'), 40.00, 'card', 'TEST-REF-1', @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'A payment above the outstanding balance is refused', 'error: exceeds the outstanding balance', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'A fully paid invoice cannot receive more payments', 'error: already settled', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%already settled%', 'PASS', 'FAIL'));
        END;
        CALL sp_record_payment((SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1) AND invoice_type='application_fee'), 1.00, 'card', 'TEST-REF-2', @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'A fully paid invoice cannot receive more payments', 'error: already settled', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'A payment reference must be unique', 'error: Duplicate entry', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Duplicate entry%', 'PASS', 'FAIL'));
        END;
        CALL sp_record_payment((SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com') AND programme_id=1) AND invoice_type='application_fee'), 1.00, 'card', 'PAY-2026-0001', @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'A payment reference must be unique', 'error: Duplicate entry', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'A tuition invoice requires an accepted application', 'error: Tuition invoices require', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Tuition invoices require%', 'PASS', 'FAIL'));
        END;
        CALL sp_issue_invoice((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='li.wei@example.com') AND programme_id=8), 'tuition', 100.00, 'GBP', 10, @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'A tuition invoice requires an accepted application', 'error: Tuition invoices require', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'An invoice cannot be issued for a withdrawn application', 'error: closed applications', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%closed applications%', 'PASS', 'FAIL'));
        END;
        CALL sp_issue_invoice((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='liam.obrien@example.com') AND programme_id=6), 'application_fee', 50.00, 'EUR', 10, @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'An invoice cannot be issued for a withdrawn application', 'error: closed applications', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'A currency must be a three-letter ISO code', 'error: three-letter ISO code', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%three-letter ISO code%', 'PASS', 'FAIL'));
        END;
        CALL sp_issue_invoice((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1), 'application_fee', 50.00, 'eur', 10, @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'A currency must be a three-letter ISO code', 'error: three-letter ISO code', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'A negative invoice amount is refused', 'error: must be positive', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%must be positive%', 'PASS', 'FAIL'));
        END;
        CALL sp_issue_invoice((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1), 'application_fee', -5.00, 'EUR', 10, @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'A negative invoice amount is refused', 'error: must be positive', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Finance', 'An invoice that has payments cannot be cancelled', 'error: cannot be cancelled', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%cannot be cancelled%', 'PASS', 'FAIL'));
        END;
        CALL sp_cancel_invoice((SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com') AND programme_id=1) AND invoice_type='application_fee'), 'test');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Finance', 'An invoice that has payments cannot be cancelled', 'error: cannot be cancelled', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Scholarships', 'A student below the scholarship threshold is refused', 'error: threshold not met', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%threshold not met%', 'PASS', 'FAIL'));
        END;
        CALL sp_apply_scholarship((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com') AND programme_id=1), (SELECT scholarship_id FROM scholarship WHERE scholarship_name = 'Global Excellence Award'), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Scholarships', 'A student below the scholarship threshold is refused', 'error: threshold not met', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Scholarships', 'A scholarship cannot be applied for through another institution', 'error: different institutions', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%different institutions%', 'PASS', 'FAIL'));
        END;
        CALL sp_apply_scholarship((SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1), (SELECT scholarship_id FROM scholarship WHERE scholarship_name = 'STEM Access Bursary'), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Scholarships', 'A scholarship cannot be applied for through another institution', 'error: different institutions', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Scholarships', 'Awards cannot exceed the seats of a scholarship', 'error: No scholarship awards left', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%No scholarship awards left%', 'PASS', 'FAIL'));
        END;
        CALL sp_decide_scholarship((SELECT sa_id FROM scholarship_application WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='li.wei@example.com') AND programme_id=8)), 'awarded', 'test');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Scholarships', 'Awards cannot exceed the seats of a scholarship', 'error: No scholarship awards left', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Scholarships', 'A declined scholarship application cannot be awarded later', 'error: Invalid scholarship decision', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Invalid scholarship decision%', 'PASS', 'FAIL'));
        END;
        CALL sp_decide_scholarship((SELECT sa_id FROM scholarship_application WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='kwame.boateng@example.com') AND programme_id=14)), 'awarded', 'test');
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Scholarships', 'A declined scholarship application cannot be awarded later', 'error: Invalid scholarship decision', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Courses', 'The 30-credit limit per session is enforced', 'error: Credit limit', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Credit limit%', 'PASS', 'FAIL'));
        END;
        CALL sp_register_course((SELECT enrolment_id FROM enrolment WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1)), (SELECT course_id FROM course WHERE course_code = 'CS1050'), (SELECT session_id FROM academic_session WHERE is_current = 1), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Courses', 'The 30-credit limit per session is enforced', 'error: Credit limit', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Courses', 'A course from another programme cannot be registered', 'error: does not belong to the enrolled programme', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%does not belong to the enrolled programme%', 'PASS', 'FAIL'));
        END;
        CALL sp_register_course((SELECT enrolment_id FROM enrolment WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='kwame.boateng@example.com') AND programme_id=5)), (SELECT course_id FROM course WHERE course_code = 'CS1050'), (SELECT session_id FROM academic_session WHERE is_current = 1), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Courses', 'A course from another programme cannot be registered', 'error: does not belong to the enrolled programme', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Courses', 'Registering twice for the same course is refused', 'error: Already registered', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Already registered%', 'PASS', 'FAIL'));
        END;
        CALL sp_register_course((SELECT enrolment_id FROM enrolment WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='kwame.boateng@example.com') AND programme_id=5)), (SELECT course_id FROM course WHERE course_code = 'ME1001'), (SELECT session_id FROM academic_session WHERE is_current = 1), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Courses', 'Registering twice for the same course is refused', 'error: Already registered', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Courses', 'Dropping a course that is not registered is refused', 'error: No active registration', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%No active registration%', 'PASS', 'FAIL'));
        END;
        CALL sp_drop_course(999999);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Courses', 'Dropping a course that is not registered is refused', 'error: No active registration', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Accounts', 'An unknown verification token is refused', 'error: Invalid verification token', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Invalid verification token%', 'PASS', 'FAIL'));
        END;
        CALL sp_confirm_email(SHA2('nothing', 256));
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Accounts', 'An unknown verification token is refused', 'error: Invalid verification token', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Accounts', 'A verified address cannot request another token', 'error: already verified', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%already verified%', 'PASS', 'FAIL'));
        END;
        CALL sp_issue_verification_token((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), @x);
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Accounts', 'A verified address cannot request another token', 'error: already verified', 'NO ERROR RAISED', 'FAIL');
    END;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
            INSERT INTO t_results (category, test_name, expected, actual, result)
            VALUES ('Accounts', 'A password change with a wrong current password is refused', 'error: Current password is incorrect', LEFT(v_msg, 255),
                    IF(v_msg LIKE '%Current password is incorrect%', 'PASS', 'FAIL'));
        END;
        CALL sp_change_password((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), SHA2('wrong', 256), SHA2('new', 256));
        INSERT INTO t_results (category, test_name, expected, actual, result)
        VALUES ('Accounts', 'A password change with a wrong current password is refused', 'error: Current password is incorrect', 'NO ERROR RAISED', 'FAIL');
    END;

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'fn_is_eligible(Ama Mensah, BSc Computer Science at Trinity) = 1', '1', CAST(fn_is_eligible((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), 1) AS CHAR),
           IF(CAST(fn_is_eligible((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), 1) AS CHAR) = '1', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'fn_is_eligible(Elena Fischer, LLB Law at Trinity) = 0', '0', CAST(fn_is_eligible((SELECT user_id FROM app_user WHERE email='elena.fischer@example.com'), 3) AS CHAR),
           IF(CAST(fn_is_eligible((SELECT user_id FROM app_user WHERE email='elena.fischer@example.com'), 3) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'fn_grade_letter(80) = ''A'' and fn_grade_letter(49.99) = ''F''', 'A-F', CAST(CONCAT(fn_grade_letter(80), '-', fn_grade_letter(49.99)) AS CHAR),
           IF(CAST(CONCAT(fn_grade_letter(80), '-', fn_grade_letter(49.99)) AS CHAR) = 'A-F', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'Exam score of Ama Mensah is 80.00 (4 of 5 correct)', '80.00', CAST((SELECT score FROM exam_attempt WHERE attempt_id = 1) AS CHAR),
           IF(CAST((SELECT score FROM exam_attempt WHERE attempt_id = 1) AS CHAR) = '80.00', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'fn_seats_remaining(BSc Computer Science at Trinity) = 119', '119', CAST(fn_seats_remaining(1) AS CHAR),
           IF(CAST(fn_seats_remaining(1) AS CHAR) = '119', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'fn_invoice_balance of the part-paid application fee is 30.00', '30.00', CAST(fn_invoice_balance((SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com') AND programme_id=1) AND invoice_type='application_fee')) AS CHAR),
           IF(CAST(fn_invoice_balance((SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com') AND programme_id=1) AND invoice_type='application_fee')) AS CHAR) = '30.00', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'fn_student_outstanding(Chidi Okafor, EUR) = 30.00', '30.00', CAST(fn_student_outstanding((SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com'), 'EUR') AS CHAR),
           IF(CAST(fn_student_outstanding((SELECT user_id FROM app_user WHERE email='chidi.okafor@example.com'), 'EUR') AS CHAR) = '30.00', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Logic', 'Ama Mensah has registered for the full 30 credits', '30', CAST(fn_course_load((SELECT enrolment_id FROM enrolment WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1)), (SELECT session_id FROM academic_session WHERE is_current = 1)) AS CHAR),
           IF(CAST(fn_course_load((SELECT enrolment_id FROM enrolment WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1)), (SELECT session_id FROM academic_session WHERE is_current = 1)) AS CHAR) = '30', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Finance', 'The deposit invoice of Ama Mensah is 10% of tuition and fully paid', '2100.00-paid', CAST((SELECT CONCAT(amount, '-', status) FROM fee_invoice WHERE invoice_id = (SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1) AND invoice_type='tuition_deposit')) AS CHAR),
           IF(CAST((SELECT CONCAT(amount, '-', status) FROM fee_invoice WHERE invoice_id = (SELECT invoice_id FROM fee_invoice WHERE application_id=(SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='ama.mensah@example.com') AND programme_id=1) AND invoice_type='tuition_deposit')) AS CHAR) = '2100.00-paid', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Finance', 'Withdrawing an application cancelled its unpaid invoice', 'cancelled', CAST((SELECT status FROM fee_invoice WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='liam.obrien@example.com') AND programme_id=6)) AS CHAR),
           IF(CAST((SELECT status FROM fee_invoice WHERE application_id = (SELECT application_id FROM application WHERE student_id=(SELECT user_id FROM app_user WHERE email='liam.obrien@example.com') AND programme_id=6)) AS CHAR) = 'cancelled', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Finance', 'No invoice is marked paid while a balance remains (violations)', '0', CAST((SELECT COUNT(*) FROM fee_invoice i WHERE i.status = 'paid' AND fn_invoice_balance(i.invoice_id) <> 0) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM fee_invoice i WHERE i.status = 'paid' AND fn_invoice_balance(i.invoice_id) <> 0) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Finance', 'No invoice has been paid beyond its amount (violations)', '0', CAST((SELECT COUNT(*) FROM fee_invoice i WHERE (SELECT COALESCE(SUM(amount), 0) FROM payment p WHERE p.invoice_id = i.invoice_id) > i.amount) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM fee_invoice i WHERE (SELECT COALESCE(SUM(amount), 0) FROM payment p WHERE p.invoice_id = i.invoice_id) > i.amount) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Finance', 'The overdue invoice is flagged as overdue', 'overdue', CAST((SELECT status FROM fee_invoice WHERE status = 'overdue' LIMIT 1) AS CHAR),
           IF(CAST((SELECT status FROM fee_invoice WHERE status = 'overdue' LIMIT 1) AS CHAR) = 'overdue', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'post.like_count equals the real number of likes for every post (mismatches)', '0', CAST((SELECT COUNT(*) FROM post p WHERE p.like_count <> (SELECT COUNT(*) FROM post_like l WHERE l.post_id = p.post_id)) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM post p WHERE p.like_count <> (SELECT COUNT(*) FROM post_like l WHERE l.post_id = p.post_id)) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'student.coin_balance equals the sum of the coin ledger (mismatches)', '0', CAST((SELECT COUNT(*) FROM student s WHERE s.coin_balance <> (SELECT COALESCE(SUM(amount), 0) FROM coin_transaction c WHERE c.student_id = s.student_id)) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM student s WHERE s.coin_balance <> (SELECT COALESCE(SUM(amount), 0) FROM coin_transaction c WHERE c.student_id = s.student_id)) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'Every application has at least one status-history row (missing)', '0', CAST((SELECT COUNT(*) FROM application a WHERE NOT EXISTS (SELECT 1 FROM application_status_history h WHERE h.application_id = a.application_id)) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM application a WHERE NOT EXISTS (SELECT 1 FROM application_status_history h WHERE h.application_id = a.application_id)) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'Enrolled applications and enrolment rows agree (difference)', '0', CAST((SELECT ABS((SELECT COUNT(*) FROM application WHERE status = 'enrolled') - (SELECT COUNT(*) FROM enrolment))) AS CHAR),
           IF(CAST((SELECT ABS((SELECT COUNT(*) FROM application WHERE status = 'enrolled') - (SELECT COUNT(*) FROM enrolment))) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'No programme has more enrolments than seats (overbooked)', '0', CAST((SELECT COUNT(*) FROM programme p WHERE fn_seats_remaining(p.programme_id) < 0) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM programme p WHERE fn_seats_remaining(p.programme_id) < 0) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'No scholarship has more awards than seats (overbooked)', '0', CAST((SELECT COUNT(*) FROM scholarship s WHERE (SELECT COUNT(*) FROM scholarship_application a WHERE a.scholarship_id = s.scholarship_id AND a.status = 'awarded') > s.seats) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM scholarship s WHERE (SELECT COUNT(*) FROM scholarship_application a WHERE a.scholarship_id = s.scholarship_id AND a.status = 'awarded') > s.seats) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'Failed registrations left no orphan accounts (user without profile)', '0', CAST((SELECT COUNT(*) FROM app_user u JOIN role r ON r.role_id = u.role_id WHERE (r.role_name = 'student' AND NOT EXISTS (SELECT 1 FROM student s WHERE s.student_id = u.user_id)) OR (r.role_name = 'guest' AND NOT EXISTS (SELECT 1 FROM guest_profile g WHERE g.guest_id = u.user_id))) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM app_user u JOIN role r ON r.role_id = u.role_id WHERE (r.role_name = 'student' AND NOT EXISTS (SELECT 1 FROM student s WHERE s.student_id = u.user_id)) OR (r.role_name = 'guest' AND NOT EXISTS (SELECT 1 FROM guest_profile g WHERE g.guest_id = u.user_id))) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'Every matriculation number has the format SEyyyy-iii-nnnnn (violations)', '0', CAST((SELECT COUNT(*) FROM enrolment WHERE matric_number NOT REGEXP '^SE[0-9]{4}-[0-9]{3}-[0-9]{5}$') AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM enrolment WHERE matric_number NOT REGEXP '^SE[0-9]{4}-[0-9]{3}-[0-9]{5}$') AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'Every programme is linked to a department (unlinked)', '0', CAST((SELECT COUNT(*) FROM programme WHERE department_id IS NULL) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM programme WHERE department_id IS NULL) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'Exactly one academic session is current', '1', CAST((SELECT COUNT(*) FROM academic_session WHERE is_current = 1) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM academic_session WHERE is_current = 1) AS CHAR) = '1', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Integrity', 'Every enrolled application produced a status notification (missing)', '0', CAST((SELECT COUNT(*) FROM application a WHERE a.status = 'enrolled' AND NOT EXISTS (SELECT 1 FROM notification n WHERE n.user_id = a.student_id AND n.category = 'application')) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM application a WHERE a.status = 'enrolled' AND NOT EXISTS (SELECT 1 FROM notification n WHERE n.user_id = a.student_id AND n.category = 'application')) AS CHAR) = '0', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Audit', 'Institution approvals were written to the audit log (9 expected)', '9', CAST((SELECT COUNT(*) FROM audit_log WHERE table_name = 'institution' AND action_type = 'APPROVAL_CHANGE') AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM audit_log WHERE table_name = 'institution' AND action_type = 'APPROVAL_CHANGE') AS CHAR) = '9', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Audit', 'Scholarship decisions were audited (6 expected)', '6', CAST((SELECT COUNT(*) FROM audit_log WHERE table_name = 'scholarship_application') AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM audit_log WHERE table_name = 'scholarship_application') AS CHAR) = '6', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Security', 'Three e-mail verification tokens were consumed', '3', CAST((SELECT COUNT(*) FROM email_verification WHERE used_at IS NOT NULL) AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM email_verification WHERE used_at IS NOT NULL) AS CHAR) = '3', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Security', 'Login attempts were logged (3 successes, 2 failures)', '3-2', CAST((SELECT CONCAT(SUM(success = 1), '-', SUM(success = 0)) FROM login_log) AS CHAR),
           IF(CAST((SELECT CONCAT(SUM(success = 1), '-', SUM(success = 0)) FROM login_log) AS CHAR) = '3-2', 'PASS', 'FAIL');

    INSERT INTO t_results (category, test_name, expected, actual, result)
    SELECT 'Security', 'Role-based database accounts exist (admin, student, institution, guest, finance)', '5', CAST((SELECT COUNT(*) FROM mysql.user WHERE user LIKE 'enrol\\_%' AND host = 'localhost') AS CHAR),
           IF(CAST((SELECT COUNT(*) FROM mysql.user WHERE user LIKE 'enrol\\_%' AND host = 'localhost') AS CHAR) = '5', 'PASS', 'FAIL');

    SELECT test_no, category, test_name, expected, actual, result
      FROM t_results
     ORDER BY test_no;

    SELECT SUM(result = 'PASS') AS passed,
           SUM(result = 'FAIL') AS failed,
           COUNT(*)             AS total_tests
      FROM t_results;

    DROP TEMPORARY TABLE t_results;
END$$

DELIMITER ;

-- ---------------------------------------------------------------------
-- BUILD SUMMARY
-- ---------------------------------------------------------------------

SELECT 'Student Enrolment database created successfully' AS message,
       (SELECT COUNT(*) FROM information_schema.tables   WHERE table_schema = 'student_enrolment_db' AND table_type = 'BASE TABLE') AS tables_created,
       (SELECT COUNT(*) FROM information_schema.tables   WHERE table_schema = 'student_enrolment_db' AND table_type = 'VIEW')       AS views_created,
       (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema = 'student_enrolment_db') AS routines_created,
       (SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema = 'student_enrolment_db') AS triggers_created,
       (SELECT COUNT(*) FROM information_schema.events   WHERE event_schema   = 'student_enrolment_db') AS events_created;

-- Next step: CALL sp_selftest();
