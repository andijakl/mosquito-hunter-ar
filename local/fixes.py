#!/usr/bin/env python3
"""Checks whether our fixes are still part of the project after a Pillowfort update.

  python3 local/fixes.py           only check, changes nothing
  python3 local/fixes.py --apply   restore missing fixes (backup in local/backup)

The fixes are read from pillowfort-prompt.md (motion, camera), pillowfort-prompt-depth.md (depth), and
pillowfort-prompt-ui.md (user interface),
so these files are the only place to maintain them.
"""
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROMPT = (ROOT / "pillowfort-prompt.md").read_text(encoding="utf-8")
DEPTH_PROMPT = (ROOT / "pillowfort-prompt-depth.md").read_text(encoding="utf-8")
UI_PROMPT = (ROOT / "pillowfort-prompt-ui.md").read_text(encoding="utf-8")
DEPTH_CAMERA, DEPTH_OVERLAY = DEPTH_PROMPT.split("\n## 3. ")
UI_ARENA, UI_TITLE = UI_PROMPT.split("\n## 2. ")
CAMERA = ROOT / "scripts/camera_feed_controller.gd"
ARENA = ROOT / "scripts/game_arena.gd"
OVERLAY = ROOT / "scripts/ar_scan_overlay.gd"
TITLE = ROOT / "scripts/title_screen.gd"
CODE = r"```gdscript\n(.*?)\n```"
FUNC = r"(?m)^(?:static )?func "


def functions(code):
    """Splits code into {name: (doc comment, function text)}."""
    result, starts = {}, [m.start() for m in re.finditer(FUNC, code)]
    for i, start in enumerate(starts):
        text = code[start:starts[i + 1] if i + 1 < len(starts) else len(code)]
        # The function ends before the next unindented line (doc comment, variable, ...)
        lines = text.split("\n")
        end, open_brackets = 1, lines[0].count("(") - lines[0].count(")")
        while end < len(lines) and (open_brackets > 0 or not lines[end] or lines[end][0] == "\t"):
            open_brackets += lines[end].count("(") - lines[end].count(")") if open_brackets > 0 else 0
            end += 1
        doc = re.search(r"((?:^##[^\n]*\n)*)\Z", code[:start], re.M).group(1)
        name = re.match(r"(?:static )?func (\w+)", text).group(1)
        result[name] = (doc, "\n".join(lines[:end]).rstrip())
    return result


def contains_lines(text, wanted):
    """True if all lines are there in the same order. Additional lines are allowed."""
    lines = iter(text.split("\n"))
    return all(any(line == have for have in lines) for line in wanted.split("\n"))


def handle_edits(code, prompt, expected, prefix, report):
    pattern = (r"\*\*([A-Z]|\d+)\.\*\*(?:(?!\*\*(?:[A-Z]|\d+)\.\*\*).)*?Find:\n" + CODE + r"\nReplace with:\n" + CODE)
    edits = re.findall(pattern, prompt, re.S)
    if len(edits) != expected:
        sys.exit("Prompt file: expected %d find/replace edits, found %d" % (expected, len(edits)))
    for name, old, new in edits:
        name = prefix + name
        if new in code:
            report("ok", "edit " + name)
        elif code.count(old + "\n") == 1:
            code = code.replace(old + "\n", new + "\n")
            report("missing", "edit " + name)
        else:
            report("manual", "edit %s: neither the old nor the new code was found" % name)
    if "_prev_luma" in code:
        code = code.replace("_prev_luma.clear()", "_ref_luma.clear()")
        report("missing", "edit F")
    return code


def handle_functions(code, wanted, report):
    for name, (doc, text) in functions(wanted).items():
        current = functions(code).get(name)
        if current is None:
            code = code.rstrip("\n") + "\n\n\n" + doc + text + "\n"
            report("missing", "function " + name)
        elif current[1] == text:
            report("ok", "function " + name)
        elif contains_lines(current[1], text):
            report("extended", "function " + name)
        else:
            code = code.replace(current[0] + current[1], (doc or current[0]) + text, 1)
            report("missing", "function %s (was different)" % name)
    return code


