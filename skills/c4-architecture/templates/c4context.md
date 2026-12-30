# System Context — {{PROJECT_NAME}}

> **Diagram type:** Level 1 System Context
> **Scope:** The actors, `{{PROJECT_NAME}}` system boundary, and external systems with which it interacts.
> **Audience:** Everyone, including product, engineering, operations, and new contributors.

## Overview

{{SYSTEM_SUMMARY}}

This diagram answers what the system is responsible for and which external actors/systems it depends on. Internal applications, services, and data stores belong in [`c4container.md`](./c4container.md).

## Diagram

```mermaid
C4Context
  title System Context diagram for {{PROJECT_NAME}}

  Person(primaryActor, "{{PRIMARY_ACTOR}}", "{{PRIMARY_ACTOR_RESPONSIBILITY}}")
  System(system, "{{PROJECT_NAME}}", "{{SYSTEM_RESPONSIBILITY}}")
  System_Ext(externalOne, "{{EXTERNAL_SYSTEM_1}}", "{{EXTERNAL_SYSTEM_1_RESPONSIBILITY}}")
  System_Ext(externalTwo, "{{EXTERNAL_SYSTEM_2}}", "{{EXTERNAL_SYSTEM_2_RESPONSIBILITY}}")

  Rel(primaryActor, system, "{{PRIMARY_ACTOR_INTENT}}")
  Rel(system, externalOne, "{{EXTERNAL_SYSTEM_1_INTENT}}", "{{EXTERNAL_SYSTEM_1_PROTOCOL}}")
  Rel(system, externalTwo, "{{EXTERNAL_SYSTEM_2_INTENT}}", "{{EXTERNAL_SYSTEM_2_PROTOCOL}}")
```

## Legend

- **Person:** a human actor using the system.
- **System:** `{{PROJECT_NAME}}`, the in-scope software system.
- **External system:** an outside system that `{{PROJECT_NAME}}` integrates with but does not own.
- Solid arrows indicate the initiator, concrete intent, and protocol where known.

## Elements

| Element                 | Type       | Technology                         | Responsibility                         |
| ----------------------- | ---------- | ---------------------------------- | -------------------------------------- |
| `{{PRIMARY_ACTOR}}`     | Person     | —                                  | `{{PRIMARY_ACTOR_RESPONSIBILITY}}`     |
| `{{PROJECT_NAME}}`      | System     | See container diagram              | `{{SYSTEM_RESPONSIBILITY}}`            |
| `{{EXTERNAL_SYSTEM_1}}` | System_Ext | `{{EXTERNAL_SYSTEM_1_TECHNOLOGY}}` | `{{EXTERNAL_SYSTEM_1_RESPONSIBILITY}}` |
| `{{EXTERNAL_SYSTEM_2}}` | System_Ext | `{{EXTERNAL_SYSTEM_2_TECHNOLOGY}}` | `{{EXTERNAL_SYSTEM_2_RESPONSIBILITY}}` |

## Key relationships

| From                | To                      | Intent                         | Protocol / technology            |
| ------------------- | ----------------------- | ------------------------------ | -------------------------------- |
| `{{PRIMARY_ACTOR}}` | `{{PROJECT_NAME}}`      | `{{PRIMARY_ACTOR_INTENT}}`     | `{{PRIMARY_ACTOR_PROTOCOL}}`     |
| `{{PROJECT_NAME}}`  | `{{EXTERNAL_SYSTEM_1}}` | `{{EXTERNAL_SYSTEM_1_INTENT}}` | `{{EXTERNAL_SYSTEM_1_PROTOCOL}}` |
| `{{PROJECT_NAME}}`  | `{{EXTERNAL_SYSTEM_2}}` | `{{EXTERNAL_SYSTEM_2_INTENT}}` | `{{EXTERNAL_SYSTEM_2_PROTOCOL}}` |

## Notable architectural decisions

- `{{CONTEXT_DECISION_1}}`
- `{{CONTEXT_DECISION_2}}`

Record irreversible choices as ADRs in [`docs/adr/`](./docs/adr/) and link them here.

## Assumptions

- `{{CONTEXT_ASSUMPTION_1}}`
- `{{CONTEXT_ASSUMPTION_2}}`

Replace guessed facts with verified observations from code, configuration, or the system owner.

## Links to other levels

- [Container diagram](./c4container.md) — zoom into deployable containers and data stores.
- [Architecture overview](./ARCHITECTURE.md) — dependency rule, bounded contexts, data decisions, and decision log.
- [Architecture map](./ARCHITECTURE-MAP.md) — module/package index and component diagrams.
