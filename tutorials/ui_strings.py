"""Lists the user-visible English strings a Flutter screen uses, in source
order - handy when scripting a chapter.  Usage: python3 ui_strings.py <dart file>..."""

import json
import os
import re
import sys

FRONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "frontend")
ARB = json.load(open(os.path.join(FRONT, "lib", "l10n", "app_en.arb")))

PAT = re.compile(
    r"l10n\.(\w+)|AppLocalizations\.of\(context\)!\.(\w+)|Text\(\s*'([^']+)'|tooltip:\s*'([^']+)'|"
    r"(?:label|hintText|labelText|title):\s*(?:const\s+)?(?:Text\()?'([^']+)'|context\.push\('([^']+)'|"
    r"context\.go\('([^']+)'|Icons\.(\w+)"
)

for path in sys.argv[1:]:
    src = open(path).read()
    print(f"== {os.path.relpath(path, FRONT)}")
    seen = set()
    for m in PAT.finditer(src):
        key = m.group(1) or m.group(2)
        line = src.count("\n", 0, m.start()) + 1
        if key:
            val = ARB.get(key, f"<{key}>")
            out = f"{line:5}  l10n.{key} = {val!r}"
        elif m.group(8):
            out = f"{line:5}  icon {m.group(8)}"
        else:
            lit = next(g for g in m.groups()[2:7] if g)
            kind = "route" if (m.group(6) or m.group(7)) else "text"
            out = f"{line:5}  {kind} {lit!r}"
        if out[6:] in seen:
            continue
        seen.add(out[6:])
        print(out)
