# Skills

Reusable agent skills published for installation with the [`skills`](https://www.npmjs.com/package/skills) CLI.

## Available skills

### `repo-bootstrap`

Bootstraps a new repository with:

- Devbox and direnv with `.env.dev`;
- pre-commit, EditorConfig, and oxfmt for TOML/Markdown/YAML/JSON;
- Matt Pocock and Wondelai skills restored from a committed lockfile;
- stack-specific ArchUnit-style architecture tests;
- a one-entry modular-monolith layout with domain-oriented modules;
- root/module `ARCHITECTURE.md`, architecture and glossary maps, glossaries, and ADRs;
- concise `AGENTS.md` routing;
- the explicit final `setup-matt-pocock-skills` handoff.

## Install

Global installation for repeated repository setup:

```bash
npx -y skills@latest add bobzhangwz/skills \
  --skill repo-bootstrap \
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

The skill source lives in [`skills/repo-bootstrap/`](./skills/repo-bootstrap/). Stack-specific details are disclosed through reference files under `skills/repo-bootstrap/references/stacks/`.

Validate discovery locally:

```bash
npx -y skills@latest add . --list
```

Run the skill's structural validation and common-template smoke test:

```bash
./skills/repo-bootstrap/scripts/validate-skill.sh
./skills/repo-bootstrap/scripts/smoke-test-common.sh
```
