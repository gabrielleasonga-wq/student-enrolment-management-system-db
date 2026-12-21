-- =====================================================================
-- AUTHENTICATION AND ACCOUNT-SECURITY TEST (run after Student_Enrolment_Database.sql)
-- Every line prints PASS or FAIL. The test creates one guest account
-- (auth.test@example.com); re-load the main script to remove it.
-- =====================================================================
USE student_enrolment_db;
SET @h  = SHA2('Correct#Pass1', 256), @bad = SHA2('wrong-password', 256), @new = SHA2('New#Pass2', 256);

CALL sp_register_guest('auth.test@example.com', @h, 'AuthTest', 1, @gid);
SELECT 'AUTH-01 new account starts pending and unverified' AS test,
       IF(status = 'pending' AND email_verified = 0, 'PASS', 'FAIL') AS result FROM app_user WHERE user_id = @gid;

CALL sp_authenticate('auth.test@example.com', @h, '10.0.0.1', @r, @u);
SELECT 'AUTH-02 correct password but unverified e-mail -> unverified' AS test, IF(@r = 'unverified' AND @u IS NULL, 'PASS', 'FAIL') AS result;

CALL sp_issue_verification_token(@gid, @tok);
SELECT 'AUTH-03 only the SHA-256 of the token is stored' AS test,
       IF((SELECT token_hash FROM email_verification WHERE user_id = @gid ORDER BY verification_id DESC LIMIT 1) = SHA2(@tok, 256)
          AND (SELECT token_hash FROM email_verification WHERE user_id = @gid ORDER BY verification_id DESC LIMIT 1) <> @tok, 'PASS', 'FAIL') AS result;

CALL sp_confirm_email(@tok);
SELECT 'AUTH-04 confirming the token activates the account' AS test,
       IF(status = 'active' AND email_verified = 1, 'PASS', 'FAIL') AS result FROM app_user WHERE user_id = @gid;

CALL sp_authenticate('auth.test@example.com', @h, '10.0.0.1', @r, @u);
SELECT 'AUTH-05 correct credentials -> success and the right user id' AS test, IF(@r = 'success' AND @u = @gid, 'PASS', 'FAIL') AS result;

CALL sp_authenticate('nobody@example.com', @h, '10.0.0.1', @r, @u);
SELECT 'AUTH-06 unknown e-mail -> invalid (same answer as a wrong password)' AS test, IF(@r = 'invalid', 'PASS', 'FAIL') AS result;

CALL sp_authenticate('auth.test@example.com', @bad, '10.0.0.1', @r, @u);
SELECT 'AUTH-07 wrong password -> invalid, failure counter = 1' AS test,
       IF(@r = 'invalid' AND (SELECT failed_login_count FROM app_user WHERE user_id = @gid) = 1, 'PASS', 'FAIL') AS result;
CALL sp_authenticate('auth.test@example.com', @bad, '10.0.0.1', @r, @u);
CALL sp_authenticate('auth.test@example.com', @bad, '10.0.0.1', @r, @u);
CALL sp_authenticate('auth.test@example.com', @bad, '10.0.0.1', @r, @u);
SELECT 'AUTH-08 fourth wrong password still -> invalid' AS test, IF(@r = 'invalid', 'PASS', 'FAIL') AS result;
CALL sp_authenticate('auth.test@example.com', @bad, '10.0.0.1', @r, @u);
SELECT 'AUTH-09 fifth wrong password -> locked for 15 minutes' AS test,
       IF(@r = 'locked' AND (SELECT locked_until FROM app_user WHERE user_id = @gid) > NOW(), 'PASS', 'FAIL') AS result;

CALL sp_authenticate('auth.test@example.com', @h, '10.0.0.1', @r, @u);
SELECT 'AUTH-10 correct password while locked -> still locked' AS test, IF(@r = 'locked' AND @u IS NULL, 'PASS', 'FAIL') AS result;

UPDATE app_user SET locked_until = NOW() - INTERVAL 1 MINUTE WHERE user_id = @gid;      -- simulate the 15 minutes passing
CALL sp_authenticate('auth.test@example.com', @h, '10.0.0.1', @r, @u);
SELECT 'AUTH-11 after the lock expires the correct password works and clears the counters' AS test,
       IF(@r = 'success' AND (SELECT failed_login_count FROM app_user WHERE user_id = @gid) = 0
          AND (SELECT locked_until FROM app_user WHERE user_id = @gid) IS NULL, 'PASS', 'FAIL') AS result;

CALL sp_change_password(@gid, @h, @new);
CALL sp_authenticate('auth.test@example.com', @h, '10.0.0.1', @r, @u);
SELECT 'AUTH-12 old password is rejected after a password change' AS test, IF(@r = 'invalid', 'PASS', 'FAIL') AS result;
CALL sp_authenticate('auth.test@example.com', @new, '10.0.0.1', @r, @u);
SELECT 'AUTH-13 new password is accepted' AS test, IF(@r = 'success', 'PASS', 'FAIL') AS result;

SELECT 'AUTH-14 every attempt was written to login_log (11 rows expected)' AS test,
       IF((SELECT COUNT(*) FROM login_log WHERE email = 'auth.test@example.com') = 11, 'PASS', 'FAIL') AS result;
SELECT 'AUTH-15 password change was audited' AS test,
       IF((SELECT COUNT(*) FROM audit_log WHERE table_name = 'app_user' AND action_type = 'PASSWORD_CHANGE' AND record_id = @gid) = 1, 'PASS', 'FAIL') AS result;
