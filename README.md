# Skills

Reusable agent skills published for installation with the [`skills`](https://www.npmjs.com/package/skills) CLI.

## Available skills

### `repo-bootstrap`

Bootstraps a new repository with:

- Devbox and direnv with `.env.dev`;
- pre-commit, EditorConfig, and oxfmt for TOML/Markdown/YAML/JSON;
- Matt Pocock, Wondelai, and `c4-architecture` skills restored from a committed lockfile;
- stack-specific ArchUnit-style architecture tests;
- a one-entry modular-monolith layout with domain-oriented modules;
- a project `README.md` with quickstart and the Matt Pocock `grill-with-docs` → `to-spec` → `to-tickets` → `implement` → `code-review` workflow;
- root/module `ARCHITECTURE.md`, architecture and glossary maps, glossaries, and ADRs;
- root `c4context.md` and `c4container.md`, plus `c4component.md` for every module/package;
- PR-time C4 review/update guidance and pull-request checklist;
- concise `AGENTS.md` routing;
- the explicit final `setup-matt-pocock-skills` handoff.

### `c4-architecture`

Maintains C4 documentation in the repository-specific contract:

- `c4context.md` at the repository root;
- `c4container.md` at the repository root;
- `c4component.md` beside every module/package;
- PR review guidance for architecture drift and affected diagram updates.

## Install

Global installation for repeated repository setup:

```bash
npx -y skills@latest add bobzhangwz/skills \
  --skill repo-bootstrap \
  --skill c4-architecture \
  -g --agent claude-code --symlink --yes
```

Install only the C4 skill globally:

```bash
npx -y skills@latest add bobzhangwz/skills \
  --skill c4-architecture \
  -g --agent claude-code --symlink --yes
```

Project-local installation:

```bash
npx -y skills@latest add bobzhangwz/skills \
  --skill repo-bootstrap \
  -p --agent claude-code --symlink --yes --gitignore
```

List skills in this repository without installing:

```bash
npx -y skills@latest add bobzhangwz/skills --list
```

After cloning a repository that records skills in `skills-lock.json`:

```bash
npx -y skills@latest install --agent claude-code
```

## Development

Skill sources live under [`skills/`](./skills/): [`repo-bootstrap`](./skills/repo-bootstrap/) and [`c4-architecture`](./skills/c4-architecture/). Stack-specific bootstrap details are disclosed through reference files under `skills/repo-bootstrap/references/stacks/`.

Validate discovery locally:

```bash
npx -y skills@latest add . --list
```

Run the skill's structural validation and common-template smoke test:

```bash
./skills/repo-bootstrap/scripts/validate-skill.sh
./skills/repo-bootstrap/scripts/smoke-test-common.sh
```
