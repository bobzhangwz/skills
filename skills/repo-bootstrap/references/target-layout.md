# Target layout

Generate a **modular monolith with one entry point now**. Physical packaging follows the selected stack adapter; the dependency rule is stack-independent.

## Canonical logical topology

```text
<entry-module>/                 # only composition root and process entrypoint
contexts/<context>/             # one module/build unit per bounded context
  domain/                       # entities, values, domain services, ports
  application/                  # use cases, commands/queries, transactions
  infrastructure/               # adapters, databases, brokers, external SDKs
  transport/                    # HTTP/CLI/consumer mapping, if applicable
packages/contracts/             # published DTOs, events, ports shared across contexts
packages/platform/              # cross-cutting technical utilities
tests/architecture/             # executable architecture rules
docs/                           # system and agent documentation
```

Small projects may combine `infrastructure/` and `transport/` inside one context module. Do not create empty layer modules just to fill the tree; create the directories the chosen stack and skeleton actually use.

## Dependency rule

Allowed direction:

```text
transport / entry -> application -> domain
infrastructure    -> application ports + domain
entry/composition -> every concrete adapter and configuration
contracts         -> stable shared types only
platform          -> framework/technical primitives, never business contexts
```

Hard rules:

- `domain` never imports transport, database, broker, framework, or concrete infrastructure.
- `application` depends on domain and ports, not concrete adapters.
- `infrastructure` implements ports; it does not contain use-case orchestration.
- The entry/composition root is the only place allowed to know all concrete implementations.
- One context may use another context only through its published contract/API, never its internal domain or infrastructure packages.
- Context and package graphs must be acyclic.
- Exceptions require an executable allowlist/baseline plus an ADR explaining why the deviation is deliberate.

## One deployable, future split

The current repository has one runnable entry module. A bounded context may later be extracted when it needs independent scaling, release cadence, runtime, or failure isolation.

Keep extraction cheap now:

1. enforce boundaries and cycles from day one;
2. put cross-context calls behind published interfaces/events;
3. keep wiring in the composition root;
4. move a context from logical package to physical workspace module without changing business logic;
5. add a second entry module only when a real deployment need exists.

## Stack mapping summary

| Stack      | Entry                                       | Context module                                                    | Architecture check          |
| ---------- | ------------------------------------------- | ----------------------------------------------------------------- | --------------------------- |
| TypeScript | `apps/bootstrap`                            | pnpm/npm workspace package under `contexts/*` or `src/contexts/*` | ArchUnitTS test             |
| Python     | `apps/bootstrap` or `src/<pkg>/__main__.py` | uv workspace member or package under `contexts/`                  | ArchUnitPython test         |
| .NET       | `src/Bootstrap` executable project          | `src/Contexts/<Context>.*` projects                               | ArchUnit.NET test project   |
| Ruby       | `exe/bootstrap` or Rails app entry          | gems/namespaces under `contexts/<context>`                        | ArchUnitRuby/minitest/RSpec |
| Rust       | `crates/bootstrap` binary                   | `crates/<context>` library crates                                 | ArchUnitRust test           |
| Zig        | `src/main.zig`                              | packages/modules under `contexts/<context>`                       | ArchUnitZig test            |
| Go         | `cmd/bootstrap/main.go`                     | packages under `internal/contexts/<context>`                      | ArchUnitGo test             |
| Java       | `apps/bootstrap` Maven/Gradle module        | `contexts/<context>` Maven/Gradle modules/packages                | ArchUnitJava CLI/JUnit      |
| PHP        | `public/index.php` or `bin/bootstrap`       | Composer namespaces under `src/Contexts/<Context>`                | ArchUnitPHP/PHPUnit/Pest    |

The selected stack reference is authoritative for exact manifests and commands.
