---
name: c4-architecture
description: Create, review, and continuously update C4 architecture documentation in the exact repository files `c4context.md`, `c4container.md`, and module/package-level `c4component.md`. Use when asked for a C4 diagram, system context, container diagram, component diagram, architecture map, PR architecture review, or to check whether code changes introduced architectural drift. Trigger after changes to module boundaries, dependencies, APIs, data stores, queues, protocols, deployment/runtime shape, or cross-context integrations.
---

# C4 Architecture Docs

Maintain C4 diagrams as versioned code-adjacent documents. The diagrams are the authoritative visual architecture view; `ARCHITECTURE.md` explains rules and decisions and links to them.

## File contract

| C4 level                 | Exact path                                         | Contents                                                                                                   |
| ------------------------ | -------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Level 1 — System Context | `c4context.md` at repository root                  | Actors, the system boundary, external systems, and high-level intent/protocol relationships                |
| Level 2 — Container      | `c4container.md` at repository root                | Deployable applications, services, CLIs, workers, databases, caches, queues/topics, and protocols          |
| Level 3 — Component      | `c4component.md` in every module/package directory | Internal components, ports, adapters, use cases, repositories, and dependencies within that module/package |

Do not rename these files to `01-context.md` or `c4-context.md` in repositories bootstrapped by `repo-bootstrap`; the exact names are part of the automation contract.

## Operating modes

### Initialize

Use when the files are missing or the user asks to introduce C4 documentation.

1. Read root `ARCHITECTURE.md`, `ARCHITECTURE-MAP.md`, module `ARCHITECTURE.md` files, manifests, and the architecture test/policy.
2. Inventory actors, external systems, deployable containers, data stores, queues, modules/packages, and important protocols from code and existing docs.
3. Write `c4context.md` and `c4container.md` from the templates in `templates/`.
4. For every module/package in `ARCHITECTURE-MAP.md`, write `<module>/c4component.md`.
5. Run the review checklist in [references/review-checklist.md](references/review-checklist.md).
6. Validate that every Mermaid fence is balanced, every element is typed and described, every relationship has an intent label, and all local links resolve.

**Done criterion:** every module/package row in `ARCHITECTURE-MAP.md` has a neighboring `c4component.md`, and the root context/container files link to the module component diagrams.

### Update after code change

Use before commit or when a user asks to update C4 diagrams after a change.

1. Inspect the change surface with `git status`, `git diff --name-only`, and when useful `git diff --stat`.
2. Classify the architectural impact:
   - new/changed actor or external integration → `c4context.md`;
   - new/changed deployable, process, data store, queue/topic, technology, or inter-container protocol → `c4container.md`;
   - changed module/package internals, ports, adapters, dependencies, or component relationships → the affected `c4component.md`;
   - dependency-rule or bounded-context change → also update `ARCHITECTURE.md`, `ARCHITECTURE-MAP.md`, and the executable architecture test.
3. Update every affected C4 level, not only the deepest file. A new external system usually affects both Context and Container views.
4. Preserve the existing diagram style and element aliases unless a rename is intentional.
5. Update the Elements and Key relationships tables, assumptions, and decisions sections so the Markdown remains understandable without narration.
6. Run the checklist and validate Mermaid/local links.

If the change is internal with no visible element, relationship, technology, boundary, or protocol change, do not edit the diagrams. Record that conclusion in the PR C4 section.

**Done criterion:** the final diff includes either the required C4 updates or an explicit “no C4 impact” assessment tied to the changed files.

### PR review gate

When creating or updating a pull request:

1. Review the PR diff against the C4 file contract.
2. Determine whether the PR changes architecture shape, dependencies, data/queue contracts, integrations, or deployment/runtime topology.
3. Ensure affected `c4context.md`, `c4container.md`, and `c4component.md` files are included in the same PR.
4. Add or complete the PR template’s `## C4 / architecture impact` section:
   - diagrams updated and why;
   - diagrams reviewed with no change and why;
   - new ADR or architecture-test changes;
   - follow-up diagram debt, if any.
5. If a diagram cannot be made accurate from available facts, add the uncertainty to that document’s `Assumptions` section and create a follow-up; do not draw invented details as facts.

## Diagram rules

- Use one Mermaid C4 diagram per file at the correct abstraction level.
- Start each diagram with an explicit title and keep a scope/audience block above it.
- Include a Legend.
- Every element needs a name, C4 type, short responsibility, and technology where applicable.
- Every relationship is unidirectional. Split ambiguous two-way calls into two labeled `Rel` entries when direction matters.
- Relationship labels must state concrete intent: “Publishes `OrderCreated` events to”, “Reads position snapshots from”, not bare “Uses” or “Calls”.
- Inter-container relationships name the protocol/technology: HTTPS/JSON, gRPC, JDBC, AMQP, Kafka topic, SMTP, and so on.
- Keep each diagram focused; split large component diagrams by bounded context or submodule when they approach 15–20 elements.
- Treat external systems as black boxes; do not document their internals.
- Model individual queues/topics rather than one generic message-bus box when event contracts matter.
- Containers are deployable/runtime units. Libraries, packages, and modules inside one deployable unit are Components, not Containers.

Use [references/mermaid-c4-cheatsheet.md](references/mermaid-c4-cheatsheet.md) for syntax and [references/review-checklist.md](references/review-checklist.md) before delivery. Source attribution is in [references/sources.md](references/sources.md).

## Completion report

Report:

- C4 files created or updated;
- modules/packages with `c4component.md`;
- whether the change had Context, Container, Component, or no C4 impact;
- validation performed;
- assumptions or follow-up diagram debt.
