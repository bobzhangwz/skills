# Container Diagram — {{PROJECT_NAME}}

> **Diagram type:** Level 2 Container
> **Scope:** Deployable applications, entry points, data stores, queues/topics, and their protocols.
> **Audience:** Developers, operators, architects, and code reviewers.

## Overview

{{CONTAINER_OVERVIEW}}

A container in C4 is a deployable/runtime unit. Internal modules and packages are shown as components in the neighboring `c4component.md` files, not as containers.

## Diagram

```mermaid
C4Container
  title Container diagram for {{PROJECT_NAME}}

  Person(primaryActor, "{{PRIMARY_ACTOR}}", "{{PRIMARY_ACTOR_RESPONSIBILITY}}")

  System_Boundary(system, "{{PROJECT_NAME}}") {
    Container(entry, "{{ENTRY_CONTAINER_NAME}}", "{{ENTRY_CONTAINER_TECHNOLOGY}}", "{{ENTRY_CONTAINER_RESPONSIBILITY}}")
    Container(contextModule, "{{PRIMARY_CONTEXT_CONTAINER_NAME}}", "{{PRIMARY_CONTEXT_CONTAINER_TECHNOLOGY}}", "{{PRIMARY_CONTEXT_CONTAINER_RESPONSIBILITY}}")
    ContainerDb(dataStore, "{{DATA_STORE_NAME}}", "{{DATA_STORE_TECHNOLOGY}}", "{{DATA_STORE_RESPONSIBILITY}}")
    ContainerQueue(messageTopic, "{{MESSAGE_TOPIC_NAME}}", "{{MESSAGE_BROKER_TECHNOLOGY}}", "{{MESSAGE_TOPIC_RESPONSIBILITY}}")
  }

  System_Ext(externalOne, "{{EXTERNAL_SYSTEM_1}}", "{{EXTERNAL_SYSTEM_1_RESPONSIBILITY}}")

  Rel(primaryActor, entry, "{{ENTRY_REQUEST_INTENT}}", "{{CLIENT_PROTOCOL}}")
  Rel(entry, contextModule, "{{ENTRY_TO_CONTEXT_INTENT}}", "{{INTERNAL_CALL_PROTOCOL}}")
  Rel(contextModule, dataStore, "{{PERSISTENCE_INTENT}}", "{{DATA_ACCESS_PROTOCOL}}")
  Rel(contextModule, messageTopic, "{{PUBLISH_EVENT_INTENT}}", "{{MESSAGING_PROTOCOL}}")
  Rel(contextModule, externalOne, "{{EXTERNAL_CALL_INTENT}}", "{{EXTERNAL_INTEGRATION_PROTOCOL}}")
```

## Legend

- **Person:** human or external caller.
- **Container:** independently deployable application, worker, CLI, or service.
- **ContainerDb:** database or stateful store.
- **ContainerQueue:** queue, stream, or event topic.
- **System_Ext:** outside system treated as a black box.

## Elements

| Element                              | Type           | Technology                                 | Responsibility                                 |
| ------------------------------------ | -------------- | ------------------------------------------ | ---------------------------------------------- |
| `{{ENTRY_CONTAINER_NAME}}`           | Container      | `{{ENTRY_CONTAINER_TECHNOLOGY}}`           | `{{ENTRY_CONTAINER_RESPONSIBILITY}}`           |
| `{{PRIMARY_CONTEXT_CONTAINER_NAME}}` | Container      | `{{PRIMARY_CONTEXT_CONTAINER_TECHNOLOGY}}` | `{{PRIMARY_CONTEXT_CONTAINER_RESPONSIBILITY}}` |
| `{{DATA_STORE_NAME}}`                | ContainerDb    | `{{DATA_STORE_TECHNOLOGY}}`                | `{{DATA_STORE_RESPONSIBILITY}}`                |
| `{{MESSAGE_TOPIC_NAME}}`             | ContainerQueue | `{{MESSAGE_BROKER_TECHNOLOGY}}`            | `{{MESSAGE_TOPIC_RESPONSIBILITY}}`             |
| `{{EXTERNAL_SYSTEM_1}}`              | System_Ext     | `{{EXTERNAL_SYSTEM_1_TECHNOLOGY}}`         | `{{EXTERNAL_SYSTEM_1_RESPONSIBILITY}}`         |

Omit rows and diagram nodes that do not exist. Add separate topic/queue nodes for distinct event contracts instead of one generic message bus.

## Key relationships

| From                                 | To                                   | Intent                        | Protocol / technology               |
| ------------------------------------ | ------------------------------------ | ----------------------------- | ----------------------------------- |
| `{{PRIMARY_ACTOR}}`                  | `{{ENTRY_CONTAINER_NAME}}`           | `{{ENTRY_REQUEST_INTENT}}`    | `{{CLIENT_PROTOCOL}}`               |
| `{{ENTRY_CONTAINER_NAME}}`           | `{{PRIMARY_CONTEXT_CONTAINER_NAME}}` | `{{ENTRY_TO_CONTEXT_INTENT}}` | `{{INTERNAL_CALL_PROTOCOL}}`        |
| `{{PRIMARY_CONTEXT_CONTAINER_NAME}}` | `{{DATA_STORE_NAME}}`                | `{{PERSISTENCE_INTENT}}`      | `{{DATA_ACCESS_PROTOCOL}}`          |
| `{{PRIMARY_CONTEXT_CONTAINER_NAME}}` | `{{MESSAGE_TOPIC_NAME}}`             | `{{PUBLISH_EVENT_INTENT}}`    | `{{MESSAGING_PROTOCOL}}`            |
| `{{PRIMARY_CONTEXT_CONTAINER_NAME}}` | `{{EXTERNAL_SYSTEM_1}}`              | `{{EXTERNAL_CALL_INTENT}}`    | `{{EXTERNAL_INTEGRATION_PROTOCOL}}` |

## Notable architectural decisions

- `{{CONTAINER_DECISION_1}}`
- `{{CONTAINER_DECISION_2}}`

## Assumptions

- `{{CONTAINER_ASSUMPTION_1}}`
- `{{CONTAINER_ASSUMPTION_2}}`

## Links to other levels

- [System Context diagram](./c4context.md) — zoom out to actors and external systems.
- [Architecture map](./ARCHITECTURE-MAP.md) — find each module/package component diagram.
- `{{PRIMARY_MODULE_COMPONENT_LINK}}` — initial component-level view.
