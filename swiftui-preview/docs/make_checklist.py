"""Builds docs/checklist/*.tsv from Apple's own index: python3 -I docs/make_checklist.py swiftui.json charts.json
The index: https://developer.apple.com/tutorials/data/index/swiftui
Existing rows keep their status."""
import json, pathlib, re, sys
out = pathlib.Path(__file__).parent / "checklist"
KINDS = {"struct", "enum", "protocol", "class", "macro", "method", "property", "init", "typealias", "func"}
def base(title):
    t = re.sub(r"^(static |nonisolated |mutating |@\w+ )*(func|var|let|struct|enum|protocol|class|macro|typealias) ", "", title)
    return re.split(r"[(:<]", t)[0].strip()
def names(node, found):
    if node.get("type") in KINDS:
        if node.get("title"): found.setdefault((base(node["title"]), node["type"]))
        return # Members of a type go with the type
    for child in node.get("children", []): names(child, found)
total = 0
for path in sys.argv[1:]:
    module = json.load(open(path))["interfaceLanguages"]["swift"][0]
    charts = "charts" in pathlib.Path(path).name
    groups = [("Charts", module)] if charts else [(c["title"], c) for c in module["children"] if c.get("type") == "collection"]
    for title, node in groups:
        found = {}
        for child in node.get("children", []): names(child, found)
        if not found: continue
        file = out / (re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-") + ".tsv")
        old = {}
        if file.exists():
            for line in file.read_text().splitlines()[1:]:
                r = (line.split("\t") + [""] * 4)[:4]; old[(r[0], r[1])] = (r[2], r[3])
        file.write_text("symbol\tkind\tstatus\twhere\n" + "".join("\t".join((n, k, *old.get((n, k), ("", "")))) + "\n" for n, k in found))
        total += len(found); print(len(found), file.name)
print(total)
