"""Exercise both entry points with the Luau CLI and local Roblox doubles."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def module_tree():
    """Run unmodified ModuleScripts against a small, cached require implementation."""
    parts = ["""
local root = {}
local factories, cache = {}, {}
local function require(node)
    assert(node, "ModuleScript not found")
    if cache[node] == nil then
        cache[node] = assert(factories[node], "Expected a ModuleScript")(node)
    end
    return cache[node]
end
"""]
    source = ROOT / "Module"
    for path in sorted(source.rglob("*")):
        parent = "root" + "".join("." + part for part in path.parent.relative_to(source).parts)
        node = parent + "." + path.stem
        if path == source / "init.luau":
            node = "root"
        else:
            parts.append(f"{node} = {{Parent = {parent}}}")
        if path.suffix == ".luau":
            parts.append(f"factories[{node}] = function(script)\n{read(path)}\nend")
    parts.append("local function entry() return require(root) end")
    return "\n".join(parts)


def run(cli, source):
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "suite.luau"
        path.write_text(source, encoding="utf-8")
        subprocess.run([cli, str(path)], check=True, timeout=60)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--static", action="store_true", help="Only check build and API declarations")
    args = parser.parse_args()
    subprocess.run([sys.executable, str(ROOT / "build.py"), "--check"], check=True)
    bundle = read("dist/StealthxUI.luau")
    forbidden = re.search(
        r"\b(?:StartAnnouncements|StartPolling|SafeHttpGet|HttpGet|HttpPost|RequestAsync|"
        r"GetAsync|PostAsync|http_request|httpRequest|AnnouncementUrl|AnnouncementFallbackUrl)\b",
        bundle,
    )
    if forbidden:
        raise SystemExit(f"Unexpected networking API in standalone build: {forbidden.group()}")
    methods = set(re.findall(r"function (\w+[.:]\w+)\(", bundle))
    methods.update(re.findall(r"(Interface\.Create\w+) = Create", bundle))
    missing = set(read("tests/api.txt").splitlines()) - methods
    if missing:
        raise SystemExit(f"Missing API: {sorted(missing)}")
    if re.search(r"\b(?:require|loadstring)\s*\(|https?://[\w.-]+", bundle):
        raise SystemExit("Unexpected external dependency or hardcoded URL")
    print("PASS API declarations and standalone dependency check", flush=True)
    if args.static:
        return
    cli = os.environ.get("LUAU", "luau")
    if not shutil.which(cli):
        raise SystemExit("Install Luau CLI or set LUAU to its path. Use --static for Python-only checks.")
    mock = read("tests/mock.luau")
    integration = read("tests/integration.luau")
    client = read("tests/client.luau")
    example = read("examples/Demo.client.luau")
    docs = "\n".join(re.findall(r"```luau\n(.*?)```", read("README.md"), re.S))
    entries = {
        "Module": module_tree(),
        "standalone": f"local function entry()\n{bundle}\nend",
    }
    for name, entry in entries.items():
        print("Testing", name, flush=True)
        run(cli, "\n".join([mock, entry, integration]))
        client_suite = [
            mock,
            "isfile, readfile, writefile, request = nil, nil, nil, nil",
            entry,
            client,
            "local function demo()",
            example,
            "end",
            read("tests/demo.luau"),
            "local function quickstart()",
            docs,
            "window:LoadAllTabs()",
            "assert(window.Flags.glass and window.Flags.opacity)",
            "window:Unload()",
            "end",
            "quickstart()",
            'assert(requestCount == 0, "Unexpected request in README example")',
            'print("PASS README examples")',
        ]
        run(cli, "\n".join(client_suite))


if __name__ == "__main__":
    main()
