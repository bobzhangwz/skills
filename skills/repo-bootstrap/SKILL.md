---
name: repo-bootstrap
description: Bootstrap a new or empty repository with Devbox/direnv/.env.dev, pre-commit, EditorConfig/oxfmt, locked Matt Pocock/Wondelai/C4 skills, stack-specific ArchUnit tests, a domain-oriented one-entry modular layout, ARCHITECTURE/GLOSSARY/ADR documentation, root c4context.md/c4container.md plus per-module c4component.md, PR C4 drift checks, AGENTS.md routing, and the final setup-matt-pocock-skills handoff. Use when creating, scaffolding, or standardizing a repository with these conventions.
---

# Repo Bootstrap

Bootstrap one target repository into a reproducible, architecture-tested modular monolith. This skill owns the deterministic scaffold and validation; the final Matt Pocock setup remains an explicit interactive handoff.

## Done contract

The run is complete only when every applicable item is true:

- Target path, project name, stack, module/context names, and greenfield/existing mode are resolved and shown to the user.
- Devbox, direnv, `.env.dev`, EditorConfig, oxfmt, pre-commit, and the common files from `templates/common/` are present and substituted; a final search finds no unresolved `{{` placeholders.
- Exactly one stack adapter under `references/stacks/` was followed; its architecture test and canonical commands exist.
- The one entry/composition module and domain modules match `references/target-layout.md`.
- Root `README.md`, root and module `ARCHITECTURE.md`, root `ARCHITECTURE-MAP.md`, root `c4context.md` and `c4container.md`, every module/package `c4component.md`, root glossary/map, ADR locations, `AGENTS.md`, PR template, and `docs/agents/skills.md` exist at the agreed granularity.
- The installed `c4-architecture` skill and AGENTS/PR workflow require C4 review/update with code changes and pull requests.
- Matt Pocock and Wondelai skills are recorded in `skills-lock.json`; generated skill directories are ignored and `npx skills install --agent claude-code` restores them.
- `pre-commit run --all-files`, the selected stack's fast tests, and its architecture check pass, or every failure is reported with the exact command and remaining fix.
- The Matt Pocock setup handoff either completed or was explicitly deferred by the user.
- No target-repository commit, push, or GitHub remote creation happened unless the user separately requested it.

## Procedure

### 1. Resolve the target and branch

Read [references/inputs.md](references/inputs.md) and resolve:

- absolute target path;
- project and Go/Java/package-safe slug;
- selected stack key;
- bounded contexts/modules and the single entry module;
- greenfield versus existing-repository baseline mode;
- whether the user wants the Matt Pocock handoff immediately after validation.

If the target is the current working repository, state that explicitly before writing. Never mutate a sibling or parent repository by default.

**Criterion:** the user can see the exact target path, stack, module list, and mode. Missing names use the documented defaults only after offering them.

### 2. Inspect before writing

Inspect the target for an existing Git repository, `README.md`, manifests, `devbox.json`, `.envrc`, `.pre-commit-config.yaml`, `AGENTS.md`/`CLAUDE.md`, docs, and `skills-lock.json`.

- Preserve existing user content. Merge configuration rather than overwriting it.
- If `AGENTS.md` and `CLAUDE.md` both exist, preserve both and update the file the Matt setup skill chooses; do not create a competing instruction file.
- If generated skill directories are already tracked in Git, report the conflict and require confirmation before untracking them.

**Criterion:** every existing file that will be merged, replaced, or left untouched is listed.

### 3. Lay down the common toolchain

Read [references/tooling.md](references/tooling.md), then copy and substitute the common templates:

- `devbox.json` and Devbox scripts;
- `.envrc`, `.env.dev.example`, and local `.env.dev` when absent;
- `.gitignore`;
- `.editorconfig` and `.oxfmtrc.json`;
- `.pre-commit-config.yaml`;
- root `README.md` from `templates/common/README.md.tmpl` when absent, otherwise merge missing sections into the existing README;
- common documentation and agent-routing templates.

Run `direnv allow` for the target after `.envrc` is written. Install Git hooks with `pre-commit install --hook-type pre-commit --hook-type pre-push`.

**Criterion:** `devbox install` succeeds or the missing system prerequisite is reported; `.envrc` contains Devbox integration and `dotenv_if_exists .env.dev`; hooks are installed.

### 4. Select and apply exactly one stack adapter

Read the one matching file in `references/stacks/`:

`typescript.md`, `python.md`, `dotnet.md`, `ruby.md`, `rust.md`, `zig.md`, `go.md`, `java.md`, or `php.md`.

Apply its package coordinates, native layout mapping, architecture test, commands, and smoke test. Do not mix adapters in a single-language repository. For a genuinely polyglot repository, stop and confirm the primary build orchestrator before proceeding.

Use [references/architecture-governance.md](references/architecture-governance.md) for the dependency rule, baseline/freeze behavior, exceptions, and the required provenance ADR.

**Criterion:** the stack's `arch:check` command executes the generated ArchUnit-style test and fails when an illegal dependency is introduced during the smoke test.

### 5. Create the modular structure and maps

Read [references/target-layout.md](references/target-layout.md). Create the single entry/composition module and requested domain modules using the selected stack's physical mapping.

