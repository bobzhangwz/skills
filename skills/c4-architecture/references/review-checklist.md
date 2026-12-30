# C4 review checklist

Use before creating a PR or declaring a C4 update complete.

## Diagram identity and audience

- [ ] File name matches the required contract: root `c4context.md`, root `c4container.md`, or module/package `c4component.md`.
- [ ] Diagram has an explicit title.
- [ ] Diagram type and scope are stated near the top.
- [ ] Audience is appropriate: Context for everyone, Container for technical stakeholders, Component for module developers.
- [ ] The diagram stays at one C4 level.

## Elements

- [ ] Every element has a readable name.
- [ ] Every element has the correct C4 type.
- [ ] Every element has a short responsibility description.
- [ ] Containers and Components state technology where known.
- [ ] Acronyms and domain names are explained in the document or glossary.
- [ ] External systems are black boxes.
- [ ] Containers are deployable/runtime units; libraries and internal packages are modeled as Components.
- [ ] Queues/topics are specific when event contracts matter.
- [ ] The diagram is not over-dense; split when approaching 15–20 elements.

## Relationships

- [ ] Every relationship has a label.
- [ ] Labels describe concrete intent rather than generic “Uses” or “Calls”.
- [ ] Arrow direction matches the described data/control flow.
- [ ] Cross-process relationships include protocol/technology where known.
- [ ] Two-way interactions are split when direction or initiation matters.
- [ ] Event names and commands match the code/contracts.

## Documentation

- [ ] Legend is present.
- [ ] Elements table is complete enough to understand the diagram without narration.
- [ ] Key relationships table matches the diagram.
- [ ] Important trade-offs are recorded in Notable decisions or linked ADRs.
- [ ] Guessed facts are listed under Assumptions, not presented as verified.
- [ ] Links to higher/lower C4 files, `ARCHITECTURE.md`, maps, glossary, and ADRs resolve.

## PR drift gate

- [ ] Changed external integrations were reviewed against `c4context.md`.
- [ ] Changed deployables, data stores, queues, protocols, or runtime topology were reviewed against `c4container.md`.
- [ ] Changed module/package internals and dependencies were reviewed against the affected `c4component.md`.
- [ ] Module/package additions or removals are reflected in `ARCHITECTURE-MAP.md` and have/remove `c4component.md`.
- [ ] Dependency-rule changes are reflected in the executable architecture test and `ARCHITECTURE.md`.
- [ ] The PR’s C4 section states either updated files or why no update was needed.
