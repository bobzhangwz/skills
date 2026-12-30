# Documentation and agent routing

## Hierarchy

Create these authoritative homes:

| Information                                       | Authoritative location                                           |
| ------------------------------------------------- | ---------------------------------------------------------------- |
| System architecture rules and global decision log | Root `ARCHITECTURE.md`                                           |
| Level 1 C4 System Context                         | Root `c4context.md`                                              |
| Level 2 C4 Container view                         | Root `c4container.md`                                            |
| Module/package Level 3 C4 Component view          | `<module>/c4component.md`                                        |
| Module/package inventory and links                | Root `ARCHITECTURE-MAP.md`                                       |
| Local module boundaries and decisions             | `<module>/ARCHITECTURE.md`                                       |
| System-wide ubiquitous language                   | Root `GLOSSARY.md`                                               |
| Context-to-glossary routing and relationships     | Root `GLOSSARY-MAP.md`                                           |
| System-wide ADRs                                  | Root `docs/adr/`                                                 |
| Context-specific ADRs                             | `contexts/<context>/docs/adr/` when multi-context                |
| Agent workflow and mandatory pointers             | Root `AGENTS.md`                                                 |
| Installed skill families and restore command      | `docs/agents/skills.md`                                          |
| Issue tracker/triage/domain agent policy          | Files written by `setup-matt-pocock-skills` under `docs/agents/` |

Do not duplicate skill instructions into `AGENTS.md`. AGENTS.md is a router: commands, boundaries, and pointers.

## Root ARCHITECTURE.md sections

Preserve the requested section names and fill them with project facts discovered from the user or code:

```markdown
# Architecture

## System Context

What the system does, key integrations, load reality (back-of-envelope numbers).

## Layer Map & Dependency Rule

Layers, what depends on what, current violations.

| Violation | Location | Fix | Status |
| --------- | -------- | --- | ------ |

<!-- Include a C4 Mermaid context/container diagram here. -->

## Bounded Contexts & Context Map

Contexts, relationships, anti-corruption layers.

## Data & Storage Decisions

Data models, storage engines, isolation levels, replication, system-of-record vs derived data.

## Decision Log

| Date | Decision | Why | Alternatives rejected |
| ---- | -------- | --- | --------------------- |
```

For a greenfield bootstrap, mark unknown capacity/data facts as explicit open questions rather than inventing metrics.

## C4 files and PR updates

C4 diagrams live in dedicated files:

- root `c4context.md` — Level 1 System Context;
- root `c4container.md` — Level 2 Container;
- `<module>/c4component.md` — Level 3 Component for every module/package.

Use the installed `c4-architecture` skill templates and checklist. Keep labels aligned with module names in `ARCHITECTURE-MAP.md`. Root `ARCHITECTURE.md` links to the C4 files rather than duplicating their Mermaid source.

Every PR must review the diff for architectural drift and update affected C4 files in the same change. The generated `.github/pull_request_template.md` records updated diagrams or the explicit reason none were needed.

## Glossary rules

Follow the installed `domain-modeling` skill:

- glossaries define only project/context-specific terms, not general programming concepts;
- keep implementation details out of glossary definitions;
- choose one canonical term and record rejected synonyms with `_Avoid_`;
- add terms inline when they are resolved, not in a batch;
- root `GLOSSARY-MAP.md` follows the Matt format with `## Contexts` and `## Relationships`.

The bootstrap may create minimal root files because the user explicitly requested visible structure. It must not fill them with fabricated domain terms.

## AGENTS.md required routing

AGENTS.md must tell future agents to:

1. read root `ARCHITECTURE.md`, `ARCHITECTURE-MAP.md`, `c4context.md`, and `c4container.md` before structural changes;
2. read the local `ARCHITECTURE.md` and `c4component.md` before editing a module;
3. use root `GLOSSARY-MAP.md` to locate terminology and ADRs;
4. run `npx -y skills@latest install --agent claude-code` if required skills are missing;
5. use `domain-modeling` for glossary/ADR changes;
6. use `c4-architecture` to review/update C4 files with code changes and PRs;
7. follow `clean-architecture`, `clean-code`, and `domain-driven-design` skills when their triggers match;
8. run `devbox run format:check`, `devbox run arch:check`, and relevant fast tests before completion;
9. update architecture maps, C4 files, and the PR C4 checklist when boundaries, dependencies, integrations, or topology change;
10. leave commits/remotes to explicit user instruction.

Leave a placeholder for the Matt setup skill's `## Agent skills` block. Do not pre-create that heading, because the upstream setup skill owns and updates it.

## Module ARCHITECTURE.md

Each module file must state:

- module responsibility and non-responsibilities;
- owning bounded context;
- allowed incoming/outgoing dependencies;
- public API/entry points;
- data ownership;
- local violation/decision tables or links to root records.
