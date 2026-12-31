#!/usr/bin/env bash
set -euo pipefail

skill_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
template_dir="$skill_dir/templates"
tmp="$(mktemp -d /tmp/repo-bootstrap-common-smoke.XXXXXX)"

cleanup() {
  code=$?
  if [[ $code -eq 0 ]]; then
    rm -rf "$tmp"
  else
    echo "Smoke test failed; temporary repository retained at $tmp" >&2
  fi
  exit "$code"
}
trap cleanup EXIT

c4_template_dir="$skill_dir/../c4-architecture/templates"

cp -R "$template_dir/common/." "$tmp/"
cp "$template_dir/modules/ARCHITECTURE.md.tmpl" "$tmp/MODULE-ARCHITECTURE.md"
cp "$c4_template_dir/c4context.md" "$tmp/c4context.md"
cp "$c4_template_dir/c4container.md" "$tmp/c4container.md"
mkdir -p "$tmp/contexts/core"
cp "$c4_template_dir/c4component.md" "$tmp/contexts/core/c4component.md"
cd "$tmp"

find . -type f -name '*.md.tmpl' -print0 | while IFS= read -r -d '' file; do
  mv "$file" "${file%.tmpl}"
done

python3 - <<'PY'
import pathlib
import re

for path in pathlib.Path('.').rglob('*'):
    if path.is_file():
        text = path.read_text()
        path.write_text(re.sub(r'\{\{[A-Z0-9_]+\}\}', 'true', text))
PY

mv .gitignore.tmpl .gitignore
mv devbox.json.tmpl devbox.json
mv .pre-commit-config.yaml.tmpl .pre-commit-config.yaml
cat > skills-lock.json <<'JSON'
{
  "skills": {},
  "version": 2
}
JSON

git init -b main >/dev/null
mkdir -p node_modules/dummy
printf 'module.exports = {};\n' > node_modules/dummy/index.js
cat > package-lock.json <<'JSON'
{
  "name": "common-template-smoke",
  "lockfileVersion": 3
}
JSON

npx --yes oxfmt@0.85.0 --write '**/*.{toml,md,markdown,yaml,yml,json,jsonc}' >/dev/null
git add -A

git check-ignore -q node_modules/dummy/index.js
if git status --short | grep -q 'node_modules/'; then
  echo "node_modules must be ignored by the generated .gitignore" >&2
  exit 1
fi

test -s README.md
test -s c4context.md
test -s c4container.md
test -s contexts/core/c4component.md
python3 - <<'PY'
from pathlib import Path
import re
for name in ('README.md', 'c4context.md', 'c4container.md', 'contexts/core/c4component.md'):
    path = Path(name)
    text = path.read_text()
    if text.count('```') % 2:
        raise SystemExit(f'Unbalanced code fences in {name}')
    if '{{' in text:
        raise SystemExit(f'Unresolved placeholder in {name}')

readme = Path('README.md').read_text()
missing = []
for match in re.finditer(r'\[[^\]]*\]\(([^)]+)\)', readme):
    target = match.group(1).split('#', 1)[0]
    if not target or re.match(r'^[a-z]+:', target):
        continue
    if not (Path('README.md').parent / target).resolve().exists():
        missing.append(target)
if missing:
    raise SystemExit(f'Missing README link targets: {missing}')
PY

if ! pre-commit run --all-files; then
  echo "First pre-commit run failed; rerunning to distinguish auto-fixes from real failures." >&2
  pre-commit run --all-files
fi

echo "Common template smoke test passed: $tmp"
