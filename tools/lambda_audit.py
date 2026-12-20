#!/usr/bin/env python3
"""List deferred lambdas (timer/tween/signal/call_deferred) in scripts/ whose body guards a
captured variable with is_instance_valid(x). Godot logs "Lambda capture at index N was freed"
when such a lambda runs after x is freed; the guard inside cannot help. Use a weakref instead.
Usage: python3 tools/lambda_audit.py [--all]  (--all also lists lambdas without a guard)"""
import re, sys, pathlib
DEFER = re.compile(r"create_timer|timeout\.connect|tween_callback|tween_method|call_deferred|\.connect\(|await")
rows = []
for p in sorted(pathlib.Path("scripts").rglob("*.gd")):
    lines = p.read_text(encoding="utf-8").splitlines()
    for i, l in enumerate(lines):
        if "func(" not in l or not DEFER.search(l):
            continue
        body = "\n".join(lines[i:i + 6])
        guards = sorted(set(re.findall(r"is_instance_valid\((\w+)\)", body)) - {"self"})
        if guards or "--all" in sys.argv:
            rows.append(f"{p}:{i+1}: guards {guards} | {l.strip()[:90]}")
print("\n".join(rows)); print(len(rows), "sites")
