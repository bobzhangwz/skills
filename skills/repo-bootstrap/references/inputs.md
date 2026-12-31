# Bootstrap inputs

Resolve these before writing. Ask in one concise batch when the user did not supply them; use a default only after presenting it.

## Required values

| Variable       | Purpose                             | Default if user accepts                                                             |
| -------------- | ----------------------------------- | ----------------------------------------------------------------------------------- |
| `TARGET_DIR`   | Absolute directory to scaffold      | Current working directory only when the user invoked the skill there; otherwise ask |
| `PROJECT_NAME` | Human-readable project name         | Base name of `TARGET_DIR`                                                           |
| `PROJECT_SLUG` | File/package/container-safe name    | Slugified `PROJECT_NAME`: lowercase `[a-z0-9-]`                                     |
| `STACK`        | One architecture adapter            | Ask; do not infer from an empty directory                                           |
| `CONTEXTS`     | Bounded context/domain module names | One context named `core`, clearly marked for rename                                 |
| `ENTRY_MODULE` | Sole entry/composition module       | `apps/bootstrap` or the stack-native equivalent in `target-layout.md`               |
| `MODE`         | Greenfield or existing repository   | `greenfield` when no manifest/source exists; otherwise `existing`                   |
| `MATT_HANDOFF` | Run Matt setup after validation     | Ask at the final gate; never default to an immediate interactive run                |

Supported `STACK` keys: `typescript`, `python`, `dotnet`, `ruby`, `rust`, `zig`, `go`, `java`, `php`.

For `dotnet`, accept `csharp` as an alias; the ArchUnit.NET adapter covers C# projects, not F#-only subjects. For TypeScript, accept `ts`/`javascript`/`js`; choose TypeScript when generating a new skeleton unless the user explicitly requests JavaScript.

## Context and module input

For each bounded context collect:

- context name and slug;
- one-sentence responsibility;
- whether it owns a glossary and ADR directory (default: yes for real domains);
- upstream/downstream relationships and anti-corruption concerns;
- external systems integrated by that context.

If the user gives no domains, generate the minimal `core` context so tests and maps are concrete, but report that it is a placeholder and must be renamed or replaced before real domain modeling.

## Existing-repository mode

When `MODE=existing`, also determine:

- current module/package roots and manifests;
- existing architecture violations and cycles;
- whether the architecture tool should use a baseline/freeze;
- files that must not be overwritten;
- whether installed skill directories are currently tracked.

Use merge/edit operations for existing config and docs. Never replace `AGENTS.md`, `CLAUDE.md`, `.gitignore`, `.envrc`, or pre-commit config wholesale.

## Architecture ADR values

The architecture ADR template requires values taken from the selected stack adapter:

- `ARCH_LIBRARY`: display name, for example `ArchUnitTS`;
- `ARCH_PACKAGE`: package/module/crate coordinate;
- `ARCH_VERSION`: exact resolved version installed in the target;
- `ARCH_SOURCE`: registry or source URL;
- `CANONICAL_TOOL`: mature alternative recorded by the adapter;
- `BASELINE_DECISION`: `Strict greenfield rule` for new repos, or the freeze/baseline policy for existing repos.

Record the exact version and lockfile/hash evidence from the generated target, not only the version seen while authoring the skill.

## README substitution values

The root README template requires `PROJECT_NAME`, `PROJECT_SLUG`, `STACK`, `ENTRY_MODULE`, `SYSTEM_SUMMARY`, and `STACK_INSTALL_COMMAND`. Derive `STACK_INSTALL_COMMAND` from the selected adapter's native package manager:

| Stack        | Typical `STACK_INSTALL_COMMAND`                                            |
| ------------ | -------------------------------------------------------------------------- |
| `typescript` | `npm install` (or `pnpm install` when the adapter selects pnpm workspaces) |
| `python`     | `uv sync`                                                                  |
| `dotnet`     | `dotnet restore`                                                           |
| `ruby`       | `bundle install`                                                           |
| `rust`       | `cargo fetch`                                                              |
| `zig`        | `zig build` (fetches declared dependencies)                                |
| `go`         | `go mod download`                                                          |
| `java`       | `mvn -DskipTests compile` (or the adapter's Gradle equivalent)             |
| `php`        | `composer install`                                                         |

Adjust the command to the exact generated manifests and lockfiles. If the target already has a README, preserve its valid project-specific content and merge the missing bootstrap sections instead of overwriting it.

## Substitution syntax

Templates use `{{UPPER_SNAKE_CASE}}` placeholders. Replace them with resolved values. Preserve code braces that are not double-brace placeholders.

Document-content placeholders must be replaced with user-provided facts or explicit `Unknown — confirm during domain modeling` text; do not leave fabricated metrics or unresolved tokens.

Derive path placeholders from resolved names:

- `PROJECT_SLUG`: lowercase hyphenated project name;
- `DEFAULT_CONTEXT` / `CONTEXT_NAME`: context display name;
- `DEFAULT_CONTEXT_PATH` / `CONTEXT_PATH`: context slug used in directories;
- `ENTRY_MODULE`: stack-native entry path from the selected adapter;
- `ENTRY_MODULE_PATH`: same path used in relative links, without a leading `./`.

For each generated module `ARCHITECTURE.md`, fill `MODULE_NAME`, `MODULE_TYPE`, `MODULE_RESPONSIBILITY`, `MODULE_NON_RESPONSIBILITY_1/2`, `ALLOWED_INCOMING`, `ALLOWED_OUTGOING`, `PUBLIC_API`, `AUTHORITATIVE_DATA`, `STORAGE_MODEL`, and `DERIVED_DATA` from that module's actual code and responsibility. Use `None yet` or `Unknown — confirm during modeling` where the greenfield code has no such data/API; do not leave the tokens unresolved.

The root architecture content tokens `SYSTEM_SUMMARY`, `EXTERNAL_SYSTEM_1/2`, `LOAD_REALITY`, `DATA_STORE`, `SYSTEM_OF_RECORD`, `STORAGE_ENGINES`, `ISOLATION_MODEL`, `REPLICATION`, and `DERIVED_DATA` follow the same rule: known fact or explicit open question.

After substitution, search generated files for unresolved `{{` tokens and fix them before validation.
