# Offline validation matrix for SSDT-PL1 (dynamic PWRU) and SSDT-PL2 (dword RMW).
# Usage: python -I -X utf8 run_pl12_tests.py <acpiexec.exe> <testdir> <oemdir>
#   testdir must contain DSDT.aml, SSDT-PL1.aml, SSDT-PL2.aml, harness.aml
#   oemdir  is the directory with the 16 OEM registry tables (DSDT_*.aml, SSD*_*.aml, SSDT_*.aml)
import os
import re
import subprocess
import sys

MHEN = 1
MHBR = 0x1FDB

# ---- PL1-25W (standalone build) expectations: {PPL1, PL1E, CLP1} ----
# args: (PPL1, MHEN, MHBR, PWRU); target = 25 << n; max = 0x177 << n (375 W)
PL1_TESTS = [
    ("pl1 n3 35W->25W",        "TINI", (0x118, 1, MHBR, 3),  (0xC8, 1, 1)),
    ("pl1 n3 equal 25W",       "TINI", (0xC8, 1, MHBR, 3),   (0xC8, 1, 1)),
    ("pl1 n3 below 12W skip",  "TINI", (0x60, 1, MHBR, 3),   (0x60, 0, 0)),
    ("pl1 n3 zero->25W",       "TINI", (0x0, 1, MHBR, 3),    (0xC8, 1, 1)),
    ("pl1 n3 0x7FFF skip",     "TINI", (0x7FFF, 1, MHBR, 3), (0x7FFF, 0, 0)),
    ("pl1 n3 max 375W->25W",   "TINI", (0xBB8, 1, MHBR, 3),  (0xC8, 1, 1)),
    ("pl1 n3 above max skip",  "TINI", (0xBB9, 1, MHBR, 3),  (0xBB9, 0, 0)),
    ("pl1 n3 MHEN=0 skip",     "TINI", (0x118, 0, MHBR, 3),  (0x118, 0, 0)),
    ("pl1 n3 MHBR=0 skip",     "TINI", (0x118, 1, 0, 3),     (0x118, 0, 0)),
    ("pl1 n2 70W->25W",        "TINI", (0x118, 1, MHBR, 2),  (0x64, 1, 1)),
    ("pl1 n2 below 20W skip",  "TINI", (0x50, 1, MHBR, 2),   (0x50, 0, 0)),
    ("pl1 n1 50W->25W",        "TINI", (0x64, 1, MHBR, 1),   (0x32, 1, 1)),
    ("pl1 n4 35W->25W",        "TINI", (0x230, 1, MHBR, 4),  (0x190, 1, 1)),
    ("pl1 n5 40W->25W",        "TINI", (0x500, 1, MHBR, 5),  (0x320, 1, 1)),
    ("pl1 n6 64W->25W",        "TINI", (0x1000, 1, MHBR, 6), (0x640, 1, 1)),
    ("pl1 n0 skip",            "TINI", (0x118, 1, MHBR, 0),  (0x118, 0, 0)),
    ("pl1 n7 skip",            "TINI", (0x118, 1, MHBR, 7),  (0x118, 0, 0)),
    ("pl1 n15 skip",           "TINI", (0x118, 1, MHBR, 15), (0x118, 0, 0)),
    ("pl1 n4 max 0x1770->25W", "TINI", (0x1770, 1, MHBR, 4), (0x190, 1, 1)),
    ("pl1 n4 above max",       "TINI", (0x1771, 1, MHBR, 4), (0x1771, 0, 0)),
]

