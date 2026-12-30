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

cp -R "$template_dir/common/." "$tmp/"
cp "$template_dir/modules/ARCHITECTURE.md.tmpl" "$tmp/MODULE-ARCHITECTURE.md"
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

pre-commit run --all-files

echo "Common template smoke test passed: $tmp"
