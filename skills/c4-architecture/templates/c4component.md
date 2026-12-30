# Component Diagram — {{MODULE_NAME}}

> **Diagram type:** Level 3 Component
> **Scope:** Internal components, ports, adapters, and dependencies of `{{MODULE_NAME}}`.
> **Audience:** Developers changing or reviewing this module/package.

## Overview

{{MODULE_COMPONENT_OVERVIEW}}

This diagram describes components inside one module/package. It must not model the module itself as a deployable Container; deployable processes and data stores belong in the root [`c4container.md`]({{CONTAINER_DIAGRAM_LINK}}).

## Diagram

```mermaid
C4Component
  title Component diagram for {{MODULE_NAME}}

  Container_Boundary(module, "{{MODULE_NAME}}") {
    Component(primaryInterface, "{{PRIMARY_INTERFACE_NAME}}", "{{PRIMARY_INTERFACE_TECHNOLOGY}}", "{{PRIMARY_INTERFACE_RESPONSIBILITY}}")
    Component(applicationService, "{{APPLICATION_COMPONENT_NAME}}", "{{APPLICATION_COMPONENT_TECHNOLOGY}}", "{{APPLICATION_COMPONENT_RESPONSIBILITY}}")
    Component(domainModel, "{{DOMAIN_COMPONENT_NAME}}", "{{DOMAIN_COMPONENT_TECHNOLOGY}}", "{{DOMAIN_COMPONENT_RESPONSIBILITY}}")
    Component(port, "{{PORT_NAME}}", "Interface/port", "{{PORT_RESPONSIBILITY}}")
    Component(adapter, "{{ADAPTER_NAME}}", "{{ADAPTER_TECHNOLOGY}}", "{{ADAPTER_RESPONSIBILITY}}")
  }

  Rel(primaryInterface, applicationService, "{{INTERFACE_TO_APPLICATION_INTENT}}")
  Rel(applicationService, domainModel, "{{APPLICATION_TO_DOMAIN_INTENT}}")
  Rel(applicationService, port, "{{USE_PORT_INTENT}}")
  Rel(adapter, port, "Implements the port")
```

Omit components that do not exist in this module. For a simple platform or contract package, replace the clean-architecture rows with its actual public types and dependencies.

## Legend

- **Component:** a logical grouping inside a module/package, not an independently deployed process.
- **Port:** an interface owned by application/domain code.
- **Adapter:** a concrete implementation for persistence, messaging, external APIs, or transport.
- Arrows point in the compile-time dependency direction enforced by the architecture tests.

## Elements

| Element                          | Type                | Technology                             | Responsibility                             |
| -------------------------------- | ------------------- | -------------------------------------- | ------------------------------------------ |
| `{{PRIMARY_INTERFACE_NAME}}`     | Component           | `{{PRIMARY_INTERFACE_TECHNOLOGY}}`     | `{{PRIMARY_INTERFACE_RESPONSIBILITY}}`     |
| `{{APPLICATION_COMPONENT_NAME}}` | Component           | `{{APPLICATION_COMPONENT_TECHNOLOGY}}` | `{{APPLICATION_COMPONENT_RESPONSIBILITY}}` |
| `{{DOMAIN_COMPONENT_NAME}}`      | Component           | `{{DOMAIN_COMPONENT_TECHNOLOGY}}`      | `{{DOMAIN_COMPONENT_RESPONSIBILITY}}`      |
| `{{PORT_NAME}}`                  | Component/interface | `{{PORT_TECHNOLOGY}}`                  | `{{PORT_RESPONSIBILITY}}`                  |
| `{{ADAPTER_NAME}}`               | Component           | `{{ADAPTER_TECHNOLOGY}}`               | `{{ADAPTER_RESPONSIBILITY}}`               |

## Key relationships

| From                             | To                               | Intent                                | Protocol / mechanism                     |
| -------------------------------- | -------------------------------- | ------------------------------------- | ---------------------------------------- |
| `{{PRIMARY_INTERFACE_NAME}}`     | `{{APPLICATION_COMPONENT_NAME}}` | `{{INTERFACE_TO_APPLICATION_INTENT}}` | In-process call                          |
| `{{APPLICATION_COMPONENT_NAME}}` | `{{DOMAIN_COMPONENT_NAME}}`      | `{{APPLICATION_TO_DOMAIN_INTENT}}`    | In-process call                          |
| `{{APPLICATION_COMPONENT_NAME}}` | `{{PORT_NAME}}`                  | `{{USE_PORT_INTENT}}`                 | Interface dependency                     |
| `{{ADAPTER_NAME}}`               | `{{PORT_NAME}}`                  | Implements the port                   | Language interface/module implementation |

## Dependency rule

{{MODULE_DEPENDENCY_RULE}}

The executable version of this rule lives in `tests/architecture/`; update it in the same change when this diagram changes a allowed/forbidden dependency.

## Notable decisions and assumptions

- `{{COMPONENT_DECISION_OR_ASSUMPTION_1}}`
- `{{COMPONENT_DECISION_OR_ASSUMPTION_2}}`

## Links

- [Module architecture](./ARCHITECTURE.md)
- [Container diagram]({{CONTAINER_DIAGRAM_LINK}})
- [System Context diagram]({{CONTEXT_DIAGRAM_LINK}})
- [Architecture map]({{ARCHITECTURE_MAP_LINK}})
