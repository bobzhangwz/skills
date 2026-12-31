#!/usr/bin/env bash
set -euo pipefail

skill_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo_root="$(cd "$skill_dir/../.." && pwd)"

required_files=(
  SKILL.md
  references/inputs.md
  references/target-layout.md
  references/tooling.md
  references/skills-cli.md
  references/architecture-governance.md
  references/documentation.md
  references/matt-setup-handoff.md
  references/stacks/typescript.md
  references/stacks/python.md
  references/stacks/dotnet.md
  references/stacks/ruby.md
  references/stacks/rust.md
  references/stacks/zig.md
  references/stacks/go.md
  references/stacks/java.md
  references/stacks/php.md
  templates/common/.editorconfig
  templates/common/.envrc
  templates/common/.env.dev.example
  templates/common/.gitignore.tmpl
  templates/common/.oxfmtrc.json
  templates/common/.pre-commit-config.yaml.tmpl
  templates/common/README.md.tmpl
  templates/common/devbox.json.tmpl
  templates/common/AGENTS.md.tmpl
  templates/common/ARCHITECTURE.md.tmpl
  templates/common/ARCHITECTURE-MAP.md.tmpl
  templates/common/GLOSSARY.md.tmpl
  templates/common/GLOSSARY-MAP.md.tmpl
  templates/common/docs/adr/README.md
  templates/common/docs/adr/0001-architecture-enforcement.md.tmpl
  templates/common/docs/agents/skills.md.tmpl
  templates/common/.github/pull_request_template.md
  templates/modules/ARCHITECTURE.md.tmpl
  scripts/smoke-test-common.sh
  ../c4-architecture/SKILL.md
  ../c4-architecture/references/mermaid-c4-cheatsheet.md
  ../c4-architecture/references/review-checklist.md
  ../c4-architecture/references/sources.md
  ../c4-architecture/templates/c4context.md
  ../c4-architecture/templates/c4container.md
  ../c4-architecture/templates/c4component.md
)

for rel in "${required_files[@]}"; do
  if [[ ! -s "$skill_dir/$rel" ]]; then
    printf 'Missing or empty: %s\n' "$rel" >&2
    exit 1
  fi
done

grep -q '^name: repo-bootstrap$' "$skill_dir/SKILL.md"
grep -q '^description: ' "$skill_dir/SKILL.md"
grep -q '^name: c4-architecture$' "$repo_root/skills/c4-architecture/SKILL.md"

if grep -nE 'TODO|FIXME|lorem ipsum' \
  "$skill_dir/SKILL.md" \
  "$skill_dir/references"/*.md \
  "$skill_dir/references/stacks"/*.md \
  "$repo_root/skills/c4-architecture/SKILL.md" \
  "$repo_root/skills/c4-architecture/references"/*.md; then
  echo "Found unresolved TODO/FIXME/placeholder prose." >&2
  exit 1
fi

echo "repo-bootstrap skill structure OK: ${#required_files[@]} required files present."
