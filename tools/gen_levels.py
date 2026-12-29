"""Deterministic content builder for Compile Errors: One Space.

Creates 80 campaign archives (six chapters) and 366 daily alerts.
Every archive is a small, entirely fictional JSON configuration with exactly
one corrupted token. The repaired document is validated as strict JSON.
"""
import json
import random
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data" / "levels.json"

SERVICES = ["ledger-sync", "ingest-relay", "pager-gateway", "quota-ledger",
            "mirror-agent", "heartbeat-bus", "audit-tap", "relay-cache",
            "cold-index", "quorum-watch", "ticket-router", "snapshot-keeper",
            "batch-runner", "session-fold", "beacon-store", "drain-coach"]
REGIONS = ["north-2", "west-4", "harbor-1", "inner-3", "south-6", "ridge-5",
           "dock-2", "vale-7", "pier-9", "moss-1"]
TEAMS = ["night-crew", "relay-team", "storage-guild", "edge-watch",
         "tuning-desk", "ledger-desk", "mirror-crew", "signal-room"]
NODES = ["node-a", "node-b", "node-c", "node-d", "vault-1", "vault-2",
         "east-rack", "west-rack", "cold-a", "cold-b", "spool-1", "spool-2"]
FILES = ["master.json", "relay.json", "pager.json", "agents.json", "quota.json",
         "routes.json", "coldstore.json", "mirror.json", "drains.json", "alerts.json",
         "heartbeat.json", "sessions.json", "tickets.json", "beacons.json", "fold.json",
         "index.json", "snapshot.json", "batch.json", "watch.json", "tap.json"]

CHAPTERS = [
    {"id": 0, "code": "SHIFT 01", "name": "NIGHT SHIFT", "count": 12,
     "sub": "The first page. Everything looks quiet until it isn't."},
    {"id": 1, "code": "SHIFT 02", "name": "CHANGE WINDOW", "count": 14,
     "sub": "A one-character edit slips past the last pair of eyes."},
    {"id": 2, "code": "SHIFT 03", "name": "MONITORING", "count": 14,
     "sub": "The pager is awake. The config is lying to it."},
    {"id": 3, "code": "SHIFT 04", "name": "REVIEW", "count": 14,
     "sub": "Read every brace the way a tired reviewer should have."},
    {"id": 4, "code": "SHIFT 05", "name": "GRAY RELEASE", "count": 14,
     "sub": "Broken nested blocks, one careful patch at a time."},
    {"id": 5, "code": "SHIFT 06", "name": "RECOVERY", "count": 12,
     "sub": "Bring the whole stack back without touching a second line."},
]

ERROR_TYPES = {
    "missing_quote": {
        "name": "MISSING QUOTE", "symptom": "A string opens but never closes.",
        "fix": "Close the string before the comma.",
        "note": "One absent character can swallow every field after it."},
    "extra_comma": {
        "name": "EXTRA COMMA", "symptom": "A value is followed by two commas.",
        "fix": "Leave exactly one comma between fields.",
        "note": "A doubled comma is the quietest way to stop a parser."},
    "missing_comma": {
        "name": "MISSING COMMA", "symptom": "Two fields touch with no separator.",
        "fix": "Add the comma after the value.",
        "note": "The line looks tidy; the parser sees two words collide."},
    "wrong_bracket": {
        "name": "WRONG BRACKET", "symptom": "A block opens as one shape and closes as another.",
        "fix": "Match square brackets to arrays and braces to objects.",
        "note": "Count the opens before you trust the close."},
    "misspelled_key": {
        "name": "MISSPELLED KEY", "symptom": "A familiar setting is spelled almost right.",
        "fix": "Restore the exact key name.",
        "note": "The parser accepts the spelling. The service never reads it."},
    "bad_literal": {
        "name": "BAD LITERAL", "symptom": "A boolean or null is misspelled.",
        "fix": "Use lowercase true, false, or null.",
        "note": "There are only three literals. One letter is enough to break one."},
    "missing_colon": {
        "name": "MISSING COLON", "symptom": "A key has no colon before its value.",
        "fix": "Put the colon back after the closing quote.",
        "note": "No colon means no pair, no matter how good the value looks."},
    "stray_semicolon": {
        "name": "STRAY SEMICOLON", "symptom": "A semicolon replaces the comma after a value.",
        "fix": "Use a comma, not a semicolon.",
        "note": "Borrowed from another language; rejected by this one."},
}

