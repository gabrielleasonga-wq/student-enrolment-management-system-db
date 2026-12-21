# Data Dictionary - Student Enrolment Management System

**Project authors:** Gabriel Asonga (202453083002) and Derrick Kwakye (202453083003).

Database `student_enrolment_db` (MySQL 8.0, InnoDB, utf8mb4). Generated directly from `information_schema` of a fresh build of `sql/Student_Enrolment_Database.sql`, so it matches the script exactly.

**40 tables, 243 columns, 55 foreign-key constraints spanning 56 foreign-key columns, row counts are those of the clean sample data (1,303 rows in total).**

Legend: **PK** primary key, **FK** foreign key (with ON DELETE rule), **UQ** unique, **NN** NOT NULL. Types are exactly as created by the script.

## Contents

**Reference data**: [role](#role), [country](#country), [education_level](#education_level), [field_of_study](#field_of_study), [qualification_type](#qualification_type), [document_type](#document_type), [academic_session](#academic_session)

**Accounts and security**: [app_user](#app_user), [email_verification](#email_verification), [login_log](#login_log), [guest_profile](#guest_profile)

**Students**: [student](#student), [student_qualification](#student_qualification), [student_target_country](#student_target_country), [student_document](#student_document)

**Institutions and programmes**: [institution](#institution), [faculty](#faculty), [department](#department), [programme](#programme), [programme_requirement](#programme_requirement), [course](#course)

**Applications and enrolment**: [application](#application), [application_document](#application_document), [application_status_history](#application_status_history), [enrolment](#enrolment), [course_registration](#course_registration)

**Finance and scholarships**: [fee_invoice](#fee_invoice), [payment](#payment), [scholarship](#scholarship), [scholarship_application](#scholarship_application)

**Exams, community and audit**: [exam](#exam), [exam_question](#exam_question), [exam_assignment](#exam_assignment), [exam_attempt](#exam_attempt), [attempt_answer](#attempt_answer), [post](#post), [post_like](#post_like), [coin_transaction](#coin_transaction), [notification](#notification), [audit_log](#audit_log)


---
## Reference data


### role

**Purpose:** Lookup of the five application roles (guest, student, institution, finance, admin).  
**Sample rows:** 4 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `role_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `role_id` | `tinyint unsigned` | Y | auto_increment | PK | Role identifier. |
| 2 | `role_name` | `varchar(20)` | Y |  | UQ | Role name. |
| 3 | `description` | `varchar(150)` | Y |  |  | Free-text description. |

**Indexes:** `uq_role_name` (role_name; unique)

### country

**Purpose:** Lookup of countries with ISO code and region.  
**Sample rows:** 45 &nbsp;|&nbsp; **Columns:** 4 &nbsp;|&nbsp; **Primary key:** `country_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `country_id` | `smallint unsigned` | Y | auto_increment | PK | Country identifier. |
| 2 | `iso_code` | `char(2)` | Y |  | UQ | Two-letter ISO 3166 code (unique). |
| 3 | `country_name` | `varchar(80)` | Y |  | UQ | Country name (unique). |
| 4 | `region` | `varchar(40)` | Y |  |  | World region. |

**Indexes:** `uq_country_iso` (iso_code; unique); `uq_country_name` (country_name; unique)

### education_level

**Purpose:** Lookup of education levels (e.g. high school, bachelor) with a rank order.  
**Sample rows:** 5 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `level_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `level_id` | `tinyint unsigned` | Y | auto_increment | PK | Education level identifier. |
| 2 | `level_name` | `varchar(40)` | Y |  | UQ | Education level name. |
| 3 | `rank_order` | `tinyint unsigned` | Y |  | UQ | Numeric order used to compare levels. |

**Indexes:** `uq_level_name` (level_name; unique); `uq_level_rank` (rank_order; unique)

### field_of_study

**Purpose:** Lookup of academic fields (e.g. engineering, business).  
**Sample rows:** 15 &nbsp;|&nbsp; **Columns:** 2 &nbsp;|&nbsp; **Primary key:** `field_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `field_id` | `smallint unsigned` | Y | auto_increment | PK | Field of study identifier. |
| 2 | `field_name` | `varchar(80)` | Y |  | UQ | Field of study name. |

**Indexes:** `uq_field_name` (field_name; unique)

### qualification_type

**Purpose:** Catalogue of qualification kinds (IELTS, high-school average, ...) with their valid maximum score.  
**Sample rows:** 10 &nbsp;|&nbsp; **Columns:** 4 &nbsp;|&nbsp; **Primary key:** `qual_type_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `qual_type_id` | `smallint unsigned` | Y | auto_increment | PK | Qualification type identifier. |
| 2 | `qual_name` | `varchar(80)` | Y |  | UQ | Qualification name. |
| 3 | `max_score` | `decimal(6,2)` | Y |  |  | Highest possible score. |
| 4 | `description` | `varchar(200)` |  |  |  | What the qualification measures. |

**CHECK constraints:** `ck_qual_max`: `(max_score > 0)`  
**Indexes:** `uq_qual_name` (qual_name; unique)

### document_type

**Purpose:** Lookup of document kinds a student can upload (passport, transcript, ...).  
**Sample rows:** 8 &nbsp;|&nbsp; **Columns:** 2 &nbsp;|&nbsp; **Primary key:** `doc_type_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `doc_type_id` | `tinyint unsigned` | Y | auto_increment | PK | Document type identifier. |
| 2 | `type_name` | `varchar(50)` | Y |  | UQ | Document type name. |

**Indexes:** `uq_document_type` (type_name; unique)

### academic_session

**Purpose:** Academic sessions (e.g. 2027/2028); exactly one is marked current.  
**Sample rows:** 3 &nbsp;|&nbsp; **Columns:** 5 &nbsp;|&nbsp; **Primary key:** `session_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `session_id` | `smallint unsigned` | Y | auto_increment | PK | Academic session identifier. |
| 2 | `session_label` | `varchar(9)` | Y |  | UQ | Session label such as 2027/2028. |
| 3 | `start_date` | `date` | Y |  |  | First day of the session. |
| 4 | `end_date` | `date` | Y |  |  | Last day of the session. |
| 5 | `is_current` | `tinyint(1)` | Y | default 0 |  | 1 if this is the current session (only one allowed). |

**CHECK constraints:** `ck_session_dates`: `(end_date > start_date)`; `ck_session_label`: `regexp_like(session_label,'^[0-9]{4}/[0-9]{4}$')`  
**Indexes:** `uq_session_label` (session_label; unique)

---
## Accounts and security


### app_user

**Purpose:** Login account for every person or organisation: e-mail, password hash, role, status, lockout state.  
**Sample rows:** 44 &nbsp;|&nbsp; **Columns:** 10 &nbsp;|&nbsp; **Primary key:** `user_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `user_id` | `int unsigned` | Y | auto_increment | PK | Account identifier (primary key). |
| 2 | `email` | `varchar(120)` | Y |  | UQ | E-mail address used to log in (unique). |
| 3 | `password_hash` | `char(64)` | Y |  |  | SHA-256 hex digest of the password (demo; production should use bcrypt/Argon2). |
| 4 | `role_id` | `tinyint unsigned` | Y |  | FK → role.role_id (NO ACTION) | Role identifier. |
| 5 | `status` | `enum('pending','active','suspended','deleted')` | Y | default pending |  | Account state (new accounts start pending until the e-mail is verified). Values: pending, active, suspended, deleted. |
| 6 | `email_verified` | `tinyint(1)` | Y | default 0 |  | 1 once the e-mail address is confirmed. |
| 7 | `failed_login_count` | `tinyint unsigned` | Y | default 0 |  | Consecutive failed logins (reset on success). |
| 8 | `locked_until` | `datetime` |  |  |  | Account locked until this time after 5 failures. |
| 9 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |
| 10 | `last_login_at` | `datetime` |  |  |  | Time of the last successful login. |

**CHECK constraints:** `ck_app_user_email`: `regexp_like(email,'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')`  
**Indexes:** `idx_app_user_role_status` (role_id, status; index); `uq_app_user_email` (email; unique)

### email_verification

**Purpose:** One-time e-mail verification tokens; only the SHA-256 hash of the token is stored.  
**Sample rows:** 3 &nbsp;|&nbsp; **Columns:** 6 &nbsp;|&nbsp; **Primary key:** `verification_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `verification_id` | `int unsigned` | Y | auto_increment | PK | Verification token identifier. |
| 2 | `user_id` | `int unsigned` | Y |  | FK → app_user.user_id (CASCADE) | Account the token belongs to. |
| 3 | `token_hash` | `char(64)` | Y |  | UQ | SHA-256 hash of the e-mailed token (the token itself is never stored). |
| 4 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |
| 5 | `expires_at` | `datetime` | Y |  |  | Token expiry time. |
| 6 | `used_at` | `datetime` |  |  |  | Time the token was used (NULL = unused). |

**CHECK constraints:** `ck_verification_expiry`: `(expires_at > created_at)`  
**Indexes:** `idx_verification_expiry` (expires_at; index); `idx_verification_user` (user_id, used_at; index); `uq_verification_token` (token_hash; unique)

### login_log

**Purpose:** History of every login attempt (success or failure reason, IP address).  
**Sample rows:** 5 &nbsp;|&nbsp; **Columns:** 7 &nbsp;|&nbsp; **Primary key:** `log_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `log_id` | `bigint unsigned` | Y | auto_increment | PK | Log row identifier. |
| 2 | `user_id` | `int unsigned` |  |  | FK → app_user.user_id (SET NULL) | Matching account (NULL if the e-mail is unknown). |
| 3 | `email` | `varchar(120)` | Y |  |  | E-mail typed at login (kept even if unknown). |
| 4 | `success` | `tinyint(1)` | Y |  |  | 1 if the login succeeded. |
| 5 | `failure_reason` | `varchar(30)` |  |  |  | Why the login failed (invalid, locked, unverified, ...). |
| 6 | `ip_address` | `varchar(45)` |  |  |  | Client IP address. |
| 7 | `logged_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time of the log entry. |

**Indexes:** `idx_login_email_date` (email, logged_at; index); `idx_login_user_date` (user_id, logged_at; index)

### guest_profile

**Purpose:** Profile of a guest (prospective applicant) account.  
**Sample rows:** 3 &nbsp;|&nbsp; **Columns:** 4 &nbsp;|&nbsp; **Primary key:** `guest_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `guest_id` | `int unsigned` | Y |  | PK; FK → app_user.user_id (CASCADE) | Guest account identifier (equals app_user.user_id). |
| 2 | `display_name` | `varchar(60)` | Y |  |  | Public display name of the guest. |
| 3 | `interest_country_id` | `smallint unsigned` |  |  | FK → country.country_id (NO ACTION) | Country the guest is interested in. |
| 4 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |

**Indexes:** `fk_guest_country` (interest_country_id; index)

---
## Students


### student

**Purpose:** Student profile: personal data, country, education level, field and coin balance.  
**Sample rows:** 30 &nbsp;|&nbsp; **Columns:** 11 &nbsp;|&nbsp; **Primary key:** `student_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `student_id` | `int unsigned` | Y |  | PK; FK → app_user.user_id (CASCADE) | Student identifier (equals the student account user_id). |
| 2 | `first_name` | `varchar(60)` | Y |  |  | Given name. |
| 3 | `last_name` | `varchar(60)` | Y |  |  | Family name. |
| 4 | `date_of_birth` | `date` | Y |  |  | Date of birth (a trigger enforces a minimum age). |
| 5 | `gender` | `enum('female','male','other','undisclosed')` | Y | default undisclosed |  | Gender (may be undisclosed). Values: female, male, other, undisclosed. |
| 6 | `phone` | `varchar(25)` |  |  |  | Phone number. |
| 7 | `country_id` | `smallint unsigned` | Y |  | FK → country.country_id (NO ACTION) | Country identifier. |
| 8 | `education_level_id` | `tinyint unsigned` | Y |  | FK → education_level.level_id (NO ACTION) | Highest education level reached. |
| 9 | `field_id` | `smallint unsigned` |  |  | FK → field_of_study.field_id (NO ACTION) | Field of study identifier. |
| 10 | `coin_balance` | `int` | Y | default 0 |  | Reward-coin balance, maintained by trigger from coin_transaction. |
| 11 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |

**CHECK constraints:** `ck_student_coins`: `(coin_balance >= 0)`; `ck_student_phone`: `((phone is null) or regexp_like(phone,'^[+0-9 ()-]{7,25}$'))`  
**Indexes:** `fk_student_field` (field_id; index); `fk_student_level` (education_level_id; index); `idx_student_country` (country_id; index); `idx_student_name` (last_name, first_name; index)

### student_qualification

**Purpose:** Qualifications a student holds (type, score, year, verified flag).  
**Sample rows:** 79 &nbsp;|&nbsp; **Columns:** 6 &nbsp;|&nbsp; **Primary key:** `qualification_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `qualification_id` | `int unsigned` | Y | auto_increment | PK | Qualification row identifier. |
| 2 | `student_id` | `int unsigned` | Y |  | FK → student.student_id (CASCADE) | Student identifier (equals the student account user_id). |
| 3 | `qual_type_id` | `smallint unsigned` | Y |  | FK → qualification_type.qual_type_id (NO ACTION) | Qualification type identifier. |
| 4 | `score` | `decimal(6,2)` | Y |  |  | Score achieved (>= 0; the maximum for the qualification type is enforced by trigger). |
| 5 | `year_obtained` | `year` | Y |  |  | Year the qualification was obtained. |
| 6 | `verified` | `tinyint(1)` | Y | default 0 |  | 1 if verified by the institution/admin. |

**Composite unique keys:** `uq_student_qual` (student_id, qual_type_id)  
**CHECK constraints:** `ck_sq_score`: `(score >= 0)`  
**Indexes:** `idx_sq_qual_score` (qual_type_id, score; index); `uq_student_qual` (student_id, qual_type_id; unique)

### student_target_country

**Purpose:** Junction: countries a student wants to study in (many-to-many).  
**Sample rows:** 51 &nbsp;|&nbsp; **Columns:** 2 &nbsp;|&nbsp; **Primary key:** `student_id, country_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `student_id` | `int unsigned` | Y |  | PK; FK → student.student_id (CASCADE) | Student identifier (equals the student account user_id). |
| 2 | `country_id` | `smallint unsigned` | Y |  | PK; FK → country.country_id (NO ACTION) | Country identifier. |

**Indexes:** `fk_stc_country` (country_id; index)

### student_document

**Purpose:** Metadata of documents uploaded by a student (file path, type, size, sharing).  
**Sample rows:** 44 &nbsp;|&nbsp; **Columns:** 9 &nbsp;|&nbsp; **Primary key:** `document_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `document_id` | `int unsigned` | Y | auto_increment | PK | Document identifier. |
| 2 | `student_id` | `int unsigned` | Y |  | FK → student.student_id (CASCADE) | Student identifier (equals the student account user_id). |
| 3 | `doc_type_id` | `tinyint unsigned` | Y |  | FK → document_type.doc_type_id (NO ACTION) | Document type identifier. |
| 4 | `file_name` | `varchar(150)` | Y |  |  | Original file name. |
| 5 | `file_path` | `varchar(255)` | Y |  |  | Storage path of the file. |
| 6 | `mime_type` | `varchar(50)` | Y |  |  | MIME type of the file. |
| 7 | `file_size_kb` | `int unsigned` | Y |  |  | File size in kilobytes. |
| 8 | `sharing` | `enum('private','institutions','public')` | Y | default private |  | Who may see the document. Values: private, institutions, public. |
| 9 | `uploaded_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Upload time. |

**CHECK constraints:** `ck_doc_mime`: `(mime_type in ('application/pdf','image/jpeg','image/png'))`; `ck_doc_size`: `((file_size_kb > 0) and (file_size_kb <= 15360))`  
**Indexes:** `fk_doc_type` (doc_type_id; index); `idx_doc_student_sharing` (student_id, sharing; index)

---
## Institutions and programmes


### institution

**Purpose:** Universities: either a registered institution with an account or a directory-only entry; approval workflow.  
**Sample rows:** 42 &nbsp;|&nbsp; **Columns:** 13 &nbsp;|&nbsp; **Primary key:** `institution_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `institution_id` | `int unsigned` | Y | auto_increment | PK | Institution identifier. |
| 2 | `user_id` | `int unsigned` |  |  | FK → app_user.user_id (SET NULL); UQ | Institution account (NULL for directory-only listings). |
| 3 | `institution_name` | `varchar(200)` | Y |  |  | Official institution name. |
| 4 | `country_id` | `smallint unsigned` | Y |  | FK → country.country_id (NO ACTION) | Country identifier. |
| 5 | `city` | `varchar(80)` |  |  |  | City of the institution. |
| 6 | `website_url` | `varchar(200)` |  |  |  | Institution website. |
| 7 | `email_domain` | `varchar(100)` |  |  |  | Official e-mail domain used to verify the institution. |
| 8 | `institution_type` | `enum('public','private','other')` | Y | default public |  | Ownership type of the institution. Values: public, private, other. |
| 9 | `description` | `text` |  |  |  | Free-text description. |
| 10 | `approval_status` | `enum('listed','pending','approved','rejected')` | Y | default listed |  | Approval workflow state (listed = directory entry without an account). Values: listed, pending, approved, rejected. |
| 11 | `approved_by` | `int unsigned` |  |  | FK → app_user.user_id (SET NULL) | Admin account that decided the approval. |
| 12 | `approved_at` | `datetime` |  |  |  | Time of the approval decision. |
| 13 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |

**Composite unique keys:** `uq_institution_name_country` (institution_name, country_id)  
**Indexes:** `fk_institution_admin` (approved_by; index); `ftx_institution_search` (institution_name, city; FULLTEXT); `idx_institution_country_name` (country_id, institution_name; index); `idx_institution_status` (approval_status; index); `uq_institution_name_country` (institution_name, country_id; unique); `uq_institution_user` (user_id; unique)

### faculty

**Purpose:** Faculties of an institution.  
**Sample rows:** 36 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `faculty_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `faculty_id` | `int unsigned` | Y | auto_increment | PK | Faculty identifier. |
| 2 | `institution_id` | `int unsigned` | Y |  | FK → institution.institution_id (CASCADE) | Institution identifier. |
| 3 | `faculty_name` | `varchar(120)` | Y |  |  | Faculty name. |

**Composite unique keys:** `uq_faculty` (institution_id, faculty_name)  
**Indexes:** `uq_faculty` (institution_id, faculty_name; unique)

### department

**Purpose:** Departments of a faculty.  
**Sample rows:** 135 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `department_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `department_id` | `int unsigned` | Y | auto_increment | PK | Department identifier. |
| 2 | `faculty_id` | `int unsigned` | Y |  | FK → faculty.faculty_id (CASCADE) | Faculty identifier. |
| 3 | `department_name` | `varchar(120)` | Y |  |  | Department name. |

**Composite unique keys:** `uq_department` (faculty_id, department_name)  
**Indexes:** `uq_department` (faculty_id, department_name; unique)

### programme

**Purpose:** Study programmes offered by an institution: level, field, fee, seats, deadline.  
**Sample rows:** 42 &nbsp;|&nbsp; **Columns:** 14 &nbsp;|&nbsp; **Primary key:** `programme_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `programme_id` | `int unsigned` | Y | auto_increment | PK | Programme identifier. |
| 2 | `institution_id` | `int unsigned` | Y |  | FK → institution.institution_id (CASCADE) | Institution identifier. |
| 3 | `department_id` | `int unsigned` |  |  | FK → department.department_id (SET NULL) | Department identifier. |
| 4 | `programme_name` | `varchar(150)` | Y |  |  | Programme name. |
| 5 | `level_id` | `tinyint unsigned` | Y |  | FK → education_level.level_id (NO ACTION) | Education level identifier. |
| 6 | `field_id` | `smallint unsigned` | Y |  | FK → field_of_study.field_id (NO ACTION) | Field of study identifier. |
| 7 | `duration_years` | `decimal(3,1)` | Y |  |  | Length of the programme in years. |
| 8 | `tuition_fee` | `decimal(10,2)` | Y |  |  | Annual tuition fee. |
| 9 | `currency` | `char(3)` | Y | default USD |  | Currency of tuition_fee. |
| 10 | `intake_month` | `tinyint unsigned` | Y |  |  | Month the programme starts (1-12). |
| 11 | `seats` | `smallint unsigned` | Y |  |  | Places available (cannot go below enrolled students). |
| 12 | `application_deadline` | `date` | Y |  |  | Last day to apply. |
| 13 | `is_open` | `tinyint(1)` | Y | default 1 |  | 1 if applications are open. |
| 14 | `description` | `text` |  |  |  | Programme description. |

**Composite unique keys:** `uq_programme` (institution_id, programme_name, level_id)  
**CHECK constraints:** `ck_programme_duration`: `((duration_years > 0) and (duration_years <= 8))`; `ck_programme_fee`: `(tuition_fee >= 0)`; `ck_programme_month`: `(intake_month between 1 and 12)`; `ck_programme_seats`: `(seats > 0)`  
**Indexes:** `fk_programme_department` (department_id; index); `fk_programme_level` (level_id; index); `ftx_programme_name` (programme_name; FULLTEXT); `idx_programme_deadline` (is_open, application_deadline; index); `idx_programme_field_level` (field_id, level_id, is_open; index); `uq_programme` (institution_id, programme_name, level_id; unique)

### programme_requirement

**Purpose:** Entry requirement of a programme: qualification type and minimum score (data-driven eligibility rules).  
**Sample rows:** 95 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `programme_id, qual_type_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `programme_id` | `int unsigned` | Y |  | PK; FK → programme.programme_id (CASCADE) | Programme identifier. |
| 2 | `qual_type_id` | `smallint unsigned` | Y |  | PK; FK → qualification_type.qual_type_id (NO ACTION) | Qualification type identifier. |
| 3 | `min_score` | `decimal(6,2)` | Y |  |  | Minimum score required in that qualification. |

**CHECK constraints:** `ck_req_min`: `(min_score >= 0)`  
**Indexes:** `idx_req_qual` (qual_type_id, min_score; index)

### course

**Purpose:** Courses (modules) belonging to a programme.  
**Sample rows:** 37 &nbsp;|&nbsp; **Columns:** 8 &nbsp;|&nbsp; **Primary key:** `course_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `course_id` | `int unsigned` | Y | auto_increment | PK | Course identifier. |
| 2 | `programme_id` | `int unsigned` | Y |  | FK → programme.programme_id (CASCADE) | Programme identifier. |
| 3 | `course_code` | `varchar(12)` | Y |  |  | Course code (unique per programme). |
| 4 | `course_title` | `varchar(150)` | Y |  |  | Course title. |
| 5 | `credits` | `tinyint unsigned` | Y |  |  | Credit value of the course. |
| 6 | `study_year` | `tinyint unsigned` | Y |  |  | Year of study the course belongs to. |
| 7 | `semester` | `tinyint unsigned` | Y |  |  | Semester of the year (1-3). |
| 8 | `capacity` | `smallint unsigned` | Y | default 120 |  | Maximum registrations for the course. |

**Composite unique keys:** `uq_course_code` (programme_id, course_code)  
**CHECK constraints:** `ck_course_capacity`: `(capacity > 0)`; `ck_course_credits`: `(credits between 1 and 12)`; `ck_course_semester`: `(semester between 1 and 3)`; `ck_course_year`: `(study_year between 1 and 8)`  
**Indexes:** `idx_course_programme_term` (programme_id, study_year, semester; index); `uq_course_code` (programme_id, course_code; unique)

---
## Applications and enrolment


### application

**Purpose:** A student application to a programme with status workflow and decision.  
**Sample rows:** 40 &nbsp;|&nbsp; **Columns:** 10 &nbsp;|&nbsp; **Primary key:** `application_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `application_id` | `int unsigned` | Y | auto_increment | PK | Application identifier. |
| 2 | `student_id` | `int unsigned` | Y |  | FK → student.student_id (NO ACTION) | Student identifier (equals the student account user_id). |
| 3 | `programme_id` | `int unsigned` | Y |  | FK → programme.programme_id (NO ACTION) | Programme identifier. |
| 4 | `status` | `enum('draft','submitted','under_review','offered','rejected','accepted','declined','enrolled','withdrawn')` | Y | default draft |  | Application life cycle; the allowed transitions (draft→submitted→under_review→offered→accepted→enrolled, with rejected, declined and withdrawn as exits) are enforced by trigger. Values: draft, submitted, under_review, offered, rejected, accepted, declined, enrolled, withdrawn. |
| 5 | `statement` | `text` |  |  |  | Personal statement written by the applicant. |
| 6 | `submitted_at` | `datetime` |  |  |  | Time the application/attempt was submitted. |
| 7 | `decided_at` | `datetime` |  |  |  | Time a decision was recorded. |
| 8 | `decision_note` | `varchar(255)` |  |  |  | Free-text reason for the decision. |
| 9 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |
| 10 | `updated_at` | `datetime` | Y | default CURRENT_TIMESTAMP on update CURRENT_TIMESTAMP |  | Last update timestamp. |

**Composite unique keys:** `uq_application_student_programme` (student_id, programme_id)  
**Indexes:** `idx_application_programme` (programme_id, status; index); `idx_application_status_date` (status, submitted_at; index); `uq_application_student_programme` (student_id, programme_id; unique)

### application_document

**Purpose:** Junction: student documents attached to an application.  
**Sample rows:** 48 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `application_id, document_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `application_id` | `int unsigned` | Y |  | PK; FK → application.application_id (CASCADE) | Application identifier. |
| 2 | `document_id` | `int unsigned` | Y |  | PK; FK → student_document.document_id (CASCADE) | Document identifier. |
| 3 | `attached_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time the document was attached. |

**Indexes:** `fk_ad_document` (document_id; index)

### application_status_history

**Purpose:** Automatic history of every application status change (written by triggers).  
**Sample rows:** 108 &nbsp;|&nbsp; **Columns:** 6 &nbsp;|&nbsp; **Primary key:** `history_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `history_id` | `bigint unsigned` | Y | auto_increment | PK | History row identifier. |
| 2 | `application_id` | `int unsigned` | Y |  | FK → application.application_id (CASCADE) | Application identifier. |
| 3 | `old_status` | `varchar(20)` |  |  |  | Status before the change. |
| 4 | `new_status` | `varchar(20)` | Y |  |  | Status after the change. |
| 5 | `changed_by` | `varchar(100)` | Y |  |  | Database user or procedure that made the change. |
| 6 | `changed_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time of the change. |

**Indexes:** `idx_history_application` (application_id, changed_at; index)

### enrolment

**Purpose:** Enrolment of a student whose application was accepted, with matriculation number and session.  
**Sample rows:** 8 &nbsp;|&nbsp; **Columns:** 5 &nbsp;|&nbsp; **Primary key:** `enrolment_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `enrolment_id` | `int unsigned` | Y | auto_increment | PK | Enrolment identifier. |
| 2 | `application_id` | `int unsigned` | Y |  | FK → application.application_id (NO ACTION); UQ | Application identifier. |
| 3 | `session_id` | `smallint unsigned` | Y |  | FK → academic_session.session_id (NO ACTION) | Session of enrolment. |
| 4 | `matric_number` | `varchar(20)` | Y |  | UQ | Matriculation number issued at enrolment (unique). |
| 5 | `enrolled_on` | `date` | Y |  |  | Enrolment date. |

**Indexes:** `idx_enrolment_session` (session_id; index); `uq_enrolment_application` (application_id; unique); `uq_enrolment_matric` (matric_number; unique)

### course_registration

**Purpose:** Registration of an enrolled student for a course in a session.  
**Sample rows:** 14 &nbsp;|&nbsp; **Columns:** 6 &nbsp;|&nbsp; **Primary key:** `registration_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `registration_id` | `int unsigned` | Y | auto_increment | PK | Registration identifier. |
| 2 | `enrolment_id` | `int unsigned` | Y |  | FK → enrolment.enrolment_id (NO ACTION) | Enrolment identifier. |
| 3 | `course_id` | `int unsigned` | Y |  | FK → course.course_id (NO ACTION) | Course identifier. |
| 4 | `session_id` | `smallint unsigned` | Y |  | FK → academic_session.session_id (NO ACTION) | Session of the course registration. |
| 5 | `status` | `enum('registered','dropped','completed')` | Y | default registered |  | Registration state. Values: registered, dropped, completed. |
| 6 | `registered_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time of registration. |

**Composite unique keys:** `uq_course_registration` (enrolment_id, course_id, session_id)  
**Indexes:** `fk_creg_session` (session_id; index); `idx_creg_course_session` (course_id, session_id, status; index); `uq_course_registration` (enrolment_id, course_id, session_id; unique)

---
## Finance and scholarships


### fee_invoice

**Purpose:** Invoices (application fee, tuition deposit, tuition) issued for an application.  
**Sample rows:** 16 &nbsp;|&nbsp; **Columns:** 8 &nbsp;|&nbsp; **Primary key:** `invoice_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `invoice_id` | `int unsigned` | Y | auto_increment | PK | Invoice identifier. |
| 2 | `application_id` | `int unsigned` | Y |  | FK → application.application_id (NO ACTION) | Application identifier. |
| 3 | `invoice_type` | `enum('application_fee','tuition_deposit','tuition','accommodation')` | Y |  |  | Kind of fee invoiced. Values: application_fee, tuition_deposit, tuition, accommodation. |
| 4 | `amount` | `decimal(10,2)` | Y |  |  | Invoice amount (> 0). |
| 5 | `currency` | `char(3)` | Y |  |  | Invoice currency. |
| 6 | `issued_on` | `date` | Y | default curdate() |  | Invoice issue date. |
| 7 | `due_date` | `date` | Y |  |  | Payment due date. |
| 8 | `status` | `enum('issued','part_paid','paid','overdue','cancelled')` | Y | default issued |  | Invoice state, updated by the payment trigger. Values: issued, part_paid, paid, overdue, cancelled. |

**CHECK constraints:** `ck_invoice_amount`: `(amount > 0)`; `ck_invoice_dates`: `(due_date >= issued_on)`  
**Indexes:** `idx_invoice_application` (application_id, invoice_type; index); `idx_invoice_status_due` (status, due_date; index)

### payment

**Purpose:** Payments recorded against an invoice; overpayment is blocked by trigger.  
**Sample rows:** 10 &nbsp;|&nbsp; **Columns:** 6 &nbsp;|&nbsp; **Primary key:** `payment_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `payment_id` | `int unsigned` | Y | auto_increment | PK | Payment identifier. |
| 2 | `invoice_id` | `int unsigned` | Y |  | FK → fee_invoice.invoice_id (NO ACTION) | Invoice identifier. |
| 3 | `amount` | `decimal(10,2)` | Y |  |  | Amount paid (> 0, cannot exceed the open balance). |
| 4 | `method` | `enum('card','bank_transfer','mobile_money','cash')` | Y |  |  | Payment method. Values: card, bank_transfer, mobile_money, cash. |
| 5 | `reference` | `varchar(40)` | Y |  | UQ | External payment reference (unique). |
| 6 | `paid_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time of payment. |

**CHECK constraints:** `ck_payment_amount`: `(amount > 0)`  
**Indexes:** `idx_payment_invoice` (invoice_id, paid_at; index); `uq_payment_reference` (reference; unique)

### scholarship

**Purpose:** Scholarships offered by an institution: amount, seats, minimum score, deadline.  
**Sample rows:** 7 &nbsp;|&nbsp; **Columns:** 10 &nbsp;|&nbsp; **Primary key:** `scholarship_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `scholarship_id` | `int unsigned` | Y | auto_increment | PK | Scholarship identifier. |
| 2 | `institution_id` | `int unsigned` | Y |  | FK → institution.institution_id (CASCADE) | Institution identifier. |
| 3 | `scholarship_name` | `varchar(120)` | Y |  |  | Scholarship name. |
| 4 | `amount` | `decimal(10,2)` | Y |  |  | Scholarship value. |
| 5 | `currency` | `char(3)` | Y |  |  | Currency of the amount. |
| 6 | `seats` | `smallint unsigned` | Y |  |  | Number of awards available. |
| 7 | `qual_type_id` | `smallint unsigned` |  |  | FK → qualification_type.qual_type_id (NO ACTION) | Qualification the minimum score refers to. |
| 8 | `min_score` | `decimal(6,2)` |  |  |  | Minimum qualification score. |
| 9 | `application_deadline` | `date` | Y |  |  | Last day to apply. |
| 10 | `is_open` | `tinyint(1)` | Y | default 1 |  | 1 if open for applications. |

**Composite unique keys:** `uq_scholarship` (institution_id, scholarship_name)  
**CHECK constraints:** `ck_scholarship_amount`: `(amount > 0)`; `ck_scholarship_seats`: `(seats > 0)`; `ck_scholarship_threshold`: `(((qual_type_id is null) and (min_score is null)) or ((qual_type_id is not null) and (min_score is not null)))`  
**Indexes:** `fk_scholarship_qual` (qual_type_id; index); `uq_scholarship` (institution_id, scholarship_name; unique)

### scholarship_application

**Purpose:** A student application for a scholarship with decision status.  
**Sample rows:** 10 &nbsp;|&nbsp; **Columns:** 6 &nbsp;|&nbsp; **Primary key:** `sa_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `sa_id` | `int unsigned` | Y | auto_increment | PK | Scholarship application identifier. |
| 2 | `scholarship_id` | `int unsigned` | Y |  | FK → scholarship.scholarship_id (CASCADE) | Scholarship identifier. |
| 3 | `application_id` | `int unsigned` | Y |  | FK → application.application_id (NO ACTION) | Application identifier. |
| 4 | `status` | `enum('applied','awarded','declined','revoked')` | Y | default applied |  | Scholarship application state. Values: applied, awarded, declined, revoked. |
| 5 | `requested_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time the scholarship was requested. |
| 6 | `decided_at` | `datetime` |  |  |  | Time of the decision. |

**Composite unique keys:** `uq_scholarship_application` (scholarship_id, application_id)  
**Indexes:** `idx_sa_application` (application_id; index); `idx_sa_status` (scholarship_id, status; index); `uq_scholarship_application` (scholarship_id, application_id; unique)

---
## Exams, community and audit


### exam

**Purpose:** Online exams created by an institution (duration, opening window, pass mark).  
**Sample rows:** 3 &nbsp;|&nbsp; **Columns:** 9 &nbsp;|&nbsp; **Primary key:** `exam_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `exam_id` | `int unsigned` | Y | auto_increment | PK | Exam identifier. |
| 2 | `institution_id` | `int unsigned` | Y |  | FK → institution.institution_id (CASCADE) | Institution identifier. |
| 3 | `title` | `varchar(150)` | Y |  |  | Exam title. |
| 4 | `subject` | `varchar(80)` | Y |  |  | Exam subject. |
| 5 | `duration_minutes` | `smallint unsigned` | Y |  |  | Allowed exam time in minutes. |
| 6 | `opens_at` | `datetime` | Y |  |  | Exam opens. |
| 7 | `closes_at` | `datetime` | Y |  |  | Exam closes. |
| 8 | `pass_mark` | `decimal(5,2)` | Y | default 50.00 |  | Minimum score to pass. |
| 9 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |

**CHECK constraints:** `ck_exam_duration`: `(duration_minutes between 5 and 300)`; `ck_exam_pass`: `(pass_mark between 0 and 100)`; `ck_exam_window`: `(closes_at > opens_at)`  
**Indexes:** `fk_exam_institution` (institution_id; index)

### exam_question

**Purpose:** Multiple-choice questions of an exam with the correct option and marks.  
**Sample rows:** 15 &nbsp;|&nbsp; **Columns:** 9 &nbsp;|&nbsp; **Primary key:** `question_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `question_id` | `int unsigned` | Y | auto_increment | PK | Exam question identifier. |
| 2 | `exam_id` | `int unsigned` | Y |  | FK → exam.exam_id (CASCADE) | Exam identifier. |
| 3 | `question_text` | `varchar(500)` | Y |  |  | Question wording. |
| 4 | `option_a` | `varchar(255)` | Y |  |  | Answer option A. |
| 5 | `option_b` | `varchar(255)` | Y |  |  | Answer option B. |
| 6 | `option_c` | `varchar(255)` | Y |  |  | Answer option C. |
| 7 | `option_d` | `varchar(255)` | Y |  |  | Answer option D. |
| 8 | `correct_option` | `enum('A','B','C','D')` | Y |  |  | The correct option. Values: A, B, C, D. |
| 9 | `marks` | `tinyint unsigned` | Y | default 1 |  | Marks awarded for a correct answer. |

**CHECK constraints:** `ck_question_marks`: `(marks between 1 and 10)`  
**Indexes:** `idx_question_exam` (exam_id; index)

### exam_assignment

**Purpose:** Junction: students assigned to an exam.  
**Sample rows:** 6 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `exam_id, student_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `exam_id` | `int unsigned` | Y |  | PK; FK → exam.exam_id (CASCADE) | Exam identifier. |
| 2 | `student_id` | `int unsigned` | Y |  | PK; FK → student.student_id (CASCADE) | Student identifier (equals the student account user_id). |
| 3 | `assigned_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time the student was assigned. |

**Indexes:** `fk_ea_student` (student_id; index)

### exam_attempt

**Purpose:** One attempt of a student at an exam, with status and score.  
**Sample rows:** 4 &nbsp;|&nbsp; **Columns:** 7 &nbsp;|&nbsp; **Primary key:** `attempt_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `attempt_id` | `int unsigned` | Y | auto_increment | PK | Exam attempt identifier. |
| 2 | `exam_id` | `int unsigned` | Y |  | FK → exam_assignment.exam_id (CASCADE) | Exam identifier. |
| 3 | `student_id` | `int unsigned` | Y |  | FK → exam_assignment.student_id (CASCADE) | Student identifier (equals the student account user_id). |
| 4 | `started_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time the attempt started. |
| 5 | `submitted_at` | `datetime` |  |  |  | Time the attempt was submitted. |
| 6 | `status` | `enum('in_progress','graded','expired')` | Y | default in_progress |  | Attempt state. Values: in_progress, graded, expired. |
| 7 | `score` | `decimal(5,2)` |  |  |  | Total marks achieved. |

**Composite unique keys:** `uq_one_attempt` (exam_id, student_id)  
**CHECK constraints:** `ck_attempt_score`: `((score is null) or (score between 0 and 100))`  
**Indexes:** `idx_attempt_status` (status, started_at; index); `uq_one_attempt` (exam_id, student_id; unique)

### attempt_answer

**Purpose:** The option a student chose for each question in an attempt.  
**Sample rows:** 20 &nbsp;|&nbsp; **Columns:** 4 &nbsp;|&nbsp; **Primary key:** `attempt_id, question_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `attempt_id` | `int unsigned` | Y |  | PK; FK → exam_attempt.attempt_id (CASCADE) | Exam attempt identifier. |
| 2 | `question_id` | `int unsigned` | Y |  | PK; FK → exam_question.question_id (CASCADE) | Exam question identifier. |
| 3 | `chosen_option` | `enum('A','B','C','D')` | Y |  |  | Option chosen by the student. Values: A, B, C, D. |
| 4 | `answered_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time the answer was saved. |

**Indexes:** `fk_answer_question` (question_id; index)

### post

**Purpose:** Community posts published by institutions (public or restricted audience).  
**Sample rows:** 10 &nbsp;|&nbsp; **Columns:** 7 &nbsp;|&nbsp; **Primary key:** `post_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `post_id` | `int unsigned` | Y | auto_increment | PK | Post identifier. |
| 2 | `institution_id` | `int unsigned` | Y |  | FK → institution.institution_id (CASCADE) | Institution identifier. |
| 3 | `title` | `varchar(150)` | Y |  |  | Post headline. |
| 4 | `body` | `text` | Y |  |  | Post text. |
| 5 | `audience` | `enum('public','institutions','private')` | Y | default public |  | Who may see the post. Values: public, institutions, private. |
| 6 | `like_count` | `int unsigned` | Y | default 0 |  | Number of likes (kept by triggers). |
| 7 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |

**Indexes:** `fk_post_institution` (institution_id; index); `idx_post_audience_date` (audience, created_at; index)

### post_like

**Purpose:** Junction: which user liked which post; maintains post.like_count by trigger.  
**Sample rows:** 19 &nbsp;|&nbsp; **Columns:** 3 &nbsp;|&nbsp; **Primary key:** `post_id, user_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `post_id` | `int unsigned` | Y |  | PK; FK → post.post_id (CASCADE) | Post identifier. |
| 2 | `user_id` | `int unsigned` | Y |  | PK; FK → app_user.user_id (CASCADE) | User who liked the post. |
| 3 | `liked_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time of the like. |

**Indexes:** `fk_like_user` (user_id; index)

### coin_transaction

**Purpose:** Append-only ledger of reward coins earned or spent by students.  
**Sample rows:** 59 &nbsp;|&nbsp; **Columns:** 5 &nbsp;|&nbsp; **Primary key:** `tx_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `tx_id` | `bigint unsigned` | Y | auto_increment | PK | Ledger row identifier. |
| 2 | `student_id` | `int unsigned` | Y |  | FK → student.student_id (CASCADE) | Student identifier (equals the student account user_id). |
| 3 | `amount` | `int` | Y |  |  | Signed coins: positive earned, negative spent (balance may not drop below 0). |
| 4 | `reason` | `varchar(60)` | Y |  |  | Why the coins were granted or spent. |
| 5 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |

**CHECK constraints:** `ck_coin_amount`: `(amount <> 0)`  
**Indexes:** `idx_coin_student` (student_id, created_at; index)

### notification

**Purpose:** In-app notifications sent to users (e.g. on application status change).  
**Sample rows:** 113 &nbsp;|&nbsp; **Columns:** 7 &nbsp;|&nbsp; **Primary key:** `notification_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `notification_id` | `bigint unsigned` | Y | auto_increment | PK | Notification identifier. |
| 2 | `user_id` | `int unsigned` | Y |  | FK → app_user.user_id (CASCADE) | Recipient account. |
| 3 | `category` | `enum('application','payment','exam','scholarship','system')` | Y |  |  | Notification category. Values: application, payment, exam, scholarship, system. |
| 4 | `title` | `varchar(120)` | Y |  |  | Notification headline. |
| 5 | `message` | `varchar(500)` | Y |  |  | Notification text. |
| 6 | `is_read` | `tinyint(1)` | Y | default 0 |  | 1 once the user has read it. |
| 7 | `created_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Row creation timestamp. |

**Indexes:** `idx_notification_inbox` (user_id, is_read, created_at; index)

### audit_log

**Purpose:** Audit trail of sensitive actions (approvals, decisions, password changes) with JSON details.  
**Sample rows:** 57 &nbsp;|&nbsp; **Columns:** 7 &nbsp;|&nbsp; **Primary key:** `log_id`

| # | Column | Type | NN | Default / extra | Key | Description |
|---|---|---|---|---|---|---|
| 1 | `log_id` | `bigint unsigned` | Y | auto_increment | PK | Audit row identifier. |
| 2 | `table_name` | `varchar(40)` | Y |  |  | Name of the audited table. |
| 3 | `record_id` | `varchar(40)` | Y |  |  | Primary key of the audited row. |
| 4 | `action_type` | `varchar(20)` | Y |  |  | Kind of audited action. |
| 5 | `db_user` | `varchar(100)` | Y |  |  | MySQL user that performed the action. |
| 6 | `details` | `json` |  |  |  | JSON document with old/new values. |
| 7 | `logged_at` | `datetime` | Y | default CURRENT_TIMESTAMP |  | Time of the log entry. |

**Indexes:** `idx_audit_table_date` (table_name, logged_at; index)