def main():
    apply = "--apply" in sys.argv[1:]
    counts = dict.fromkeys(("ok", "extended", "missing", "manual"), 0)
    labels = {"ok": "OK       ", "extended": "OK, extended by Pillowfort ",
              "missing": "RESTORED " if apply else "MISSING  ", "manual": "MANUAL   "}

    def report(state, text):
        counts[state] += 1
        print("  " + labels[state] + text)

    def block(marker):
        return re.search(marker + r"[^\n]*\n" + CODE, PROMPT, re.S).group(1)

    results = {}
    print(CAMERA.relative_to(ROOT))
    code = handle_edits(CAMERA.read_text(encoding="utf-8"), PROMPT, 10, "", report)
    code = handle_functions(code, block(r"\*\*L\.\*\*") + "\n\n\n" + block(r"\*\*M\.\*\*"), report)
    code = handle_edits(code, DEPTH_CAMERA, 28, "depth ", report)
    code = handle_functions(code, re.search(r"## 2\. Functions.*?" + CODE, DEPTH_CAMERA, re.S).group(1), report)
    for name in re.findall(r"`(\w+)`", re.search(r"\nDelete (.*?)\.", DEPTH_PROMPT).group(1)):
        if name in functions(code):
            code = code.replace("".join(functions(code)[name]), "", 1)
            report("missing", "removal of " + name)
    code = re.sub(r"\n{4,}", "\n\n\n", code).rstrip("\n") + "\n"
    results[CAMERA] = code
    print(OVERLAY.relative_to(ROOT))
    results[OVERLAY] = handle_edits(OVERLAY.read_text(encoding="utf-8"), DEPTH_OVERLAY, 2, "depth display ", report)

    print(ARENA.relative_to(ROOT))
    code = handle_functions(ARENA.read_text(encoding="utf-8"), block("Replace the function `_on_camera_motion_delta`"), report)
    code = handle_edits(code, UI_ARENA, 2, "ui ", report)
    results[ARENA] = handle_functions(code, re.search(r"Add this function.*?" + CODE, UI_ARENA, re.S).group(1), report)

    print(TITLE.relative_to(ROOT))
    results[TITLE] = handle_edits(TITLE.read_text(encoding="utf-8"), UI_TITLE, 1, "ui ", report)

    print("export_presets.cfg")
    preset = ROOT / "export_presets.cfg"
    if preset.exists() and 'include_filter="*.json"' in preset.read_text(encoding="utf-8"):
        report("ok", "web export preset")
    else:
        report("manual", "web export preset missing or without *.json, see local/UPDATE.md")

    print("local/pillowfort_bridge.js")
    provided = (ROOT / "local/pillowfort_bridge.js").read_text(encoding="utf-8")
    used = set()
    for script in (ROOT / "pillowfort").glob("*.gd"):
        used.update(re.findall(r"bridge\.(\w+)\(", script.read_text(encoding="utf-8")))
    unknown = sorted(name for name in used if not re.search(r"\b%s\(" % name, provided))
    if used and not unknown:
        report("ok", "provides everything the scripts in pillowfort/ use")
    else:
        report("manual", "Pillowfort changed its interface, add to the bridge: %s" % (", ".join(unknown) or "unknown"))

    if apply:
        for path, text in results.items():
            if text != path.read_text(encoding="utf-8"):
                (ROOT / "local/backup").mkdir(exist_ok=True)
                shutil.copy2(path, ROOT / "local/backup" / path.name)
                path.write_text(text, encoding="utf-8")
                print("Changed %s, previous version is in local/backup" % path.relative_to(ROOT))

    if counts["manual"] or (counts["missing"] and not apply):
        print("\nResult: %d missing, %d to be fixed manually" % (counts["missing"], counts["manual"]))
        return 1
    print("\nResult: all fixes are in place")
    return 0


if __name__ == "__main__":
    sys.exit(main())
