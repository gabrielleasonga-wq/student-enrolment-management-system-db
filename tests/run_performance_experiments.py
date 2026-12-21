#!/usr/bin/env python3
"""Reproduces the experiments of Section 4 of the course report.

Prerequisites: MySQL 8.0 running locally, the mysql command-line client on PATH, the main
script and Student_Enrolment_Performance_Test.sql already loaded and
CALL sp_generate_bulk_data() already executed (see README.md).
Usage:  python3 run_performance_experiments.py [mysql-user] [json-output-file]
Timing method: a microsecond timer (SYSDATE(6)) inside one session; one warm-up run, then
5 timed runs; the table shows the median. 'Without' uses IGNORE INDEX hints so the
same data and query are compared without changing the schema.
"""
import subprocess, statistics, json, sys, re

USER = sys.argv[1] if len(sys.argv) > 1 else "root"
OUT = sys.argv[2] if len(sys.argv) > 2 else "perf_results.json"
DB = "student_enrolment_db"

def sql(text, batch=True):
    r = subprocess.run(["mysql", f"-u{USER}", "-N", "-B", DB, "-e", text],
                       capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr)
    return r.stdout.strip()

def timed(select_body, runs=5):
    """select_body: a SELECT returning rows. Returns (median_ms, all_ms, row_count)."""
    stmt = f"SELECT COUNT(*) INTO @c FROM ({select_body}) x;"
    script = "SET @c=0;" + stmt          # warm-up
    for _ in range(runs):
        script += "SET @t0=SYSDATE(6);" + stmt + "SELECT TIMESTAMPDIFF(MICROSECOND,@t0,SYSDATE(6))/1000, @c;"
    out = sql(script).splitlines()
    ms = [float(l.split("\t")[0]) for l in out]
    return statistics.median(ms), ms, int(out[-1].split("\t")[1])

def timed_call(call, runs=5):
    script = call + ";"                  # warm-up (result sets are discarded by -N -B only on screen)
    for _ in range(runs):
        script += "SET @t0=SYSDATE(6);" + call + ";SELECT 'T', TIMESTAMPDIFF(MICROSECOND,@t0,SYSDATE(6))/1000;"
    out = [l for l in sql(script).splitlines() if l.startswith("T\t")]
    ms = [float(l.split("\t")[1]) for l in out]
    return statistics.median(ms), ms

res = {}
# ---- parameters taken from the data -------------------------------------------------
a = sql("SELECT submitted_at FROM application WHERE status='offered' ORDER BY application_id LIMIT 1 OFFSET 5000")
user = sql("SELECT user_id FROM notification GROUP BY user_id ORDER BY COUNT(*) DESC LIMIT 1")
email = "bulk25000@bulk.example.com"
nm = sql("SELECT CONCAT(last_name,'|',first_name) FROM student WHERE last_name LIKE 'Surname%' ORDER BY student_id LIMIT 1 OFFSET 1000").split("|")
res["rows"] = {t: int(sql(f"SELECT COUNT(*) FROM {t}")) for t in
               ["application", "student", "app_user", "notification", "post_like", "institution", "application_status_history"]}

# ---- E1 .. E8 ----------------------------------------------------------------------
exp = {}
win = f"submitted_at BETWEEN '{a}' - INTERVAL 60 MINUTE AND '{a}' + INTERVAL 60 MINUTE"
exp["E1"] = ("Applications by status and 2-hour window",
    f"SELECT * FROM application IGNORE INDEX (idx_application_status_date) WHERE status='offered' AND {win}",
    f"SELECT * FROM application WHERE status='offered' AND {win}")
exp["E2"] = ("Student by exact name",
    f"SELECT * FROM student IGNORE INDEX (idx_student_name) WHERE last_name='{nm[0]}' AND first_name='{nm[1]}'",
    f"SELECT * FROM student WHERE last_name='{nm[0]}' AND first_name='{nm[1]}'")
exp["E3"] = ("Institution search 'Kumasi' (LIKE '%..%' vs FULLTEXT)",
    "SELECT institution_id FROM institution WHERE institution_name LIKE '%Kumasi%' OR city LIKE '%Kumasi%'",
    "SELECT institution_id FROM institution WHERE MATCH(institution_name, city) AGAINST('Kumasi' IN NATURAL LANGUAGE MODE)")
exp["E4"] = ("Login by unique e-mail",
    f"SELECT user_id, password_hash FROM app_user IGNORE INDEX (uq_app_user_email) WHERE email='{email}'",
    f"SELECT user_id, password_hash FROM app_user WHERE email='{email}'")
exp["E6"] = ("Top-10 liked posts (COUNT over post_like vs stored counter)",
    "SELECT post_id, COUNT(*) c FROM post_like GROUP BY post_id ORDER BY c DESC LIMIT 10",
    "SELECT post_id, like_count FROM post ORDER BY like_count DESC LIMIT 10")
exp["E8"] = ("Unread notifications of one user",
    f"SELECT COUNT(*) FROM notification IGNORE INDEX (idx_notification_inbox) WHERE user_id={user} AND is_read=0",
    f"SELECT COUNT(*) FROM notification WHERE user_id={user} AND is_read=0")
