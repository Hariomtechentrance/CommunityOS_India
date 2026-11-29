#!/usr/bin/env python3
"""Moves hard-coded UI text out of Dart code and into lib/l10n/app_en.arb.

    python3 tool/l10n/extract_strings.py --check   # list hard-coded UI text, exit 1 if any
    python3 tool/l10n/extract_strings.py --fix     # move it into app_en.arb and rewrite the code

Only text in *display* positions is touched - Text('...'), labels, hints,
tooltips, `_error = '...'` messages and the return values of *Label/*Text
helper functions - never strings that are data (sent to the backend,
compared, used as keys). `--fix` then runs `flutter gen-l10n` and the
analyzer, and repairs what the rewrite breaks: drops `const` where a
widget now contains a translated (non-constant) string, and switches to the
context-free `l10n` accessor where no BuildContext is in scope. Anything it
can't repair safely is put back as it was and listed for a human.

Put `// l10n-ignore` at the end of a line to keep its text as-is (brand
names, debug-only screens). New ARB keys are English-only; run
`dart run tool/l10n/translate.dart` afterwards to translate them into every
other language (CI does both automatically - see lib/l10n/README.md).
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from collections import OrderedDict
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]  # frontend/
LIB = ROOT / "lib"
ARB = LIB / "l10n" / "app_en.arb"
IMPORT_LINE = "import 'package:frontend/l10n/l10n.dart';"

# Internal tools that stay in English: the super-admin panel and the
# demo-account switcher used for testing.
EXCLUDED_DIRS = ("lib/l10n/", "lib/features/admin/")
EXCLUDED_FILES = ("lib/features/auth/demo_user_switcher_screen.dart", "lib/firebase_options.dart")

TEXT_CALLEES = {"Text", "SelectableText", "AutoSizeText"}
UI_NAMED_ARGS = {
    "labelText", "hintText", "helperText", "errorText", "counterText", "prefixText",
    "suffixText", "tooltip", "semanticLabel", "semanticsLabel", "message", "label",
    "title", "subtitle", "text", "reason", "confirmText", "cancelText", "helpText",
    "fieldLabelText", "fieldHintText", "description", "content", "barrierLabel",
    "emptyText", "actionLabel", "buttonLabel", "question", "heading",
}
# Calls whose named arguments are data, not display text.
DATA_CALLEES = {
    "create", "update", "send", "post", "put", "patch", "get", "delete", "copyWith",
    "log", "debugPrint", "print", "Exception", "StateError", "ArgumentError",
    "FormatException", "Uri", "RegExp", "Key", "ValueKey", "jsonEncode", "fromJson",
    "toJson", "setString", "getString", "emit", "request", "fetch", "Notification",
    "AndroidNotificationDetails", "NotificationDetails", "share", "shareUri",
}
# Functions whose returned strings are display text.
LABEL_FN = re.compile(r"(?i)(label|title|text|description|message|hint|error|reason|caption)$")
ASSIGN_TARGET = re.compile(
    r"(?:^|[^=!<>])\b[\w.]*?(?i:error|message|title|subtitle|label|hint|caption|description|reason|text|tooltip)"
    r"\s*=(?!=)[^;=]*$"
)
BRANDS = {"NIKAT", "Niikat", "NIIKAT", "Nikat"}
DART_RESERVED = {
    "abstract", "as", "assert", "async", "await", "break", "case", "catch", "class", "const",
    "continue", "default", "deferred", "do", "dynamic", "else", "enum", "export", "extends",
    "extension", "external", "factory", "false", "final", "finally", "for", "get", "if",
    "implements", "import", "in", "interface", "is", "late", "library", "mixin", "new", "null",
    "on", "operator", "part", "required", "rethrow", "return", "set", "show", "static", "super",
    "switch", "sync", "this", "throw", "true", "try", "typedef", "var", "void", "while", "with",
    "yield", "localeName", "of", "delegate", "supportedLocales", "localizationsDelegates",
}

# --------------------------------------------------------------------------
# Lexing
# --------------------------------------------------------------------------


@dataclass
class StrLit:
    start: int
    end: int
    raw: bool
    parts: list  # [("text", str) | ("expr", str)]
    nested: bool  # interpolation contains another string literal
    stack: tuple  # enclosing code brackets: ((char, pos), ...)


@dataclass
class Lexed:
    src: str
    masked: str  # strings/comments blanked out with spaces (same length)
    depth: list  # bracket depth at each offset
    strings: list = field(default_factory=list)


def _ident_char(c: str) -> bool:
    return c.isalnum() or c == "_"


def lex(src: str) -> Lexed:
    n = len(src)
    masked = list(src)
    depth = [0] * (n + 1)
    strings: list[StrLit] = []
    stack: list[tuple[str, int]] = []
    i = 0
    d = 0

    def blank(a: int, b: int) -> None:
        for k in range(a, b):
            if masked[k] != "\n":
                masked[k] = " "

    def skip_comment(j: int) -> int:
        if src.startswith("//", j):
            k = src.find("\n", j)
            return n if k == -1 else k
        if src.startswith("/*", j):
            lvl, k = 1, j + 2
            while k < n and lvl:
                if src.startswith("/*", k):
                    lvl, k = lvl + 1, k + 2
                elif src.startswith("*/", k):
                    lvl, k = lvl - 1, k + 2
                else:
                    k += 1
            return k
        return j

    def read_string(j: int):
        """j at the (optional r prefix or) quote. Returns (end, raw, parts, nested)."""
        raw = False
        if src[j] in "rR":
            raw, j = True, j + 1
        q = src[j]
        triple = src.startswith(q * 3, j)
        delim = q * 3 if triple else q
        k = j + len(delim)
        parts: list = []
        buf: list[str] = []
        nested = False
        while k < n:
            if src.startswith(delim, k):
                if buf:
                    parts.append(("text", "".join(buf)))
                return k + len(delim), raw, parts, nested
            c = src[k]
            if not triple and c == "\n":
                break  # unterminated - bail
            if not raw and c == "\\" and k + 1 < n:
                esc = src[k + 1]
                mapping = {"n": "\n", "t": "\t", "r": "\r", "'": "'", '"': '"', "\\": "\\", "$": "$"}
                if esc in mapping:
                    buf.append(mapping[esc])
                    k += 2
                    continue
                if esc == "u":
                    m = re.match(r"u\{([0-9a-fA-F]+)\}|u([0-9a-fA-F]{4})", src[k + 1:])
                    if m:
                        buf.append(chr(int(m.group(1) or m.group(2), 16)))
                        k += 1 + len(m.group(0))
                        continue
                buf.append(esc)
                k += 2
                continue
            if not raw and c == "$" and k + 1 < n:
                if src[k + 1] == "{":
                    if buf:
                        parts.append(("text", "".join(buf)))
                        buf = []
                    lvl, m = 1, k + 2
                    while m < n and lvl:
                        ch = src[m]
                        if ch in "'\"" or (ch in "rR" and m + 1 < n and src[m + 1] in "'\"" and not _ident_char(src[m - 1])):
                            nested = True
                            m = read_string(m)[0]
                            continue
                        if ch == "{":
                            lvl += 1
                        elif ch == "}":
                            lvl -= 1
                        m += 1
                    parts.append(("expr", src[k + 2:m - 1]))
                    k = m
                    continue
                mm = re.match(r"[A-Za-z_][A-Za-z0-9_]*", src[k + 1:])
                if mm:
                    if buf:
                        parts.append(("text", "".join(buf)))
                        buf = []
                    parts.append(("expr", mm.group(0)))
                    k += 1 + len(mm.group(0))
                    continue
            buf.append(c)
            k += 1
        return k, raw, parts, nested

    while i < n:
        depth[i] = d
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] in "/*":
            j = skip_comment(i)
            blank(i, j)
            for k in range(i, j):
                depth[k] = d
            i = j
            continue
        is_raw_prefix = c in "rR" and i + 1 < n and src[i + 1] in "'\"" and (i == 0 or not _ident_char(src[i - 1]))
        if c in "'\"" or is_raw_prefix:
            end, raw, parts, nested = read_string(i)
            strings.append(StrLit(i, end, raw, parts, nested, tuple(stack)))
            blank(i, end)
            for k in range(i, end):
                depth[k] = d
            i = end
            continue
        if c in "([{":
            stack.append((c, i))
            d += 1
        elif c in ")]}":
            if stack:
                stack.pop()
            d = max(0, d - 1)
        i += 1
    depth[n] = d
    return Lexed(src, "".join(masked), depth, strings)


# --------------------------------------------------------------------------
# Deciding which strings are UI text
# --------------------------------------------------------------------------


@dataclass
class Group:
    start: int
    end: int
    parts: list
    kind: str  # "widget" (context.l10n) or "plain" (global l10n)
    why: str


def _segment_start(lx: Lexed, s: int, stack: tuple) -> int:
    """Start of the expression the literal sits in: after the innermost
    opener, or the last , ; at that same bracket depth."""
    lo = stack[-1][1] + 1 if stack else 0
    target = lx.depth[s]
    k = s - 1
    while k >= lo:
        ch = lx.masked[k]
        if ch in ",;" and lx.depth[k] == target:
            return k + 1
        if ch == "}" and lx.depth[k] == target:  # end of a previous block
            return k + 1
        k -= 1
    return lo


def _callee(lx: Lexed, opener: int) -> str:
    before = lx.masked[max(0, opener - 200):opener]
    m = re.search(r"([A-Za-z_][\w]*)\s*(?:<[^<>()]*>)?\s*$", before)
    return m.group(1) if m else ""


def _enclosing_function(lx: Lexed, s: int) -> str | None:
    text = lx.masked[:s]
    best = None
    for m in re.finditer(r"\bString\??\s+(?:get\s+)?(_?[A-Za-z]\w*)\s*(?:\(|=>|\{)", text):
        best = m
    if not best:
        return None
    sig_depth = lx.depth[best.start()]
    # The literal must be inside that function: depth never drops back to
    # the signature's level in between the body opening and the literal.
    body_open = None
    for k in range(best.end(), s):
        if lx.masked.startswith("=>", k) or lx.masked[k] == "{":
            if lx.depth[k] == sig_depth:
                body_open = k
                break
    if body_open is None:
        return None
    for k in range(body_open + 1, s):
        if lx.depth[k] <= sig_depth and lx.masked[k] in ";":
            return None
    return best.group(1)


def message_of(parts: list) -> str:
    return "".join(p[1] if p[0] == "text" else "{}" for p in parts)


def is_ui_candidate_text(parts: list) -> bool:
    text = "".join(p[1] for p in parts if p[0] == "text")
    if not re.search(r"[^\W\d_]", text):  # needs at least one letter
        return False
    stripped = text.strip()
    if stripped in BRANDS:
        return False
    if "{" in text or "}" in text:
        return False
    if re.match(r"^(https?://|www\.|assets/|package:|/|mailto:|tel:)", stripped):
        return False
    if re.fullmatch(r"[\w.+-]+@[\w-]+\.[\w.]+", stripped):
        return False
    return True


def classify(lx: Lexed, lit: StrLit, group_end: int, group_parts: list) -> tuple[str, str] | None:
    s = lit.start
    line_end = lx.src.find("\n", group_end)
    line = lx.src[lx.src.rfind("\n", 0, s) + 1: len(lx.src) if line_end == -1 else line_end]
    if "l10n-ignore" in line:
        return None
    if lit.raw or lit.nested or not is_ui_candidate_text(group_parts):
        return None
    # Never inside annotations, imports, case patterns, map keys.
    prefix_line = lx.masked[lx.src.rfind("\n", 0, s) + 1:s]
    if re.match(r"\s*(import|export|part)\b", prefix_line) or re.search(r"@\w+\($", prefix_line.rstrip()):
        return None
    after = lx.masked[group_end:group_end + 40].lstrip()
    if after.startswith(":") and not after.startswith("::"):
        # map key or case label - but `cond ? 'a' : 'b'` is fine
        seg_before = lx.masked[_segment_start(lx, s, lit.stack):s]
        if "?" not in seg_before:
            return None
    if re.search(r"\bcase\s*$", lx.masked[max(0, s - 20):s]):
        return None
    # Compared or matched values are data: `code == 'en'`, `.contains('x')`.
    if re.search(r"(==|!=)\s*$", lx.masked[max(0, s - 6):s]) or re.match(r"\s*(==|!=)", lx.masked[group_end:group_end + 6]):
        return None
    if re.search(r"\.(contains|startsWith|endsWith|indexOf|split|replaceAll|where|firstWhere)\(\s*$", lx.masked[max(0, s - 30):s]):
        return None

    seg_start = _segment_start(lx, s, lit.stack)
    seg = lx.masked[seg_start:s]
    opener = lit.stack[-1] if lit.stack else None

    if opener and opener[0] == "(":
        callee = _callee(lx, opener[1])
        named = re.match(r"\s*(\w+)\s*:(?!:)", seg)
        if callee in DATA_CALLEES or callee.endswith("Repository"):
            return None
        if named:
            if named.group(1) in UI_NAMED_ARGS:
                return "widget", f"{callee}({named.group(1)}:)"
        elif callee in TEXT_CALLEES and lx.masked[opener[1] + 1:seg_start].strip() == "":
            return "widget", f"{callee}()"
        elif callee == "showSnackText":
            return "widget", callee

    if ASSIGN_TARGET.search(seg):
        return "plain", "assignment"

    if re.search(r"\breturn\s*$", seg) or re.search(r"=>\s*$", seg) or re.search(r"[?:]\s*$", seg) and re.search(r"(\breturn\b|=>)", seg):
        fn = _enclosing_function(lx, s)
        if fn and LABEL_FN.search(fn) and not fn.endswith("ToJson") and not fn.endswith("toJson"):
            return "plain", f"{fn}() return"
    return None


def find_groups(lx: Lexed) -> list[Group]:
    groups: list[Group] = []
    lits = lx.strings
    i = 0
    while i < len(lits):
        first = lits[i]
        parts = list(first.parts)
        end = first.end
        raw = first.raw
        nested = first.nested
        j = i + 1
        # adjacent literals ('a' 'b') form one string
        while j < len(lits) and lx.masked[end:lits[j].start].strip() == "":
            parts += lits[j].parts
            end = lits[j].end
            raw = raw or lits[j].raw
            nested = nested or lits[j].nested
            j += 1
        merged = StrLit(first.start, end, raw, parts, nested, first.stack)
        verdict = classify(lx, merged, end, parts)
        if verdict:
            groups.append(Group(first.start, end, parts, verdict[0], verdict[1]))
        i = j
    return groups


# --------------------------------------------------------------------------
# ARB + code rewriting
# --------------------------------------------------------------------------


def load_arb() -> OrderedDict:
    return json.loads(ARB.read_text(), object_pairs_hook=OrderedDict)


def save_arb(arb: OrderedDict) -> None:
    ARB.write_text(json.dumps(arb, ensure_ascii=False, indent=2) + "\n")


def placeholder_name(expr: str, used: dict) -> str:
    e = re.sub(r"[!?]+$", "", expr.strip())
    name = None
    if re.fullmatch(r"[A-Za-z_]\w*", e):
        name = e.lstrip("_")
    elif re.fullmatch(r"[\w.?!]+", e):
        segs = [x.strip("!?") for x in re.split(r"\?\.|\.", e) if x.strip("!?")]
        name = segs[-1] if segs else None
        if name == "length" and len(segs) > 1:
            name = segs[-2].rstrip("s") + "Count"
        if name in ("toString", "toUpperCase", "toLowerCase", "trim") and len(segs) > 1:
            name = segs[-2]
    if not name or not re.fullmatch(r"[A-Za-z]\w*", name) or name in DART_RESERVED:
        name = "value"
    name = name[0].lower() + name[1:]
    if name in used and used[name] != e:
        k = 2
        while f"{name}{k}" in used and used[f"{name}{k}"] != e:
            k += 1
        name = f"{name}{k}"
    used[name] = e
    return name


def make_key(text: str, taken: set) -> str:
    words = re.findall(r"[A-Za-z0-9]+", text)[:6]
    if not words:
        words = ["text"]
    key = words[0].lower() + "".join(w[:1].upper() + w[1:].lower() for w in words[1:])
    if key[0].isdigit():
        key = "text" + key
    if key in DART_RESERVED:
        key += "Text"
    base, k = key, 2
    while key in taken:
        key = f"{base}{k}"
        k += 1
    return key


@dataclass
class Replacement:
    file: Path
    start: int
    end: int
    original: str
    new: str


def plan_file(path: Path, arb: OrderedDict, by_message: dict) -> list[Replacement]:
    src = path.read_text()
    lx = lex(src)
    rel = path.relative_to(ROOT).as_posix()
    reps: list[Replacement] = []
    for g in find_groups(lx):
        used: dict = {}
        message_parts, args = [], []
        for kind, val in g.parts:
            if kind == "text":
                message_parts.append(val)
            else:
                name = placeholder_name(val, used)
                message_parts.append("{" + name + "}")
                if val.strip() not in args:
                    args.append(val.strip())
        message = "".join(message_parts)
        if message.strip() != message:
            # Leading/trailing spaces are layout, not language - keep them outside.
            pass
        names = list(used.keys())
        sig = (message, tuple(names))
        key = by_message.get(sig)
        if key is None:
            key = make_key(re.sub(r"\{\w+\}", " ", message), set(arb.keys()))
            arb[key] = message
            meta = {"description": f"UI text in {rel}"}
            if names:
                meta["placeholders"] = OrderedDict((n, {"type": "Object"}) for n in names)
            arb["@" + key] = meta
            by_message[sig] = key
        accessor = "context.l10n" if g.kind == "widget" else "l10n"
        call_args = [used[n] for n in names]
        new = f"{accessor}.{key}" + (f"({', '.join(call_args)})" if call_args else "")
        reps.append(Replacement(path, g.start, g.end, src[g.start:g.end], new))
    return reps


def apply(path: Path, reps: list[Replacement]) -> None:
    src = path.read_text()
    for r in sorted(reps, key=lambda r: r.start, reverse=True):
        src = src[:r.start] + r.new + src[r.end:]
    if IMPORT_LINE not in src and not re.search(r"import '[./]*l10n/l10n\.dart';", src):
        imports = list(re.finditer(r"^import .*?;\s*$", src, re.M))
        at = imports[-1].end() if imports else 0
        src = src[:at] + ("\n" if imports else "") + IMPORT_LINE + ("\n" if not imports else "") + src[at:]
    path.write_text(src)


def dart_files() -> list[Path]:
    out = []
    for p in sorted(LIB.rglob("*.dart")):
        rel = p.relative_to(ROOT).as_posix()
        if any(rel.startswith(d) for d in EXCLUDED_DIRS) or rel in EXCLUDED_FILES or "/generated/" in rel:
            continue
        out.append(p)
    return out


# --------------------------------------------------------------------------
# Analyzer-driven repair
# --------------------------------------------------------------------------

CONST_CODES = {
    "CONST_WITH_NON_CONSTANT_ARGUMENT", "INVALID_CONSTANT", "NON_CONSTANT_LIST_ELEMENT",
    "NON_CONSTANT_MAP_VALUE", "NON_CONSTANT_MAP_ELEMENT", "NON_CONSTANT_SET_ELEMENT",
    "CONST_INITIALIZED_WITH_NON_CONSTANT_VALUE", "CONST_EVAL_METHOD_INVOCATION",
    "CONST_EVAL_EXTENSION_METHOD", "CONST_EVAL_PROPERTY_ACCESS", "CONST_EVAL_TYPE_BOOL_NUM_STRING",
    "CONST_CONSTRUCTOR_PARAM_TYPE_MISMATCH", "NON_CONSTANT_CASE_EXPRESSION",
    "CONST_EVAL_THROWS_EXCEPTION", "INVALID_CONSTANT_EXPRESSION", "CONST_NOT_INITIALIZED",
    "CONST_EVAL_EXTENSION_TYPE_METHOD",
}


def analyze(paths: list[Path]) -> list[tuple]:
    res = subprocess.run(
        ["dart", "analyze", "--format=machine", *[str(p) for p in paths]],
        cwd=ROOT, capture_output=True, text=True,
    )
    out = []
    for line in (res.stdout + res.stderr).splitlines():
        f = line.split("|")
        if len(f) >= 8 and f[0] == "ERROR":
            out.append((f[2], Path(f[3]), int(f[4]), int(f[5]), int(f[6]), "|".join(f[7:])))
    return out


def offset_of(src: str, line: int, col: int) -> int:
    lines = src.split("\n")
    return sum(len(l) + 1 for l in lines[: line - 1]) + col - 1


def expr_end_after_const(masked: str, k: int) -> int | None:
    """k = index just after the `const` keyword. Returns end of the const expression."""
    n = len(masked)
    while k < n and masked[k].isspace():
        k += 1
    if k < n and masked[k] == "<":  # typed literal: const <T>[...]
        lvl = 0
        while k < n:
            if masked[k] == "<":
                lvl += 1
            elif masked[k] == ">":
                lvl -= 1
                if lvl == 0:
                    k += 1
                    break
            k += 1
        while k < n and masked[k].isspace():
            k += 1
    if k < n and masked[k] in "[{(":
        opener = k
    else:
        m = re.match(r"[A-Za-z_][\w.]*\s*(?:<[^()]*?>)?\s*", masked[k:])
        if not m:
            return None
        k += m.end()
        if k >= n or masked[k] != "(":
            return None
        opener = k
    pairs = {"(": ")", "[": "]", "{": "}"}
    lvl, k = 0, opener
    while k < n:
        ch = masked[k]
        if ch in pairs:
            lvl += 1
        elif ch in pairs.values():
            lvl -= 1
            if lvl == 0:
                return k + 1
        k += 1
    return None


CONTEXT_CODES = {"UNDEFINED_IDENTIFIER", "UNDEFINED_GETTER", "IMPLICIT_THIS_REFERENCE_IN_INITIALIZER",
                 "INVALID_REFERENCE_TO_THIS"}
DECL_RE = re.compile(r"const[ \t]+(?:[\w<>?]+[ \t]+)?[A-Za-z_]\w*[ \t]*=(?!=)")


def _covering_const(src: str, masked: str, depth: list, off: int):
    """Nearest `const` whose expression contains `off`. Returns
    ("expr", pos) or ("member_decl", pos, stmt_end) or ("local_decl", pos) or None."""
    for m in reversed(list(re.finditer(r"\bconst\b", masked[:off + 1]))):
        decl = DECL_RE.match(masked, m.start())
        if decl:
            stmt_end = masked.find(";", decl.end())
            if stmt_end != -1 and m.start() <= off <= stmt_end:
                line_start = masked.rfind("\n", 0, m.start()) + 1
                member = re.match(r"\s*(static\s+)?const\b", masked[line_start:m.end()]) and depth[m.start()] <= 1
                return ("member_decl", m.start(), stmt_end) if member else ("local_decl", m.start())
            continue
        end = expr_end_after_const(masked, m.end())
        if end is not None and m.start() <= off < end:
            return ("expr", m.start())
    return None


def _find_call_at(src: str, reps: list, off: int):
    """(start, end, original) of the rewritten l10n call covering `off`."""
    best = None
    for r in reps:
        for variant in (r.new, r.new.replace("context.l10n.", "l10n.", 1)):
            for m in re.finditer(re.escape(variant) + r"(?![\w(])" if "(" not in variant else re.escape(variant),
                                 src[max(0, off - len(variant) - 2): off + len(variant) + 2]):
                a = max(0, off - len(variant) - 2) + m.start()
                b = a + len(variant)
                if a <= off <= b and (best is None or b - a > best[1] - best[0]):
                    best = (a, b, r.original)
    return best


def repair(reps_by_file: dict, max_rounds: int = 25) -> list[str]:
    manual: list[str] = []
    files = list(reps_by_file.keys())
    for _ in range(max_rounds):
        errors = analyze(files)
        if not errors:
            break
        progress = False
        by_file: dict[Path, list] = {}
        for e in errors:
            by_file.setdefault(e[1].resolve(), []).append(e)
        for path, errs in by_file.items():
            if path not in reps_by_file:
                continue
            src = path.read_text()
            lx = lex(src)
            # (start, end, replacement) edits computed against this round's
            # text, applied together at the end - so no offset goes stale.
            edits: dict[tuple, str] = {}
            const_fix_this_round = False
            pending_reverts = []
            for code, _, line, col, length, msg in errs:
                off = offset_of(src, line, col)
                if code in CONTEXT_CODES and src.startswith("context.l10n", off):
                    edits[(off, off + len("context."))] = ""
                    continue
                if code == "ARGUMENT_TYPE_NOT_ASSIGNABLE" and re.search(r"l10n\.\w+\([^;]*$", src[max(0, off - 300):off]):
                    arg = src[off:off + length]
                    edits[(off, off + length)] = "'${" + arg + "}'"
                    continue
                if code in CONST_CODES or "constant" in msg.lower():
                    cov = _covering_const(src, lx.masked, lx.depth, off)
                    if cov and cov[0] == "expr":
                        k = cov[1] + len("const")
                        while k < len(src) and src[k] in " \t":
                            k += 1
                        edits[(cov[1], k)] = ""
                        const_fix_this_round = True
                        continue
                    if cov and cov[0] == "local_decl":
                        edits[(cov[1], cov[1] + len("const"))] = "final"
                        const_fix_this_round = True
                        continue
                    if cov and cov[0] == "member_decl":
                        manual.append(f"{path.relative_to(ROOT)}:{line}: const declaration holds UI text - left in English")
                        for r in reps_by_file[path]:
                            for variant in (r.new, r.new.replace("context.l10n.", "l10n.", 1)):
                                pat = re.escape(variant) + (r"(?![\w(])" if "(" not in variant else "")
                                for m in re.finditer(pat, src[cov[1]:cov[2]]):
                                    edits[(cov[1] + m.start(), cov[1] + m.end())] = r.original
                        continue
                pending_reverts.append((code, line, off))
            # Only give up on a spot once no const fix in this file could
            # still be what resolves it.
            if not const_fix_this_round:
                for code, line, off in pending_reverts:
                    hit = _find_call_at(src, reps_by_file[path], off)
                    if hit:
                        edits[(hit[0], hit[1])] = hit[2]
                        manual.append(f"{path.relative_to(ROOT)}:{line}: {code} - left in English")
            if not edits:
                continue
            # Drop overlapping edits (keep the outermost / first seen).
            chosen = []
            for (a, b), repl in sorted(edits.items(), key=lambda kv: (kv[0][0], -kv[0][1])):
                if chosen and a < chosen[-1][1]:
                    continue
                chosen.append((a, b, repl))
            for a, b, repl in reversed(chosen):
                src = src[:a] + repl + src[b:]
            path.write_text(src)
            progress = True
        if not progress:
            for e in errors:
                manual.append(f"{e[1]}:{e[2]}: unrepaired {e[0]}: {e[5]}")
            break
    return manual


# --------------------------------------------------------------------------


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = ap.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--fix", action="store_true")
    ap.add_argument("paths", nargs="*", help="limit to these files (default: all of lib/)")
    args = ap.parse_args()

    files = [Path(p).resolve() for p in args.paths] if args.paths else dart_files()

    if args.check:
        found = 0
        for f in files:
            lx = lex(f.read_text())
            for g in find_groups(lx):
                line = lx.src.count("\n", 0, g.start) + 1
                print(f"{f.relative_to(ROOT)}:{line}: [{g.why}] {message_of(g.parts)!r}")
                found += 1
        print(f"\n{found} hard-coded UI string(s).", file=sys.stderr)
        if found:
            print("Run: python3 tool/l10n/extract_strings.py --fix", file=sys.stderr)
        return 1 if found else 0

    arb = load_arb()
    by_message = {}
    for k, v in arb.items():
        if k.startswith("@") or not isinstance(v, str):
            continue
        names = tuple(arb.get("@" + k, {}).get("placeholders", {}).keys())
        by_message.setdefault((v, names), k)

    reps_by_file: dict[Path, list[Replacement]] = {}
    for f in files:
        reps = plan_file(f, arb, by_message)
        if reps:
            reps_by_file[f.resolve()] = reps
    if not reps_by_file:
        print("No hard-coded UI strings found.")
        return 0
    save_arb(arb)
    for f, reps in reps_by_file.items():
        apply(f, reps)
    total = sum(len(r) for r in reps_by_file.values())
    print(f"Moved {total} strings from {len(reps_by_file)} files into {ARB.relative_to(ROOT)}.")

    subprocess.run(["flutter", "gen-l10n"], cwd=ROOT, check=True, capture_output=True)
    manual = repair(reps_by_file)
    subprocess.run(["dart", "format", "--line-length", "100", *map(str, reps_by_file)], cwd=ROOT, capture_output=True)

    # Drop ARB entries whose every use got reverted.
    used_src = "\n".join(p.read_text() for p in LIB.rglob("*.dart") if "/generated/" not in p.as_posix())
    arb = load_arb()
    original_keys = set(json.loads(subprocess.run(["git", "show", f"HEAD:frontend/{ARB.relative_to(ROOT).as_posix()}"], cwd=ROOT, capture_output=True, text=True).stdout or "{}").keys())
    for k in [k for k in arb if not k.startswith("@") and k not in original_keys]:
        if not re.search(rf"\bl10n\.{k}\b", used_src):
            arb.pop(k, None)
            arb.pop("@" + k, None)
    save_arb(arb)
    subprocess.run(["flutter", "gen-l10n"], cwd=ROOT, check=True, capture_output=True)

    if manual:
        print("\nNeeds a human (left in English):")
        for m in manual:
            print("  " + m)
    remaining = analyze(list(reps_by_file))
    if remaining:
        print(f"\n{len(remaining)} analyzer error(s) remain:", file=sys.stderr)
        for e in remaining[:30]:
            print(f"  {e[1]}:{e[2]} {e[0]} {e[5]}", file=sys.stderr)
        return 1
    print("Analyzer clean. Now run: dart run tool/l10n/translate.dart")
    return 0


if __name__ == "__main__":
    sys.exit(main())