ALL_TYPES = list(ERROR_TYPES.keys())
CHAPTER_TYPES = [
    ["missing_quote", "extra_comma", "missing_comma", "missing_colon"],
    ["extra_comma", "missing_comma", "missing_colon", "stray_semicolon"],
    ["missing_quote", "bad_literal", "misspelled_key", "stray_semicolon"],
    ["wrong_bracket", "missing_comma", "misspelled_key", "bad_literal"],
    ["wrong_bracket", "missing_colon", "bad_literal", "misspelled_key"],
    ["missing_quote", "extra_comma", "missing_comma", "wrong_bracket",
     "misspelled_key", "bad_literal", "missing_colon", "stray_semicolon"],
]


def literal(v):
    if v is True:
        return "true"
    if v is False:
        return "false"
    if v is None:
        return "null"
    if isinstance(v, int):
        return str(v)
    return '"' + str(v) + '"'


def emit_obj(obj, depth, lines, close_suffix=""):
    for i, (k, v) in enumerate(obj.items()):
        last = i == len(obj) - 1
        comma = "" if last else ","
        key_tok = '"' + k + '":'
        if isinstance(v, dict):
            lines.append({"indent": depth, "tokens": [key_tok, "{"]})
            emit_obj(v, depth + 1, lines)
            lines.append({"indent": depth, "tokens": ["}" + comma]})
        elif isinstance(v, list):
            lines.append({"indent": depth, "tokens": [key_tok, "["]})
            for j, item in enumerate(v):
                tok = literal(item) + ("," if j < len(v) - 1 else "")
                lines.append({"indent": depth + 1, "tokens": [tok]})
            lines.append({"indent": depth, "tokens": ["]" + comma]})
        else:
            lines.append({"indent": depth, "tokens": [key_tok, literal(v) + comma]})


def make_config(rng, chapter):
    d = {
        "service": rng.choice(SERVICES),
        "region": rng.choice(REGIONS),
        "enabled": rng.choice([True, True, False]),
        "owner": rng.choice(TEAMS),
    }
    retry = {
        "timeout": rng.choice([8, 12, 15, 20, 30, 45, 60]),
        "backoff": rng.choice(["fixed", "linear", "jitter", "capped"]),
        "attempts": rng.choice([2, 3, 4, 5]),
    }
    queue = {
        "workers": rng.choice([2, 4, 6, 8, 12]),
        "drain": rng.choice([True, False]),
        "port": rng.choice([8080, 8443, 9000, 9102, 9310]),
    }
    alerts = {
        "threshold": rng.choice([40, 55, 70, 80, 95]),
        "channel": rng.choice(["pager", "ticket", "console"]),
        "silent": rng.choice([True, False]),
    }
    trace = {
        "level": rng.choice(["info", "debug", "warn", "error"]),
        "sample": rng.choice([1, 2, 5, 10]),
    }
    mirror_nodes = rng.sample(NODES, 2)
    if chapter == 0:
        d["retry"] = retry
    elif chapter == 1:
        d["retry"] = retry
        d["queue"] = queue
    elif chapter == 2:
        d["queue"] = queue
        d["alerts"] = alerts
    elif chapter == 3:
        d["retry"] = retry
        d["mirrors"] = mirror_nodes
    elif chapter == 4:
        d["alerts"] = alerts
        d["mirrors"] = mirror_nodes
    else:
        picks = rng.sample(["retry", "queue", "alerts", "trace"], 2)
        pool = {"retry": retry, "queue": queue, "alerts": alerts, "trace": trace}
        for key in ["retry", "queue", "alerts", "trace"]:
            if key in picks:
                d[key] = pool[key]
    return d


def flatten(lines):
    out = []
    for li, line in enumerate(lines):
        for ti, tok in enumerate(line["tokens"]):
            out.append((li, ti, tok))
    return out