res["E"] = {}
for k, (name, without, with_) in exp.items():
    w, wl, wr = timed(without); i, il, ir = timed(with_)
    res["E"][k] = dict(name=name, without_ms=w, with_ms=i, speedup=(w / i if i else None),
                       without_rows=wr, with_rows=ir, without_runs=wl, with_runs=il)
    print(k, name, "without %.3f ms | with %.3f ms | x%.1f | rows %s/%s" % (w, i, (w / i if i else 0), wr, ir), flush=True)

# ---- E5: low-selectivity aggregation -------------------------------------------------
base = ("SELECT i.institution_id, COUNT(*) c FROM application a {hint} JOIN programme p ON p.programme_id=a.programme_id "
        "JOIN institution i ON i.institution_id=p.institution_id WHERE a.status='submitted' GROUP BY i.institution_id")
e5 = {}
for label, hint in [("all indexes ignored", "IGNORE INDEX (idx_application_status_date, idx_application_programme, uq_application_student_programme)"),
                    ("optimizer's choice", ""),
                    ("covering index forced", "FORCE INDEX (idx_application_programme)")]:
    m, l, r = timed(base.format(hint=hint), runs=5)
    e5[label] = dict(median_ms=m, runs=l)
    print("E5", label, "median %.1f ms" % m, [round(x, 1) for x in l], flush=True)
res["E5"] = e5

# ---- E7: three formulations of the eligibility rule -----------------------------------
P = 1
v1 = f"SELECT s.student_id FROM student s WHERE fn_is_eligible(s.student_id,{P})=1"
v2 = (f"SELECT s.student_id FROM student s WHERE NOT EXISTS (SELECT 1 FROM programme_requirement r "
      f"LEFT JOIN student_qualification q ON q.student_id=s.student_id AND q.qual_type_id=r.qual_type_id "
      f"WHERE r.programme_id={P} AND (q.score IS NULL OR q.score<r.min_score))")
v3 = (f"SELECT q.student_id FROM student_qualification q JOIN programme_requirement r ON r.qual_type_id=q.qual_type_id "
      f"AND r.programme_id={P} AND q.score>=r.min_score GROUP BY q.student_id "
      f"HAVING COUNT(*)=(SELECT COUNT(*) FROM programme_requirement WHERE programme_id={P})")
res["E7"] = {}
for k, q in [("function per row", v1), ("set-based NOT EXISTS", v2), ("relational division (GROUP BY/HAVING)", v3)]:
    m, l, r = timed(q, runs=5)
    res["E7"][k] = dict(median_ms=m, rows=r, runs=l)
    print("E7", k, "median %.1f ms, eligible %d" % (m, r), flush=True)

# ---- views and procedures (Table 9) ---------------------------------------------------
cinst = sql(f"SELECT institution_id FROM programme WHERE programme_id={P}")
t9 = {}
for label, call in [
    ("v_institution_dashboard", "SELECT COUNT(*) INTO @c FROM v_institution_dashboard"),
    ("v_coin_leaderboard (top 10)", "SELECT COUNT(*) INTO @c FROM (SELECT * FROM v_coin_leaderboard LIMIT 10) x"),
    ("sp_student_eligible_programmes", "CALL sp_student_eligible_programmes((SELECT user_id FROM app_user WHERE email='ama.mensah@example.com'), NULL, NULL)"),
    ("sp_institution_applications", f"CALL sp_institution_applications({cinst}, NULL)"),
    ("sp_programme_match", f"CALL sp_programme_match({P})"),
    ("sp_enrolment_statistics", "CALL sp_enrolment_statistics(2)"),
]:
    m, l = timed_call(call, runs=3 if "match" in label or "institution_app" in label else 5)
    t9[label] = dict(median_ms=m, runs=l)
    print("T9", label, "median %.1f ms" % m, flush=True)
res["T9"] = t9
sel = sql("SET @t0=SYSDATE(6); CALL sp_selftest(); SELECT 'T', TIMESTAMPDIFF(MICROSECOND,@t0,SYSDATE(6))/1000;")
tail = [l for l in sel.splitlines() if l.startswith("T\t")]
passed = [l for l in sel.splitlines() if re.fullmatch(r"\d+\t\d+\t\d+", l)]
res["selftest_large"] = dict(ms=float(tail[0].split("\t")[1]), passed_failed_total=passed[0] if passed else None)
print("selftest on large database:", res["selftest_large"], flush=True)

# ---- storage (Table 10) ----------------------------------------------------------------
sql("ANALYZE TABLE application_status_history, notification, application, app_user, student_qualification, post_like, student, institution")
st = sql("SET SESSION information_schema_stats_expiry=0; SELECT table_name, table_rows, ROUND(data_length/1048576,2), ROUND(index_length/1048576,2), "
         "ROUND(index_length/data_length,2) FROM information_schema.tables WHERE table_schema='student_enrolment_db' "
         "ORDER BY data_length+index_length DESC LIMIT 8")
res["storage"] = [l.split("\t") for l in st.splitlines()]
print("storage:", res["storage"], flush=True)
json.dump(res, open(OUT, "w"), indent=1)
