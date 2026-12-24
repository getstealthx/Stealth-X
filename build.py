"""Bundle the ModuleScript tree into a single Luau source file."""

import argparse
from itertools import count
from pathlib import Path
import re
import textwrap
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / "Module"
OUTPUT = ROOT / "dist" / "StealthxUI.luau"
IMPORT = re.compile(r"local (\w+) = require\(script((?:\.\w+)+)\)")
LICENSE = (ROOT / "LICENSE").read_text(encoding="utf-8").strip()
NOTICE = f"--[[\n{LICENSE}\n]]\n"
HEADER = "-- StealthxUI | Generated from Module/ by build.py.\n" + NOTICE + "local modules = {}\n"


def model():
    """Map init.luau to its parent ModuleScript and retain the folder hierarchy."""
    referents = count(1)
    document = ET.Element("roblox", version="4")
    for value in ("null", "nil"):
        ET.SubElement(document, "External").text = value

    def add(parent, path, name):
        source = path / "init.luau" if path.is_dir() else path
        kind = "ModuleScript" if source.is_file() else "Folder"
        item = ET.SubElement(parent, "Item", {"class": kind, "referent": f"RBX{next(referents)}"})
        properties = ET.SubElement(item, "Properties")
        ET.SubElement(properties, "string", name="Name").text = name
        if kind == "ModuleScript":
            code = source.read_text(encoding="utf-8")
            ET.SubElement(properties, "ProtectedString", name="Source").text = (
                NOTICE + code if path == SOURCE else code
            )
        if path.is_dir():
            for child in sorted(path.iterdir()):
                if child.is_dir() or (child.suffix == ".luau" and child != source):
                    add(item, child, child.stem)

    add(document, SOURCE, "StealthxUI")
    ET.indent(document, space="  ")
    return ET.tostring(document, encoding="utf-8", xml_declaration=True) + b"\n"


def resolve(module, expression):
    parts = [] if module == "init" else module.split("/")
    for segment in expression.lstrip(".").split("."):
        if segment == "Parent":
            if not parts:
                raise ValueError(f"{module}: import outside Module/")
            parts.pop()
        else:
            parts.append(segment)
    return "/".join(parts) or "init"


def bundle():
    files = {p.relative_to(SOURCE).with_suffix("").as_posix(): p for p in SOURCE.rglob("*.luau")}
    included = set()
    stack = []
    sections = [HEADER]

    def visit(name):
        if name in included:
            return
        if name in stack:
            raise ValueError("Circular import: " + " -> ".join(stack + [name]))
        if name not in files:
            raise ValueError(f"Missing Module/{name}.luau, imported by {stack[-1] if stack else 'build'}")
        stack.append(name)
        lines = []
        for number, line in enumerate(files[name].read_text(encoding="utf-8").splitlines(), 1):
            match = IMPORT.fullmatch(line)
            if match:
                variable, expression = match.groups()
                dependency = resolve(name, expression)
                visit(dependency)
                line = f'local {variable} = modules["{dependency}"]'
            elif re.search(r"\brequire\s*\(", line):
                raise ValueError(f"{name}:{number}: use a top-level local import via script")
            lines.append(line)
        stack.pop()
        included.add(name)
        body = "\n".join(lines)
        if name != "init":
            body = textwrap.indent(body, "\t")
            body = f'modules["{name}"] = (function()\n{body}\nend)()'
        sections.append(f"-- Module/{name}.luau\n{body}\n")

    visit("init")
    unused = sorted(set(files) - included)
    if unused:
        raise ValueError("Unreferenced modules: " + ", ".join(unused))
    return "\n".join(sections).encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Check for stale output without writing")
    parser.add_argument("--model", action="store_true", help="Also build dist/StealthxUI.rbxmx for Studio")
    args = parser.parse_args()
    outputs = {OUTPUT: bundle()}
    if args.model:
        outputs[OUTPUT.with_suffix(".rbxmx")] = model()
    for path, data in outputs.items():
        if args.check:
            if not path.is_file() or path.read_bytes() != data:
                raise SystemExit(f"Missing or stale output: {path.name}")
            print("Verified", path.relative_to(ROOT))
        else:
            path.parent.mkdir(exist_ok=True)
            path.write_bytes(data)
            print("Built", path.relative_to(ROOT), f"({len(data):,} bytes)")


if __name__ == "__main__":
    main()
