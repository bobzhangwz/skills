# Skills CLI workflow

## Key distinction

- `npx skills@latest add <source>` discovers and adds skills, then writes `skills-lock.json`.
- `npx skills@latest install --agent claude-code` restores only skills already recorded in `skills-lock.json`.
- Fresh clones must run `npx skills install`; it cannot discover the initial sources by itself.
- Installed files under `.agents/skills/` and `.claude/skills/` are generated artifacts and must not be edited or committed in target repositories.

## Initial bootstrap commands

Run from the target repository root.

The common `.gitignore` template is written first and already ignores both generated roots, so the add commands use `--no-gitignore` to avoid writing a long managed list of per-skill entries. Use `--symlink` to keep `.claude/skills/*` linked to the canonical `.agents/skills/*` tree.

```bash
npx -y skills@latest add mattpocock/skills \
  --skill '*' \
  --agent claude-code \
  --symlink \
  --yes \
  --no-gitignore

npx -y skills@latest add wondelai/skills \
  --skill clean-architecture \
  --skill clean-code \
  --skill domain-driven-design \
  --agent claude-code \
  --symlink \
  --yes \
  --no-gitignore

npx -y skills@latest add bobzhangwz/skills \
  --skill c4-architecture \
  --agent claude-code \
  --symlink \
  --yes \
  --no-gitignore

npx -y skills@latest install --agent claude-code
npx -y skills@latest list
```

Repeated `--skill` flags were verified with `skills` 1.13.1. The Matt source currently discovers 39 skills; the two add commands together produced 42 locked skills in the temporary smoke repository.

## Required entries

`skills-lock.json` must contain:

- Matt Pocock skills from `mattpocock/skills`, including `setup-matt-pocock-skills` and `domain-modeling`;
- `clean-architecture`, `clean-code`, and `domain-driven-design` from `wondelai/skills`;
- `c4-architecture` from `bobzhangwz/skills`, which owns the C4 file contract and PR drift workflow.

The lockfile is committed. The generated skill directories are ignored:

```gitignore
.agents/skills/
.claude/skills/
```

If the target already tracks those paths, do not `git rm --cached` without explicit confirmation. Report the tracked files and provide the migration command for later approval.

Verify the ignore contract after installation:

```bash
git check-ignore -v .agents/skills/domain-modeling .claude/skills/domain-modeling
git status --short
```

Both paths must resolve to ignore rules and must not appear as untracked files. In smoke testing, the CLI's own `--gitignore` flag wrote per-skill `.claude/skills/<name>` entries but did not broadly ignore `.agents/skills/`; the bootstrap-owned `.gitignore` is therefore the authoritative rule.

## Fresh-clone restore instructions

The generated README/AGENTS instructions must include:

```bash
npx -y skills@latest install --agent claude-code
```

Use `--frozen-lockfile` in CI when hashes are expected to match. Use `--no-frozen-lockfile` only when intentionally updating the lockfile.

## Skill-family routing

- `domain-modeling`: glossary terms, glossary maps, and ADR content/format.
- `setup-matt-pocock-skills`: one-time issue-tracker, triage-label, and domain-docs agent setup.
- `clean-architecture`: dependency direction, use cases, adapters, boundaries.
- `clean-code`: naming, functions, comments, tests, and review cleanup.
- `domain-driven-design`: bounded contexts, ubiquitous language, context relationships.
- `c4-architecture`: create/update/review `c4context.md`, `c4container.md`, and per-module `c4component.md`, including PR architecture-drift checks.

Do not copy these skills' bodies into `AGENTS.md`. The installed `SKILL.md` files are the source of truth for their instructions.