def is_key(tok):
    return bool(re.fullmatch(r'"[a-z_]+":', tok))


def is_string_value(tok):
    return tok.startswith('"') and not tok.endswith('":')


def is_scalar_value(tok):
    return not is_key(tok) and tok not in ("{", "}", "},", "[", "]", "],")


def candidates(lines, etype):
    res = []
    for li, line in enumerate(lines):
        for ti, tok in enumerate(line["tokens"]):
            ok = False
            if etype == "missing_quote":
                ok = is_string_value(tok) and '"' in tok[1:]
            elif etype == "extra_comma":
                ok = is_scalar_value(tok) and tok.endswith(",")
            elif etype == "missing_comma":
                ok = is_scalar_value(tok) and tok.endswith(",")
            elif etype == "wrong_bracket":
                ok = tok in ("{", "}", "},", "[", "]", "],")
            elif etype == "misspelled_key":
                ok = is_key(tok)
            elif etype == "bad_literal":
                base = tok.rstrip(",")
                ok = base in ("true", "false", "null")
            elif etype == "missing_colon":
                ok = is_key(tok)
            elif etype == "stray_semicolon":
                ok = is_scalar_value(tok) and tok.endswith(",")
            if ok:
                res.append((li, ti, tok))
    return res


def corrupt(clean, etype):
    """Return (broken, [decoys]). Correct option is clean."""
    if etype == "missing_quote":
        if clean.endswith('",'):
            broken = clean[:-2] + ","
        else:
            broken = clean[:-1]
        base = clean[1:clean.rfind('"')]
        decoys = ['"' + base + '"', base + (',' if clean.endswith(',') else '')]
    elif etype == "extra_comma":
        broken = clean + ","
        decoys = [clean + ",,", clean[:-1] + ";"]
    elif etype == "missing_comma":
        broken = clean[:-1]
        decoys = [clean[:-1] + ";", clean + ","]
    elif etype == "wrong_bracket":
        table = {"{": "[", "},':": "", "}, ": ""}
        if clean == "{":
            broken = "["
            decoys = ["{{", "}"]
        elif clean == "[":
            broken = "{"
            decoys = ["[[", "}"]
        elif clean == "}":
            broken = "]"
            decoys = ["}}", ")"]
        elif clean == "},":
            broken = "],"
            decoys = ["},,", ")"]
        elif clean == "]":
            broken = "}"
            decoys = ["]]", ")"]
        elif clean == "],":
            broken = "},"
            decoys = ["],,", ")"]
        else:
            raise ValueError(clean)
    elif etype == "misspelled_key":
        key = clean[1:-2]
        if len(key) > 4:
            typo = key[:-2] + key[-1] + key[-2]
        else:
            typo = key + key[-1]
        broken = '"' + typo + '":'
        decoys = ['"' + key + 's":', '"' + key + '_v2":']
    elif etype == "bad_literal":
        suffix = "," if clean.endswith(",") else ""
        base = clean[:-1] if suffix else clean
        typo_map = {"true": "ture", "false": "flase", "null": "nul"}
        broken = typo_map[base] + suffix
        others = [x for x in ["true", "false", "null"] if x != base][:2]
        decoys = [o + suffix for o in others]
    elif etype == "missing_colon":
        key = clean[1:-2]
        broken = '"' + key + '"'
        decoys = ['"' + key + '",', '"' + key + '";']
    elif etype == "stray_semicolon":
        broken = clean[:-1] + ";"
        decoys = [clean[:-1] + ";;", clean[:-1]]
    else:
        raise ValueError(etype)

    # Deduplicate decoys and keep them distinct from the correct option.
    out = []
    for d in decoys:
        if d != clean and d not in out:
            out.append(d)
    filler = ["~", "~,"]
    fi = 0
    while len(out) < 2:
        if filler[fi] not in out and filler[fi] != clean:
            out.append(filler[fi])
        fi += 1
    return broken, out[:2]


