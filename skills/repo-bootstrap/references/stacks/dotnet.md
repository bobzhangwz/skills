# .NET architecture adapter

## Selection branch

- `STACK=dotnet`
- Accepted alias: `csharp` (see `references/inputs.md`).
- `fsharp` is **not** a separate routing key for this adapter. The selected library analyses **C# source** through Roslyn (`Microsoft.CodeAnalysis.CSharp`); F#-only subjects are unsupported. For a mixed C#/F# solution the rules cover C# projects only.

## Inputs

Resolve the common inputs from `references/inputs.md` (`TARGET_DIR`, `PROJECT_SLUG`, `CONTEXTS`, `ENTRY_MODULE`, `MODE`). Stack-specific values:

- .NET SDK **10** (the `ArchUnit` 3.x package ships a `net10.0` asset and its test project must target `net10.0`; the C# projects being analysed may target older frameworks).
- Test framework: **xUnit** (default). The single `ArchUnit` package also bundles assertion support for NUnit and MSTest.
- Defaults when the user supplies no contexts: one context named `core`; entry project `Bootstrap`.

## Devbox packages

Merge into the target `devbox.json` `packages` array. Verified in the Devbox/Nixhub index on 2026-12-30 (`dotnet-sdk` 10.0.405 available; the exact patch floats):

```json
{
  "packages": ["dotnet-sdk@10"]
}
```

`pre-commit` and `direnv` come from the common `templates/common/devbox.json.tmpl`.

## Target layout mapping

One solution at the repository root (`dotnet new sln -n <PROJECT_SLUG>` creates `<PROJECT_SLUG>.slnx` on the .NET 10 SDK; both `.sln` and `.slnx` are accepted by the locator). One deployable now; contexts are separate projects so a context can later be extracted.

| Canonical logical layout                  | Idiomatic .NET physical layout                                                                                                                                 |
| ----------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `apps/bootstrap` (entry/composition)      | `src/Bootstrap/Bootstrap.csproj` (`Microsoft.NET.Sdk.Web` or `Microsoft.NET.Sdk` Exe). Only this project references every concrete `*.Infrastructure` project. |
| `contexts/<context>/domain`               | `src/Contexts/<Context>/<Context>.Domain/<Context>.Domain.csproj`                                                                                              |
| `contexts/<context>/application`          | `src/Contexts/<Context>/<Context>.Application/<Context>.Application.csproj` (references only `*.Domain` and contracts)                                         |
| `contexts/<context>/infrastructure`       | `src/Contexts/<Context>/<Context>.Infrastructure/<Context>.Infrastructure.csproj` (references `*.Application` + `*.Domain`; implements ports)                  |
| `contexts/<context>/transport` (optional) | `src/Contexts/<Context>/<Context>.Transport/` or endpoints inside `src/Bootstrap`                                                                              |
| `packages/contracts`                      | `src/Contracts/Contracts.csproj` (published DTOs/events/ports shared across contexts)                                                                          |
| `packages/platform`                       | `src/Platform/Platform.csproj` (technical primitives only)                                                                                                     |
| `tests/architecture`                      | `tests/ArchitectureTests/ArchitectureTests.csproj` (xUnit test project; the ArchUnit rules live here)                                                          |

Project-reference direction follows the dependency rule: `Bootstrap -> Infrastructure -> Application -> Domain`, never the reverse. Cross-context references point only at `Contracts`. The ArchUnit globs below are relative to the solution directory, not to the test project directory.

## Architecture dependency

Requested archunit.net family adapter (independent third-party project):

- Package id: **`ArchUnit`**, version **`3.1.0`** (latest stable as of 2026-12-30; stable versions on NuGet: 3.0.0, 3.0.1, 3.1.0).
- Install into the architecture test project only:

```bash
dotnet add tests/ArchitectureTests/ArchitectureTests.csproj package ArchUnit --version 3.1.0
```

- The one `ArchUnit` nupkg bundles all `ArchUnitSharp.*` assemblies (files, layers, slices, graphs, metrics, and the xUnit/NUnit/MSTest assertion extensions). It depends on `Microsoft.CodeAnalysis.CSharp` 5.9.0.
- Registry: https://www.nuget.org/packages/ArchUnit/
- Source: https://github.com/dragonsec-ai/ArchUnitNET (the NuGet `projectUrl` points here)
- Docs: https://dragonsec-ai.github.io/ArchUnitNET/

**Do not confuse with TNG ArchUnitNET.** The established canonical .NET port from the TNG/ArchUnit.org team is a _different_ project:

- Package id **`TngTech.ArchUnitNET`** (latest stable **0.13.5**; a `2.1.0-draft` prerelease exists), license **Apache-2.0**, source https://github.com/TNG/ArchUnitNET.
- It analyses compiled IL with Mono.Cecil and uses separate runner packages `TngTech.ArchUnitNET.xUnit` (0.13.5), `.xUnitV3`, `.NUnit`, `.MSTestV2`; its API starts at `ArchRuleDefinition.Classes()...`.
- The archunit.net adapter is package `ArchUnit`, namespace `ArchUnitSharp`, Roslyn source extraction, API starts at `Project.ProjectFiles()` / `Project.Layers()`. Never mix the two package ids or namespaces in one test project.

## Complete architecture test

Create the xUnit project and add the package:

```bash
dotnet new xunit -n ArchitectureTests -o tests/ArchitectureTests -f net10.0
dotnet add tests/ArchitectureTests/ArchitectureTests.csproj package ArchUnit --version 3.1.0
```

Replace the generated test file with `tests/ArchitectureTests/ArchitectureRules.cs`:

```csharp
using ArchUnitSharp;
using ArchUnitSharp.Testing;
using Xunit;

namespace Repo.ArchitectureTests;

public sealed class ArchitectureRules
{
    [Fact]
    public void Clean_layers_point_inward()
    {
        Project.Layers()
            .Layer("domain").DefinedByFolder("src/Contexts/**/*.Domain/**")
            .Layer("application").DefinedByFolder("src/Contexts/**/*.Application/**")
            .Layer("infrastructure").DefinedByFolder("src/Contexts/**/*.Infrastructure/**")
            .Layer("bootstrap").DefinedByFolder("src/Bootstrap/**")
            .WhereLayer("domain").MayOnlyDependOnLayers()
            .WhereLayer("application").MayOnlyDependOnLayers("domain")
            .WhereLayer("infrastructure").MayOnlyDependOnLayers("application", "domain")
            .WhereLayer("bootstrap").MayOnlyDependOnLayers("application", "infrastructure", "domain")
            .AssertPasses();
    }

    [Fact]
    public void Source_has_no_cycles() =>
        Project.ProjectFiles()
            .InPath("src/**")
            .Should().HaveNoCycles()
            .AssertPasses();
}
```

Semantics (verified against the 3.1.0 source and a live `dotnet test` run):

- `MayOnlyDependOnLayers()` with no arguments **seals** the layer (domain may not cross into any other declared layer). Intra-layer references are always allowed; files outside every declared layer (for example `src/Platform`) are ignored by the layer policy.
- `DefinedByFolder(".../**")` matches the folder and everything below it. The `**` segment also matches context folders (`src/Contexts/Orders/Orders.Domain/...`).
- The cycle rule covers every source file under `src/`; a renamed folder that makes a selection match zero files fails by default (no silently green test).
- `Project.ProjectFiles()` locates the root by walking up from the test working directory for a `.sln`/`.slnx`, then a `.csproj`; restore before analysis so Roslyn resolves package references.
- For the cross-context contract rule (one context may reach another only through `Contracts`), add a slices rule from the official docs rather than inventing a glob: https://dragonsec-ai.github.io/ArchUnitNET/guide/slices.html

The test project needs the normal xUnit SDK packages from the `dotnet new xunit` template (`Microsoft.NET.Test.Sdk`, `xunit`, `xunit.runner.visualstudio`); the verified upstream consumer pins `Microsoft.NET.Test.Sdk` 17.11.1, `xunit` 2.9.2, `xunit.runner.visualstudio` 2.8.2.

## Commands

Merge these entries into the target `devbox.json` under `shell.scripts` (the common pre-commit template calls the exact names `lint`, `arch:check`, `test:fast`, and `test`):

```json
{
  "shell": {
    "scripts": {
      "lint": "dotnet format --verify-no-changes",
      "arch:check": "dotnet test tests/ArchitectureTests/ArchitectureTests.csproj --nologo",
      "test:fast": "dotnet test --nologo",
      "test": "dotnet test -c Release --nologo",
      "check": "pre-commit run --all-files && dotnet test -c Release --nologo"
    }
  }
}
```

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `dotnet format --verify-no-changes`
- `{{ARCH_CHECK_COMMAND}}` -> `dotnet test tests/ArchitectureTests/ArchitectureTests.csproj --nologo`
- `{{TEST_FAST_COMMAND}}` -> `dotnet test --nologo`
- `{{TEST_COMMAND}}` -> `dotnet test -c Release --nologo`

Native restore/build/test (without Devbox), run from the repository root:

```bash
dotnet restore
dotnet build -c Release --no-restore
dotnet test -c Release --no-build --no-restore
```

`dotnet format` is SDK-bundled; the `lint` script exits non-zero on formatting/style drift. The architecture project can also be run filtered: `dotnet test tests/ArchitectureTests/ArchitectureTests.csproj --filter "FullyQualifiedName~ArchitectureRules"`.

## Pre-commit and CI

The common `.pre-commit-config.yaml.tmpl` already wires the hooks; no stack-specific hook repository is needed:

- pre-commit `static-analysis` -> `devbox run lint` (`dotnet format --verify-no-changes`)
- pre-commit `architecture-check` -> `devbox run arch:check`
- pre-commit `fast-tests` -> `devbox run test:fast`
- pre-push `full-tests` -> `devbox run test`

Install both hook types:

```bash
pre-commit install --hook-type pre-commit --hook-type pre-push
```

Minimal GitHub Actions equivalent (Devbox is optional; the SDK alone suffices):

```yaml
- uses: actions/setup-dotnet@v4
  with:
    dotnet-version: 10.0.x
- run: dotnet restore
- run: dotnet format --verify-no-changes
- run: dotnet build -c Release --no-restore
- run: dotnet test -c Release --no-build --no-restore
```

## Smoke test

Run in a fresh temporary directory (verified end-to-end on darwin/arm64 with .NET SDK 10.0.405 and `ArchUnit` 3.1.0):

```bash
set -e
T=$(mktemp -d)/demo && mkdir -p "$T" && cd "$T"
dotnet new sln -n Demo
dotnet new classlib -n Orders.Domain      -o src/Contexts/Orders/Orders.Domain
dotnet new classlib -n Orders.Application -o src/Contexts/Orders/Orders.Application
dotnet new classlib -n Orders.Infrastructure -o src/Contexts/Orders/Orders.Infrastructure
dotnet new console  -n Bootstrap           -o src/Bootstrap
dotnet new xunit    -n ArchitectureTests   -o tests/ArchitectureTests -f net10.0
dotnet sln Demo.slnx add src/Contexts/Orders/Orders.Domain/Orders.Domain.csproj \
  src/Contexts/Orders/Orders.Application/Orders.Application.csproj \
  src/Contexts/Orders/Orders.Infrastructure/Orders.Infrastructure.csproj \
  src/Bootstrap/Bootstrap.csproj tests/ArchitectureTests/ArchitectureTests.csproj
dotnet add tests/ArchitectureTests/ArchitectureTests.csproj package ArchUnit --version 3.1.0
# Add the ArchitectureRules.cs from "Complete architecture test" above, delete UnitTest1.cs,
# then run:
dotnet test tests/ArchitectureTests/ArchitectureTests.csproj
```

Expected result: `Passed! - Failed: 0, Passed: 2 ... ArchitectureTests.dll`.

Negative check: in `ArchitectureRules.cs` change the application clause to the sealed form `.WhereLayer("application").MayOnlyDependOnLayers()` and rerun. Expected: the `Clean_layers_point_inward` test FAILS with a message like `Layer 'application' must not depend on layer 'domain': '.../PlaceOrder.cs' depends on '.../Order.cs'.` Restore the clause and confirm green. Remove the temp directory afterwards.

## Provenance

- The `https://www.archunit.net/#libraries` implementations are **independent third-party projects**, maintained by Lukas Niessen / DragonSec AI; the site footer states "Independent open-source projects. Not affiliated with TNG ArchUnit." Each repository LICENSE repeats "Inspired by the amazing ArchUnit library but we are not affiliated with ArchUnit."
- This adapter: `ArchUnit` 3.1.0, **MIT** (NuGet license expression; nuspec authors "Robey Beswick, ArchUnit.NET contributors"); registry/source/docs URLs above.
- Canonical/established alternative for .NET: **TNG ArchUnitNET** (`TngTech.ArchUnitNET` 0.13.5, **Apache-2.0**, https://github.com/TNG/ArchUnitNET), the official-family .NET port with assembly/IL analysis and dedicated xUnit/NUnit/MSTest adapters. Another established native alternative is **NetArchTest.Rules** 1.3.2 (https://www.nuget.org/packages/NetArchTest.Rules). The user explicitly selected the archunit.net family; record that choice and the reason in the architecture-tool ADR required by `references/architecture-governance.md`.
- Verified during authoring (2026-12-30): NuGet flat-container version index and nuspec, the v3.1.0 source (`Project.Layers`, `DefinedByFolder`, `MayOnlyDependOnLayers`, `HaveNoCycles`, `AssertPasses`), and a live positive + forced-failure `dotnet test` smoke. During target bootstrap re-resolve the latest 3.x version on NuGet, record the exact resolved version and the `packages.lock.json`/lockfile content hash in the ADR, and run the smoke test in the generated repo.
