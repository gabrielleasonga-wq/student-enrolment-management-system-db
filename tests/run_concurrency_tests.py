#!/usr/bin/env python3
"""Concurrency tests A-D of Section 4.6 (several simultaneous mysql clients).
Run after sp_generate_bulk_data() (or on the plain sample data). Usage: python3 run_concurrency_tests.py [mysql-user]
"""
import subprocess, sys, json, time, concurrent.futures as cf

USER = sys.argv[1] if len(sys.argv) > 1 else "root"
DB = "student_enrolment_db"

def q(text):
    r = subprocess.run(["mysql", f"-u{USER}", "-N", "-B", DB, "-e", text], capture_output=True, text=True)
    if r.returncode: raise RuntimeError(r.stderr)
    return r.stdout.strip()

def client(statements):
    """One client connection executing all statements; --force continues after refused ones."""
    r = subprocess.run(["mysql", f"-u{USER}", "--force", "-N", "-B", DB], input="\n".join(statements),
                       capture_output=True, text=True)
    err = [l for l in r.stderr.splitlines() if l.startswith("ERROR")]
    return err

def run_parallel(per_client_statements):
    t = time.time()
    with cf.ThreadPoolExecutor(max_workers=len(per_client_statements)) as ex:
        errs = list(ex.map(client, per_client_statements))
    flat = [e for es in errs for e in es]
    return flat, time.time() - t

out = {}
# ---------------- Test A: lost updates ------------------------------------------------
s = q("SELECT MIN(student_id) FROM student")
before = int(q(f"SELECT coin_balance FROM student WHERE student_id={s}"))
errs, secs = run_parallel([[f"INSERT INTO coin_transaction (student_id,amount,reason) VALUES ({s},1,'concurrency test A');"] * 250 for _ in range(8)])
after = int(q(f"SELECT coin_balance FROM student WHERE student_id={s}"))
ledger = int(q(f"SELECT SUM(amount) FROM coin_transaction WHERE student_id={s}"))
out["A"] = dict(delta=after - before, expected=2000, balance=after, ledger=ledger, ledger_matches=(after == ledger), errors=len(errs), seconds=round(secs, 1))

# ---------------- Test B: overdraft ----------------------------------------------------
s2 = q("SELECT MIN(student_id)+1 FROM student")
cur = int(q(f"SELECT coin_balance FROM student WHERE student_id={s2}"))
if cur != 100:
    q(f"INSERT INTO coin_transaction (student_id,amount,reason) VALUES ({s2},{100-cur},'test B set-up')")
errs, secs = run_parallel([[f"INSERT INTO coin_transaction (student_id,amount,reason) VALUES ({s2},-30,'concurrency test B');"] * 20 for _ in range(8)])
final = int(q(f"SELECT coin_balance FROM student WHERE student_id={s2}"))
ok = int(q(f"SELECT COUNT(*) FROM coin_transaction WHERE student_id={s2} AND reason='concurrency test B'"))
out["B"] = dict(attempts=160, succeeded=ok, refused=len([e for e in errs if "Insufficient" in e]), other_errors=len([e for e in errs if "Insufficient" not in e]), final_balance=final)

# ---------------- Test C: last seat ----------------------------------------------------
q("INSERT INTO programme (institution_id, department_id, programme_name, level_id, field_id, duration_years, tuition_fee, currency, intake_month, seats, application_deadline) "
  "SELECT institution_id, department_id, 'Concurrency Test Programme', level_id, field_id, 1, 1000, 'USD', 9, 1, DATE_ADD(CURDATE(), INTERVAL 90 DAY) FROM programme WHERE programme_id=1")
pid = q("SELECT MAX(programme_id) FROM programme")
sids = q("SELECT student_id FROM t_dummy") if False else q("SELECT student_id FROM student WHERE last_name LIKE 'Surname%' ORDER BY student_id LIMIT 6").split()
apps = []
for sid in sids:
    q(f"INSERT INTO application (student_id, programme_id, status) VALUES ({sid},{pid},'submitted')")
    a = q(f"SELECT application_id FROM application WHERE student_id={sid} AND programme_id={pid}")
    for st in ("under_review", "offered", "accepted"):
        q(f"UPDATE application SET status='{st}' WHERE application_id={a}")
    apps.append(a)
errs, secs = run_parallel([[f"CALL sp_enrol_student({a}, 2, @m);"] for a in apps])
enrolled = int(q(f"SELECT COUNT(*) FROM enrolment e JOIN application a ON a.application_id=e.application_id WHERE a.programme_id={pid}"))
out["C"] = dict(clients=6, seats=1, enrolled=enrolled, refused=len([e for e in errs if "No seats left" in e]), other_errors=len([e for e in errs if "No seats left" not in e]))

# ---------------- Test D: overpayment --------------------------------------------------
app_d = apps[0] if apps else q("SELECT MIN(application_id) FROM application")
q(f"INSERT INTO fee_invoice (application_id, invoice_type, amount, currency, due_date) VALUES ({app_d},'application_fee',100,'USD',DATE_ADD(CURDATE(),INTERVAL 30 DAY))")
inv = q("SELECT MAX(invoice_id) FROM fee_invoice")
errs, secs = run_parallel([[f"CALL sp_record_payment({inv}, 15, 'card', 'CT-D-{c}-{k}', @p);" for k in range(10)] for c in range(8)])
paid = q(f"SELECT COUNT(*), COALESCE(SUM(amount),0) FROM payment WHERE invoice_id={inv}").split("\t")
status = q(f"SELECT status FROM fee_invoice WHERE invoice_id={inv}")
out["D"] = dict(attempts=80, succeeded=int(paid[0]), paid_total=float(paid[1]), refused=len(errs), invoice_status=status)

# ---------------- integrity after the tests -------------------------------------------
rows = q("CALL sp_selftest()").splitlines()
out["selftest_after"] = [l for l in rows if l.count("\t") == 2 and l.split("\t")[0].isdigit()][-1:]
print(json.dumps(out, indent=1))
json.dump(out, open("concurrency_results.json", "w"), indent=1)
