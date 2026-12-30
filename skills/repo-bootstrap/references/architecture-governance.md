# Architecture governance

## Executable rule

The selected stack adapter supplies the executable ArchUnit-style test. Every adapter must encode this policy:

1. Domain code is independent of frameworks, transport, databases, brokers, and concrete infrastructure.
2. Application code depends on domain and port interfaces, not concrete adapters.
3. Infrastructure implements application/domain ports.
4. The entry/composition module alone wires concrete implementations.
5. Cross-context access goes through published contracts or events.
6. The context/module graph is acyclic.

A generated test must include at least one positive assertion and be verified with a temporary forbidden dependency.

## Greenfield mode

For a new repository, rules are strict and failing:

- architecture test is part of the fast test/check command;
- pre-commit runs it with `pass_filenames: false`;
- pre-push/CI runs the full suite.

Do not create a baseline file before there are violations.

## Existing-repository baseline mode

When applying the skill to an existing repository:

1. Run the architecture check and collect current violations.
2. Use the tool's baseline/freeze mechanism when available.
3. Add one row per known violation to root `ARCHITECTURE.md`:

```markdown
| Violation                | Location                             | Fix                                                  | Status   |
| ------------------------ | ------------------------------------ | ---------------------------------------------------- | -------- |
| Domain imports ORM model | `contexts/portfolio/domain/model.py` | Move ORM model to infrastructure and map at boundary | Baseline |
```

4. Configure the check to fail on new violations while tolerating only frozen existing edges.
5. Create an ADR for the baseline and the intended burn-down sequence.

If the selected ArchUnit library lacks a freeze feature, use an explicit allowlist file owned by `tests/architecture/`, with every allowed edge named and linked to an ADR.

## Exceptions

An exception is allowed only when all are true:

- it is explicit in code/configuration, not hidden in a comment;
- it has an ADR explaining the trade-off;
- it appears in the violation table with status and intended removal or accepted permanence;
- the architecture test asserts the exact exception rather than disabling the whole rule.

## Required ADR

Create one ADR for the architecture enforcement choice. It must record:

- selected language/stack and ArchUnit library/version;
- that `https://www.archunit.net/` libraries are independent third-party projects not affiliated with TNG ArchUnit;
- why the archunit.net family was selected over the mature canonical alternative for that stack;
- license, registry, and checksum/version verification performed during bootstrap;
- consequences and update/audit policy.

Use the Matt Pocock ADR format after the `domain-modeling` skill is available: `docs/adr/NNNN-slug.md`, numbered from the highest existing ADR. Do not create an empty ADR merely to fill the directory; the architecture-tool decision qualifies as a real ADR.

## Architecture documents

- Root `ARCHITECTURE.md`: system context, layer/dependency rule, C4 diagram, contexts, data decisions, decision log.
- Root `ARCHITECTURE-MAP.md`: every module/package, its responsibility, document links, glossary/ADR ownership, and entry status.
- Module `ARCHITECTURE.md`: local responsibility, allowed/forbidden dependencies, public API, data ownership, and local decision log.

The executable test and maps must agree. If code changes a dependency edge, update both the test policy and `ARCHITECTURE.md` in the same change.
