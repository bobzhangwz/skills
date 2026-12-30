# Mermaid C4 cheatsheet

Use Mermaid C4 for Markdown-native diagrams. GitHub renders Mermaid; C4 syntax remains experimental in some viewers, so keep syntax conventional and validate the fenced block.

## Element syntax

```mermaid
Person(user, "User label", "Responsibility")
Person_Ext(externalUser, "External user", "Responsibility")

System(system, "System label", "Responsibility")
System_Ext(externalSystem, "External system", "Responsibility")
SystemDb(systemDatabase, "Database system", "Responsibility")
SystemQueue(systemQueue, "Queue system", "Responsibility")

Container(app, "Application", "Technology", "Responsibility")
ContainerDb(db, "Database", "Technology", "Responsibility")
ContainerQueue(queue, "Queue/topic", "Technology", "Responsibility")

Component(component, "Component", "Technology", "Responsibility")
ComponentDb(componentDb, "Component database", "Technology", "Responsibility")
```

## Boundaries

```mermaid
Enterprise_Boundary(enterprise, "Enterprise") {
  System(insideSystem, "System", "Responsibility")
}

System_Boundary(systemBoundary, "System name") {
  Container(api, "API", "Language/framework", "Responsibility")
}

Container_Boundary(containerBoundary, "Container name") {
  Component(service, "Application service", "Technology", "Responsibility")
}
```

Use the boundary level that matches the diagram:

- Context: enterprise/system boundary around actors and systems.
- Container: `System_Boundary` around the system's containers.
- Component: `Container_Boundary` around the container's components.

## Relationships

```mermaid
Rel(source, target, "Concrete intent label", "Protocol/technology")
Rel_U(source, target, "Intent", "Protocol")
Rel_D(source, target, "Intent", "Protocol")
Rel_L(source, target, "Intent", "Protocol")
Rel_R(source, target, "Intent", "Protocol")
```

Avoid `BiRel` when initiator or data-flow direction matters. Prefer two explicit relationships.

## Minimal Context skeleton

````markdown
# System Context — {{SYSTEM_NAME}}

## Diagram

```mermaid
C4Context
  title System Context diagram for {{SYSTEM_NAME}}

  Person(user, "{{PRIMARY_ACTOR}}", "{{ACTOR_RESPONSIBILITY}}")
  System(app, "{{SYSTEM_NAME}}", "{{SYSTEM_RESPONSIBILITY}}")
  System_Ext(external, "{{EXTERNAL_SYSTEM}}", "{{EXTERNAL_RESPONSIBILITY}}")

  Rel(user, app, "{{USER_INTENT}}")
  Rel(app, external, "{{INTEGRATION_INTENT}}", "{{PROTOCOL}}")
```
````

## Minimal Container skeleton

````markdown
```mermaid
C4Container
  title Container diagram for {{SYSTEM_NAME}}

  Person(user, "{{PRIMARY_ACTOR}}", "{{ACTOR_RESPONSIBILITY}}")

  System_Boundary(system, "{{SYSTEM_NAME}}") {
    Container(entry, "{{ENTRY_CONTAINER}}", "{{ENTRY_TECHNOLOGY}}", "{{ENTRY_RESPONSIBILITY}}")
    Container(module, "{{MODULE_CONTAINER}}", "{{MODULE_TECHNOLOGY}}", "{{MODULE_RESPONSIBILITY}}")
    ContainerDb(data, "{{DATA_STORE}}", "{{DATABASE_TECHNOLOGY}}", "{{DATA_RESPONSIBILITY}}")
    ContainerQueue(events, "{{TOPIC_OR_QUEUE}}", "{{BROKER_TECHNOLOGY}}", "{{EVENT_RESPONSIBILITY}}")
  }

  System_Ext(external, "{{EXTERNAL_SYSTEM}}", "{{EXTERNAL_RESPONSIBILITY}}")

  Rel(user, entry, "{{ENTRY_INTENT}}", "{{CLIENT_PROTOCOL}}")
  Rel(entry, module, "{{MODULE_INTENT}}", "In-process call or protocol")
  Rel(module, data, "{{DATA_INTENT}}", "{{DATA_PROTOCOL}}")
  Rel(module, events, "{{EVENT_PUBLISH_INTENT}}", "{{MESSAGING_PROTOCOL}}")
  Rel(module, external, "{{EXTERNAL_INTENT}}", "{{INTEGRATION_PROTOCOL}}")
```
````

## Minimal Component skeleton

````markdown
```mermaid
C4Component
  title Component diagram for {{MODULE_NAME}}

  Container_Boundary(module, "{{MODULE_NAME}}") {
    Component(api, "{{PRIMARY_INTERFACE}}", "{{INTERFACE_TECHNOLOGY}}", "{{INTERFACE_RESPONSIBILITY}}")
    Component(useCase, "{{USE_CASE_COMPONENT}}", "{{APPLICATION_TECHNOLOGY}}", "{{USE_CASE_RESPONSIBILITY}}")
    Component(domain, "{{DOMAIN_COMPONENT}}", "{{DOMAIN_TECHNOLOGY}}", "{{DOMAIN_RESPONSIBILITY}}")
    Component(port, "{{PORT}}", "Interface", "{{PORT_RESPONSIBILITY}}")
    Component(adapter, "{{ADAPTER}}", "{{ADAPTER_TECHNOLOGY}}", "{{ADAPTER_RESPONSIBILITY}}")
  }

  Rel(api, useCase, "{{REQUEST_INTENT}}")
  Rel(useCase, domain, "{{DOMAIN_INTENT}}")
  Rel(useCase, port, "{{PORT_INTENT}}")
  Rel(adapter, port, "Implements")
```
````

## Validation hints

- Count triple backticks; every opening Mermaid fence needs a closing fence.
- Do not mix levels: no Components in a Container diagram and no Containers in a Context diagram.
- If a label is only “Uses”, make it concrete.
- If a relationship crosses process/container boundaries, name its protocol.
- If more than roughly 20 elements appear, split the view.