For every module/package:

- create `ARCHITECTURE.md` from `templates/modules/ARCHITECTURE.md.tmpl`;
- reserve a neighboring `c4component.md`, generated in step 7 from the installed `c4-architecture` skill template;
- add its row to root `ARCHITECTURE-MAP.md`;
- link its glossary/ADR ownership in `GLOSSARY-MAP.md`.

For true bounded-context/domain modules, create `GLOSSARY.md` and `docs/adr/` when the user chose per-context documentation. Technical adapter/platform packages are routed through the owning context or root glossary instead of receiving duplicate glossaries.

**Criterion:** every created module appears in `ARCHITECTURE-MAP.md`, and every map link points to a file that exists or a clearly labeled lazy location.

### 6. Install and restore skills

Read [references/skills-cli.md](references/skills-cli.md). Run the initial non-interactive `skills add` commands for:

- all `mattpocock/skills`;
- `wondelai/skills` skills `clean-architecture`, `clean-code`, and `domain-driven-design`;
- `c4-architecture` from `bobzhangwz/skills`.

Use project scope, Claude symlinks, and `--no-gitignore` because the bootstrap-written `.gitignore` already owns both generated skill roots. Then run `npx -y skills@latest install --agent claude-code`, verify ignores with `git check-ignore`, and verify required skills with `npx -y skills@latest list`.

Do not edit files inside `.agents/skills/`; they are third-party installed copies.

**Criterion:** `skills-lock.json` contains the requested sources, generated skill directories are ignored, and `npx skills install` exits successfully.

### 7. Generate agent routing and documentation

Read [references/documentation.md](references/documentation.md). Substitute:

- root `README.md` with quickstart, common commands, repository map, environment notes, C4/PR workflow, and the Matt Pocock delivery workflow summary;
- root `ARCHITECTURE.md` with the required System Context, Layer Map & Dependency Rule, links to the authoritative C4 files, Bounded Contexts & Context Map, Data & Storage Decisions, and Decision Log sections;
- `ARCHITECTURE-MAP.md`;
- root `c4context.md` and `c4container.md` from the installed `c4-architecture` templates;
- `<module>/c4component.md` for every module/package row in `ARCHITECTURE-MAP.md`, using the installed C4 component template and correct relative links;
- root `GLOSSARY.md` and `GLOSSARY-MAP.md`;
- `docs/adr/0001-architecture-enforcement.md` from the ADR template, filled with the selected adapter's exact package/version/provenance;
- `.github/pull_request_template.md` with the C4/architecture impact checklist;
- `AGENTS.md` as a concise router, not a copy of skill docs;
- `docs/agents/skills.md` with restore commands and skill-family triggers.

Read the installed `.agents/skills/c4-architecture/SKILL.md` and its templates before generating C4 files. Replace unknown facts with explicit assumptions/open questions; do not invent components or integrations.

Do not invent domain terms. Glossary entries wait for real terms; the bootstrap file may contain only project identity and format guidance. ADRs are created for real irreversible decisions, including the architecture-tool choice, rather than empty numbered files.

**Criterion:** AGENTS.md names every mandatory index, command, and the PR C4-update gate; every module/package has a linked `c4component.md`; no third-party skill body is duplicated; generated docs pass oxfmt.

### 8. Validate before handoff

Run, from the target root:

```bash
devbox run format
devbox run format:check
pre-commit run --all-files
devbox run arch:check
devbox run test:fast
```

Rendering substitutes placeholders of different lengths, so normalize Markdown/JSON/YAML after generation before treating `format:check` as a failure.

Validate the C4 contract: root `c4context.md` and `c4container.md` exist; every `ARCHITECTURE-MAP.md` module row has a neighboring `c4component.md`; Mermaid fences are balanced; and local Markdown links resolve.

Run the stack adapter's negative smoke test: introduce one forbidden dependency, confirm the architecture check fails, remove it, and confirm green. Run the full test/check command defined by the adapter when practical; otherwise report why it was skipped.

**Criterion:** the final working tree is green after the temporary violation is removed. If a check cannot run, report the exact missing prerequisite and do not claim success.

### 9. Run the Matt Pocock setup handoff only after confirmation

Read [references/matt-setup-handoff.md](references/matt-setup-handoff.md). Show the completed scaffold and ask one explicit question:

> Bootstrap validation is complete. Proceed with `setup-matt-pocock-skills` now? It will ask about the issue tracker, optional triage labels, and single- versus multi-context domain docs.

On yes, read and follow the installed `setup-matt-pocock-skills/SKILL.md` from the target's `.agents/skills/` directory. On no, tell the user they can invoke `/setup-matt-pocock-skills` after reloading skills.

**Criterion:** the Matt setup wrote its `## Agent skills` block and `docs/agents/*.md` files, or the user explicitly deferred that handoff.

### 10. Report and stop

Report:

- target path and created/merged files;
- stack, module list, architecture command, and C4 files created;
- skills installed and lockfile path;
- checks run and their results;
- Matt setup status;
- next commands such as `direnv allow`, `devbox run check`, and `npx skills install`.

Leave Git changes uncommitted unless the user explicitly asked for a commit or remote creation.
