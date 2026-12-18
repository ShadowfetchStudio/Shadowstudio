"""Count production source in a clean checkout, including comments and blank lines."""
from pathlib import Path
import json

root = Path(__file__).resolve().parents[1]
origins = json.loads((root / 'Origins.json').read_text())
total = sum(repo['lines'] for repo in origins.values())
native = total - origins['videoshadows']['qt_lines']
files = [root / 'Engine/engine_run.py']
for folder in ['Sources', 'Resources', 'Engine/videoshadows']:
    files.extend(p for p in (root / folder).rglob('*')
                 if p.suffix in {'.c', '.h', '.py', '.swift'} and '.venv' not in p.parts)
current = sum(len(p.read_bytes().splitlines()) for p in files)
for name, before in [('Six repositories', total), ('Mac sources without Qt', native)]:
    print(f'{name}: {before:,} -> {current:,} ({(1 - current / before):.2%} reduction)')
    print(f'Additional lines to reach 15%: {max(0, current - before * 85 // 100):,}')