# ---- PL2-35W (standalone build) expectations: {PL2 dword} ----
# args: (PL2 dword, MHEN, MHBR, PWRU); target = 35 << n = 0x118 << ... ; max = 0x177 << n.
# TW7 = 0x2E << 17 = 0x5C0000; enable = 0x8000; clamp = 0x10000.
TWD = 0x5C0000
PL2_TESTS = [
    ("pl2 n3 64W->35W clamp",     "TP2I", (TWD | 0x8000 | 0x200, 1, MHBR, 3), (TWD | 0x18000 | 0x118,)),
    ("pl2 n3 equal 35W -> clamp", "TP2I", (TWD | 0x8000 | 0x118, 1, MHBR, 3), (TWD | 0x18000 | 0x118,)),
    ("pl2 n3 already clamp",      "TP2I", (TWD | 0x18000 | 0x118, 1, MHBR, 3), (TWD | 0x18000 | 0x118,)),
    ("pl2 n3 limit 0 -> 35W",     "TP2I", (TWD, 1, MHBR, 3),                   (TWD | 0x18000 | 0x118,)),
    ("pl2 n3 below 12W skip",     "TP2I", (TWD | 0x8000 | 0x60, 1, MHBR, 3),  (TWD | 0x8000 | 0x60,)),
    ("pl2 n3 0x7FFF skip",        "TP2I", (TWD | 0x8000 | 0x7FFF, 1, MHBR, 3),(TWD | 0x8000 | 0x7FFF,)),
    ("pl2 n3 max 375W -> 35W",    "TP2I", (TWD | 0x8000 | 0xBB8, 1, MHBR, 3), (TWD | 0x18000 | 0x118,)),
    ("pl2 n3 above max skip",     "TP2I", (TWD | 0x8000 | 0xBB9, 1, MHBR, 3), (TWD | 0x8000 | 0xBB9,)),
    ("pl2 n3 locked 64W skip",    "TP2I", (0x80000000 | TWD | 0x8000 | 0x200, 1, MHBR, 3), (0x80000000 | TWD | 0x8000 | 0x200,)),
    ("pl2 n3 locked limit0 skip", "TP2I", (0x80000000 | TWD, 1, MHBR, 3),      (0x80000000 | TWD,)),
    ("pl2 n3 MHEN=0 skip",        "TP2I", (TWD | 0x8000 | 0x200, 0, MHBR, 3),  (TWD | 0x8000 | 0x200,)),
    ("pl2 n3 MHBR=0 skip",        "TP2I", (TWD | 0x8000 | 0x200, 1, 0, 3),     (TWD | 0x8000 | 0x200,)),
    ("pl2 n0 skip",               "TP2I", (TWD | 0x8000 | 0x200, 1, MHBR, 0),  (TWD | 0x8000 | 0x200,)),
    ("pl2 n7 skip",               "TP2I", (TWD | 0x8000 | 0x200, 1, MHBR, 7),  (TWD | 0x8000 | 0x200,)),
    ("pl2 n2 128W->35W",          "TP2I", (TWD | 0x8000 | 0x200, 1, MHBR, 2),  (TWD | 0x18000 | 0x8C,)),
    ("pl2 n4 64W->35W",           "TP2I", (TWD | 0x8000 | 0x400, 1, MHBR, 4),  (TWD | 0x18000 | 0x230,)),
    ("pl2 n1 256W->35W",          "TP2I", (TWD | 0x8000 | 0x200, 1, MHBR, 1),  (TWD | 0x18000 | 0x46,)),
    ("pl2 n6 256W->35W",          "TP2I", (TWD | 0x8000 | 0x4000, 1, MHBR, 6),(TWD | 0x18000 | 0x8C0,)),
    ("pl2 n4 max 0x1770->35W",    "TP2I", (TWD | 0x8000 | 0x1770, 1, MHBR, 4),(TWD | 0x18000 | 0x230,)),
    ("pl2 n3 TW=0x7F preserved",  "TP2I", (0xFE0000 | 0x8000 | 0x200, 1, MHBR, 3), (0xFE0000 | 0x18000 | 0x118,)),
    ("pl2 n3 TW=0 preserved",     "TP2I", (0x00000000 | 0x8000 | 0x200, 1, MHBR, 3), (0x00000000 | 0x18000 | 0x118,)),
]

# ---- non-Darwin batch expectations ----
ND_TESTS = [
    ("nd pl1 35W unchanged", "TINI", (0x118, 1, MHBR, 3), (0x118, 0, 0)),
    ("nd pl2 64W unchanged", "TP2I", (TWD | 0x8000 | 0x200, 1, MHBR, 3), (TWD | 0x8000 | 0x200,)),
]

STA_DARWIN = ("sta darwin", "TSTA", (), (0x0F, 0x0F))
STA_ND = ("nd sta", "TSTA", (), (0, 0))


def make_batch(tests, darwin):
    cmds = []
    if darwin:
        cmds.append("Osi Install Darwin")
    for _name, meth, args, _exp in tests:
        cmds.append("Execute \\" + meth + "".join(" 0x%X" % a for a in args))
    return "; ".join(cmds)


def run(acpiexec, tables, batch, logpath):
    # acpiexec's -b batch string is limited to 1023 characters (except the oem run,
    # whose batch is tiny); tables are passed as full paths.
    cmd = [acpiexec, "-b", batch] + tables
    with open(logpath, "wb") as lf:
        p = subprocess.run(cmd, stdout=lf, stderr=subprocess.STDOUT)
    return p.returncode


def run_tests(acpiexec, tables, tests, darwin, logprefix):
    """Split tests into batches whose -b string stays under 900 chars."""
    chunks = []
    cur = []
    for t in tests:
        cand = cur + [t]
        if len(make_batch(cand, darwin)) > 900 and cur:
            chunks.append(cur)
            cur = [t]
        else:
            cur = cand
    if cur:
        chunks.append(cur)
    got_all = []
    rcs = []
    for idx, chunk in enumerate(chunks, 1):
        log = "%s-%d.log" % (logprefix, idx)
        rc = run(acpiexec, tables, make_batch(chunk, darwin), log)
        rcs.append(rc)
        got_all += parse_results(log)
    return got_all, rcs, len(chunks)


EVAL_RE = re.compile(r"^Evaluation of \\(\w+) returned object ")
ELEM_RE = re.compile(r"^\s*\[Package\] Contains (\d+) Elements")
INT_RE = re.compile(r"^\s*\[Integer\] = ([0-9A-Fa-f]+)\s*$")


