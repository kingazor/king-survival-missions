from pathlib import Path
import subprocess
import sys

from luaparser import ast

ROOT = Path(__file__).resolve().parents[1]
IGNORED = {'.git', 'node_modules', '.venv', 'venv', '__pycache__'}


def project_files(pattern):
    return sorted(
        path for path in ROOT.rglob(pattern)
        if not IGNORED.intersection(path.relative_to(ROOT).parts)
    )


failed = False

for path in project_files('*.lua'):
    relative = path.relative_to(ROOT)
    code = path.read_text(encoding='utf-8').replace('async function', 'function')
    try:
        ast.parse(code)
    except Exception as exc:
        failed = True
        print(f'FAIL {relative}: {exc}')
    else:
        print(f'OK {relative}')

for path in project_files('*.js'):
    relative = path.relative_to(ROOT)
    result = subprocess.run(
        ['node', '--check', str(path)],
        capture_output=True,
        text=True
    )
    if result.returncode != 0:
        failed = True
        print(f'FAIL {relative}:\n{result.stderr}')
    else:
        print(f'OK {relative}')

if failed:
    sys.exit(1)

print('Validation OK')