def validator_text(etype, ln, col, clean):
    if etype == "missing_quote":
        tail = "unterminated string"
    elif etype == "extra_comma":
        tail = "unexpected ','"
    elif etype == "missing_comma":
        tail = "expected ','"
    elif etype == "wrong_bracket":
        tail = "unmatched bracket"
    elif etype == "misspelled_key":
        tail = "unknown key " + clean
    elif etype == "bad_literal":
        tail = "invalid literal"
    elif etype == "missing_colon":
        tail = "expected ':'"
    else:
        tail = "unexpected ';'"
    return "line %02d, col %02d: %s" % (ln, col, tail)


def build_level(seed, chapter, num, filename):
    rng = random.Random(seed)
    obj = make_config(rng, chapter)
    lines = [{"indent": 0, "tokens": ["{"]}]
    emit_obj(obj, 1, lines)
    lines.append({"indent": 0, "tokens": ["}"]})
    etype = rng.choice(CHAPTER_TYPES[chapter])
    cands = candidates(lines, etype)
    if not cands:
        # Fall back to an error class that always has a target in this document.
        for alt in ALL_TYPES:
            cands = candidates(lines, alt)
            if cands:
                etype = alt
                break
    li, ti, clean = rng.choice(cands)
    broken, decoys = corrupt(clean, etype)
    options = [clean] + decoys
    rng.shuffle(options)
    ans = options.index(clean)
    col = 2 * lines[li]["indent"] + sum(len(t) + 1 for t in lines[li]["tokens"][:ti]) + 1
    vtext = validator_text(etype, li + 1, col, clean)
    tok_lines = []
    for i, line in enumerate(lines):
        toks = list(line["tokens"])
        if i == li:
            toks[ti] = broken
        tok_lines.append({"indent": line["indent"], "tokens": toks})
    level = {
        "id": "arc-%02d" % num,
        "num": num,
        "chapter": chapter,
        "file": filename,
        "etype": etype,
        "lines": tok_lines,
        "bad_line": li,
        "bad_tok": ti,
        "options": options,
        "answer": ans,
        "validator": vtext,
    }
    # Validate the repaired form as strict JSON.
    repaired = "\n".join("  " * l["indent"] + " ".join(l["tokens"]) for l in lines)
    json.loads(repaired)
    return level


def repaired_text(level):
    lines = []
    for li, line in enumerate(level["lines"]):
        toks = list(line["tokens"])
        if li == level["bad_line"]:
            toks[level["bad_tok"]] = level["options"][level["answer"]]
        lines.append("  " * line["indent"] + " ".join(toks))
    return "\n".join(lines)


def main():
    levels = []
    num = 0
    for ch in CHAPTERS:
        for k in range(ch["count"]):
            num += 1
            fname = FILES[(num - 1) % len(FILES)]
            # Retry a different seed if the chosen file name repeats exactly.
            lvl = build_level(91000 + num * 37, ch["id"], num, fname)
            levels.append(lvl)
    assert len(levels) == 80
    daily = []
    for doy in range(366):
        month = 1
        day = doy + 1
        mdays = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        while day > mdays[month - 1]:
            day -= mdays[month - 1]
            month += 1
        key = "%02d-%02d" % (month, day)
        ch = doy % 6
        fname = FILES[(doy * 3 + 5) % len(FILES)]
        lvl = build_level(500000 + doy * 101 + 7, ch, 1000 + doy, fname)
        lvl["key"] = key
        lvl["id"] = "daily-" + key
        daily.append(lvl)
    counts = {}
    for lv in levels:
        counts[lv["etype"]] = counts.get(lv["etype"], 0) + 1
    out = {"schema": 1, "levels": levels, "daily": daily,
           "chapters": CHAPTERS, "error_types": ERROR_TYPES}
    DATA.parent.mkdir(parents=True, exist_ok=True)
    DATA.write_text(json.dumps(out, indent=1, ensure_ascii=True), encoding="utf-8")
    print("wrote", DATA, "levels", len(levels), "daily", len(daily))
    print("types", counts)
    for lv in levels[:3]:
        print("---", lv["id"], lv["file"], lv["etype"], lv["validator"])
        print("   bad", lv["bad_line"], lv["bad_tok"], "options", lv["options"], "ans", lv["answer"])
    print(levels[0]["lines"])


if __name__ == "__main__":
    main()