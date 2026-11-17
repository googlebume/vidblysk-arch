"""Counts the coverage and lists what is wrong: python3 -I docs/check.py [file.tsv ...]"""
import collections, pathlib, re, sys
here = pathlib.Path(__file__).parent
ALLOWED = {"component", "equivalent", "partial", "missing", "apple-only", "not-ui"}
files = [pathlib.Path(a) for a in sys.argv[1:]] or sorted((here / "checklist").glob("*.tsv"))
all_ = collections.Counter(); bad = 0
for f in files:
    c = collections.Counter()
    for n, line in enumerate(f.read_text().splitlines()[1:], 2):
        r = (line.split("\t") + [""] * 4)[:4]
        c[r[2] or "EMPTY"] += 1
        problem = "no status" if not r[2] else "unknown status" if r[2] not in ALLOWED else "no explanation" if not r[3].strip() else ""
        if not problem and r[2] in ("component", "partial"):
            named = re.findall(r"\b(S[A-Z]\w+)\b", r[3])
            if not named: problem = "name the component (S…)"
            elif not any((here.parent / "kit" / f"{x}.qml").exists() for x in named): problem = f"no such file in kit: {named}"
        if problem: bad += 1; print(f"{f.name}:{n} {r[0]}: {problem}") if bad <= 60 else None
    print(f"{f.stem:32}", dict(c)); all_ += c
print("TOTAL", sum(all_.values()), dict(all_), "problems:", bad)
