#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for f in install.sh files/system/usr/bin/* files/system/usr/libexec/vanta/* tools/*.sh; do bash -n "$f"; done
node --check files/system/usr/share/vanta-tab-bridge-src/worker.js
node --test tests/test_tiling.js
python3 tests/test_bridge.py
python3 - <<'PY'
from pathlib import Path
import xml.etree.ElementTree as ET
for p in Path('files/system').rglob('*.xml'): ET.parse(p)
assert not list(Path('files/system').rglob('*projects-sync*'))
assert not Path('.github/workflows/iso.yml').exists()
assert not Path('.github/workflows/build.yml').exists()
assert not Path('recipes/recipe.yml').exists()
for path in ('files/system/etc/vanta/user-dirs.dirs', 'files/system/usr/bin/vanta-home', 'files/system/usr/bin/vanta-record', 'files/system/usr/bin/vanta-shot'):
    assert '$HOME/media/' not in Path(path).read_text().replace('$HOME/media/Vanta-', '').replace('$HOME/media/$(date', ''), f'Unexpected media subdirectory: {path}'
print('Source configuration checks: OK')
PY
