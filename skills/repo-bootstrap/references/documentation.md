# Documentation and agent routing

## Hierarchy

Create these authoritative homes:

| Information                                          | Authoritative location                                           |
| ---------------------------------------------------- | ---------------------------------------------------------------- |
| System architecture, C4 diagram, global decision log | Root `ARCHITECTURE.md`                                           |
| Module/package inventory and links                   | Root `ARCHITECTURE-MAP.md`                                       |
| Local module boundaries and decisions                | `<module>/ARCHITECTURE.md`                                       |
| System-wide ubiquitous language                      | Root `GLOSSARY.md`                                               |
| Context-to-glossary routing and relationships        | Root `GLOSSARY-MAP.md`                                           |
| System-wide ADRs                                     | Root `docs/adr/`                                                 |
| Context-specific ADRs                                | `contexts/<context>/docs/adr/` when multi-context                |
| Agent workflow and mandatory pointers                | Root `AGENTS.md`                                                 |
| Installed skill families and restore command         | `docs/agents/skills.md`                                          |
| Issue tracker/triage/domain agent policy             | Files written by `setup-matt-pocock-skills` under `docs/agents/` |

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

## C4 Mermaid diagram

Use a valid Mermaid C4 context diagram in root `ARCHITECTURE.md`, then add a container diagram once runtime components are known. Keep labels aligned with module names in `ARCHITECTURE-MAP.md`.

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

1. read root `ARCHITECTURE.md` and `ARCHITECTURE-MAP.md` before structural changes;
2. read the local `ARCHITECTURE.md` before editing a module;
3. use root `GLOSSARY-MAP.md` to locate terminology and ADRs;
4. run `npx -y skills@latest install --agent claude-code` if required skills are missing;
5. use `domain-modeling` for glossary/ADR changes;
6. follow `clean-architecture`, `clean-code`, and `domain-driven-design` skills when their triggers match;
7. run `devbox run format:check`, `devbox run arch:check`, and relevant fast tests before completion;
8. update architecture maps/docs when dependency edges change;
9. leave commits/remotes to explicit user instruction.

Leave a placeholder for the Matt setup skill's `## Agent skills` block. Do not pre-create that heading, because the upstream setup skill owns and updates it.

## Module ARCHITECTURE.md

Each module file must state:

- module responsibility and non-responsibilities;
- owning bounded context;
- allowed incoming/outgoing dependencies;
- public API/entry points;
- data ownership;
- local violation/decision tables or links to root records.