def parse_results(logpath):
    res = []
    with open(logpath, "r", encoding="utf-8", errors="replace") as f:
        lines = f.read().splitlines()
    i = 0
    while i < len(lines):
        m = EVAL_RE.match(lines[i])
        if m:
            meth = m.group(1)
            vals = []
            j = i + 1
            while j < len(lines) and not EVAL_RE.match(lines[j]):
                em = ELEM_RE.match(lines[j])
                if em:
                    n = int(em.group(1))
                    k = j + 1
                    got = 0
                    while k < len(lines) and got < n:
                        im = INT_RE.match(lines[k])
                        if im:
                            vals.append(int(im.group(1), 16))
                            got += 1
                        elif lines[k].strip() and not lines[k].lstrip().startswith("["):
                            break
                        k += 1
                    j = k
                    continue
                j += 1
            res.append((meth, tuple(vals)))
            i = j
            continue
        # a method that aborts prints "Evaluation of \X ..." line too? catch generic
        i += 1
    return res


def fmt(vals):
    return "{" + ",".join("0x%X" % v for v in vals) + "}"


def check(tests, got, label):
    ok = 0
    if len(got) != len(tests):
        print("!! %s: parsed %d results, expected %d" % (label, len(got), len(tests)))
    for i, t in enumerate(tests):
        name, meth, args, exp = t
        if i >= len(got):
            print("FAIL %-28s (no result)" % name)
            continue
        gmeth, gvals = got[i]
        good = (gmeth == meth) and (gvals == exp)
        ok += 1 if good else 0
        print("%s %-28s %-4s -> %-26s expected %s%s" % (
            "PASS" if good else "FAIL", name, gmeth, fmt(gvals), fmt(exp),
            "" if gmeth == meth else "  (method mismatch: expected %s)" % meth))
    print("%s: %d/%d passed" % (label, ok, len(tests)))
    return ok == len(tests) and len(got) == len(tests)


def oem_check(acpiexec, oemdir, testdir, logpath):
    names = sorted(os.listdir(oemdir))
    tables = [os.path.join(oemdir, n) for n in names if n.lower().endswith(".aml")]
    tables += [os.path.join(testdir, "SSDT-PL1.aml"), os.path.join(testdir, "SSDT-PL2.aml"),
               os.path.join(testdir, "harness.aml")]
    batch = "Osi Install Darwin; Execute \\TSTA"
    rc = run(acpiexec, tables, batch, logpath)
    with open(logpath, "r", encoding="utf-8", errors="replace") as f:
        txt = f.read()
    bad = []
    for line in txt.splitlines():
        if re.search(r"AE_ALREADY_EXISTS|AE_NAME_COLLISION|AE_OWNER_ID_LIMIT", line):
            bad.append(line)
        if re.search(r"ZTHM|ZTH2|ThermL|ZPSS|ZPLR", line) and re.search(r"Error|error|Exception|Could not resolve", line):
            bad.append(line)
    loaded = re.search(r"ACPI: (\d+) ACPI AML tables successfully acquired and loaded", txt)
    print("oem load: rc=%d, %s" % (rc, loaded.group(0) if loaded else "no load summary"))
    for line in txt.splitlines():
        if line.startswith("ACPI: SSDT") or line.startswith("ACPI: DSDT") or line.startswith("ACPI: FACP"):
            if re.search(r"ZPSS|XMCC|ZGPI|ZSSD", line) or "DSDT" in line:
                print("  " + line)
    if bad:
        print("!! OEM namespace conflicts / resolution errors:")
        for b in bad[:40]:
            print("   " + b)
        return False
    print("oem namespace check: no AE_ALREADY_EXISTS / collisions involving ZTHM, ZTH2, ThermL1, ThermL2")
    return True


def main():
    acpiexec, testdir, oemdir = sys.argv[1], sys.argv[2], sys.argv[3]
    tables = [os.path.join(testdir, n) for n in ("DSDT.aml", "SSDT-PL1.aml", "SSDT-PL2.aml", "harness.aml")]
    allok = True

    darwin_tests = PL1_TESTS + PL2_TESTS + [STA_DARWIN]
    got, rcs, nch = run_tests(acpiexec, tables, darwin_tests, True,
                              os.path.join(testdir, "darwin"))
    allok &= check(darwin_tests, got, "darwin (PL1-25W + PL2-35W, %d batches, rc=%s)" % (nch, rcs))

    nd_tests = ND_TESTS + [STA_ND]
    got, rcs, nch = run_tests(acpiexec, tables, nd_tests, False,
                              os.path.join(testdir, "nondarwin"))
    allok &= check(nd_tests, got, "non-darwin (%d batches, rc=%s)" % (nch, rcs))

    allok &= oem_check(acpiexec, oemdir, testdir, os.path.join(testdir, "oem.log"))
    print("RESULT:", "ALL PASS" if allok else "FAILURES")
    sys.exit(0 if allok else 1)


main()
