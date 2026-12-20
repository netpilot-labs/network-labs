import subprocess, time, sys, datetime
tag = sys.argv[1]
ok = fail = 0
for i in range(1, 21):
    name = f"{tag}-{i:02d}.branch.test"
    t0 = time.monotonic(); wall = datetime.datetime.now().strftime("%H:%M:%S.%f")[:-3]
    r = subprocess.run(["dig", name, "+tries=1", "+timeout=5", "+short"], capture_output=True, text=True)
    dt = time.monotonic() - t0
    out = r.stdout.strip().replace("\n", " ")
    good = r.returncode == 0 and out == "198.51.100.10"
    ok += good; fail += (not good)
    print(f"{i:2d} {wall} {name:24s} {'OK  ' if good else 'FAIL'} {dt*1000:8.1f} ms  rc={r.returncode} {out[:60]}")
print(f"TOTAL {tag}: {ok} OK, {fail} FAIL of 20")
