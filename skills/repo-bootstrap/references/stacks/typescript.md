# TypeScript architecture adapter

## Selection branch

Accepted stack key: `typescript`.

Aliases accepted by the skill: `ts`, `javascript`, `js`. For a new scaffold choose TypeScript (`.ts`); use JavaScript only when the user explicitly asks, and drop the `tsc`/type-only steps accordingly.

## Inputs

Resolve from the user/project (see `references/inputs.md`):

- `PROJECT_NAME`, `PROJECT_SLUG` — used in `package.json` name and path aliases.
- `CONTEXTS` — bounded-context slugs; default one context named `core`.
- `ENTRY_MODULE` — default `apps/bootstrap`.
- Package manager — default **npm** (bundled with Devbox `nodejs_24`); pnpm/yarn only if the repo already standardizes on them.
- Test runner — default **Vitest 5** (verified below); Jest is also supported by the library.

## Devbox packages

Merge into the target `devbox.json` `packages` array (the native package manager — npm — remains responsible for application and test libraries):

```json
{
  "packages": ["nodejs_24"]
}
```

The common `templates/common/devbox.json.tmpl` already ships `nodejs_22` (`devbox info nodejs_22` = 22.24.0, which satisfies Vitest 5), so for the default TypeScript scaffold **no extra Node package is required**. Use the `nodejs_24` snippet only when the user wants the newer LTS pin (`devbox info nodejs_24` = 24.24.0); replace `nodejs_22` rather than listing both majors.

## Target layout mapping

One deployable now: a **single root npm package** whose directories are logical boundaries. Do not create npm workspaces yet.

| Canonical logical layout            | TypeScript physical path                                                                                     |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| `apps/bootstrap`                    | `apps/bootstrap/src/main.ts` — sole composition root; the only file that imports every concrete adapter      |
| `contexts/<context>/domain`         | `contexts/<context>/src/domain/`                                                                             |
| `contexts/<context>/application`    | `contexts/<context>/src/application/`                                                                        |
| `contexts/<context>/infrastructure` | `contexts/<context>/src/infrastructure/`                                                                     |
| `contexts/<context>/transport`      | `contexts/<context>/src/transport/` (omit until needed; small contexts fold transport into `apps/bootstrap`) |
| `packages/contracts`                | `packages/contracts/src/`                                                                                    |
| `packages/platform`                 | `packages/platform/src/`                                                                                     |
| `tests/architecture`                | `tests/architecture/architecture.test.ts`                                                                    |

Root `tsconfig.json` includes all trees, so ArchUnitTS analyzes one TypeScript program. Imports may be relative (`../domain/model.js` under `moduleResolution: Bundler`/NodeNext) or use the verified path aliases below. Future extraction: when a context becomes its own deployable, move `contexts/<context>` into an npm workspace package (`contexts/<context>/package.json`); the architecture globs stay valid because rules are path-based.

## Architecture dependency

Third-party **ArchUnitTS** from the archunit.net family (not TNG):

- Package: [`archunit`](https://www.npmjs.com/package/archunit)
- Verified version: **2.7.2** on the npm registry (checked 2026-12-30; the archunit.net stack page still labels "Stable 2.6.0", so trust the registry).
- License: MIT (per package `package.json` and repository).
- Source: https://github.com/LukasNiessen/ArchUnitTS
- Docs: https://lukasniessen.github.io/ArchUnitTS/

Install (exact, dev dependency):

```bash
npm install --save-dev archunit@2.7.2
```

Verified API surface from the package's bundled `dist/index.d.ts`:

- `projectFiles(tsConfigFilePath?: string)` (alias `files`)
- `.inFolder(pattern)`, `.inPath(pattern)`, `.withName(pattern)`
- `.should()` / `.shouldNot()`
- `.dependOnFiles().inFolder(pattern)`
- `.haveNoCycles()`
- `.because(reason)`
- terminal `.check(options?): Promise<Violation[]>`; options include `allowEmptyTests` (default `false` — unmatched selectors create an `EmptyTestViolation`), `extendedDependencies`.
- Vitest/Jest matcher: `await expect(rule).toPassAsync(options?)` (auto-registered when the runner is detected).

Empirical glob behavior (verified against 2.7.2): `inFolder()` takes **folder** globs such as `contexts/*/src/domain/**`; passing a brace file glob to `inFolder()` matched nothing. For a whole-graph cycle rule use `inPath('{contexts,apps,packages}/**/*.ts')`, which was verified to detect a two-file cycle.

## Complete architecture test

Write `tests/architecture/architecture.test.ts`. It assumes the default generated layers `domain`, `application`, `infrastructure` for every context; delete a rule whose selected tree was not generated (or pass `{ allowEmptyTests: true }` to `toPassAsync`). Replace `core` only when the resolved context list differs; the pair generator handles the rest.

```ts
import { describe, it, expect } from "vitest";
import { projectFiles } from "archunit";

// Resolved from CONTEXTS in inputs.md. The default scaffold ships one context.
const CONTEXTS = ["core"] as const;

// Whole production graph, excluding tests and tooling config.
const PRODUCTION_FILES = "{contexts,apps,packages}/**/*.ts";

const contextPairs = CONTEXTS.flatMap((a) =>
  CONTEXTS.filter((b) => b !== a).map((b) => [a, b] as const),
);

describe("repository architecture", () => {
  it("domain never depends on application", async () => {
    const rule = projectFiles()
      .inFolder("contexts/*/src/domain/**")
      .shouldNot()
      .dependOnFiles()
      .inFolder("contexts/*/src/application/**")
      .because("domain is pure; application depends on domain, not the reverse");
    await expect(rule).toPassAsync();
  });

  it("domain never depends on infrastructure", async () => {
    const rule = projectFiles()
      .inFolder("contexts/*/src/domain/**")
      .shouldNot()
      .dependOnFiles()
      .inFolder("contexts/*/src/infrastructure/**")
      .because("domain must work without databases, brokers, or SDKs");
    await expect(rule).toPassAsync();
  });

  it("domain never depends on the bootstrap composition root", async () => {
    const rule = projectFiles()
      .inFolder("contexts/*/src/domain/**")
      .shouldNot()
      .dependOnFiles()
      .inFolder("apps/bootstrap/src/**")
      .because("only bootstrap may know every concrete implementation");
    await expect(rule).toPassAsync();
  });

  it("application depends on domain/ports, never on concrete infrastructure", async () => {
    const rule = projectFiles()
      .inFolder("contexts/*/src/application/**")
      .shouldNot()
      .dependOnFiles()
      .inFolder("contexts/*/src/infrastructure/**")
      .because("application orchestrates through domain ports");
    await expect(rule).toPassAsync();
  });

  it("application never depends on the bootstrap composition root", async () => {
    const rule = projectFiles()
      .inFolder("contexts/*/src/application/**")
      .shouldNot()
      .dependOnFiles()
      .inFolder("apps/bootstrap/src/**");
    await expect(rule).toPassAsync();
  });

  it("infrastructure never depends on the bootstrap composition root", async () => {
    const rule = projectFiles()
      .inFolder("contexts/*/src/infrastructure/**")
      .shouldNot()
      .dependOnFiles()
      .inFolder("apps/bootstrap/src/**")
      .because("wiring lives only in bootstrap");
    await expect(rule).toPassAsync();
  });

  it.each(contextPairs)("context %s never imports context %s internals", async (source, target) => {
    const rule = projectFiles()
      .inFolder(`contexts/${source}/src/**`)
      .shouldNot()
      .dependOnFiles()
      .inFolder(`contexts/${target}/src/**`)
      .because("cross-context collaboration goes through packages/contracts or events");
    await expect(rule).toPassAsync();
  });

  it("the whole production graph is cycle free (includes cross-context cycles)", async () => {
    const rule = projectFiles().inPath(PRODUCTION_FILES).should().haveNoCycles();
    await expect(rule).toPassAsync();
  });
});
```

If the Vitest matcher ever fails to attach in the target environment, use the runner-neutral form (verified from the type declarations):

```ts
const violations = await projectFiles().inPath(PRODUCTION_FILES).should().haveNoCycles().check();
expect(violations).toEqual([]);
```

Supporting config files to write:

`vitest.config.ts` (verified with Vitest 5.1.2):

```ts
import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    globals: true,
    include: ["tests/**/*.test.ts", "contexts/**/*.test.ts", "apps/**/*.test.ts"],
  },
});
```

`tsconfig.json` (paths are optional; relative imports also pass the rules). Emit one exact alias per known context after resolving `CONTEXTS`; do not use a two-wildcard mapping such as `@contexts/* -> ./contexts/*/src/*`, which TypeScript rejects with `TS5062`:

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "Bundler",
    "strict": true,
    "skipLibCheck": true,
    "noEmit": true,
    "paths": {
      "@contracts/*": ["./packages/contracts/src/*"],
      "@platform/*": ["./packages/platform/src/*"],
      "@bootstrap/*": ["./apps/bootstrap/src/*"],
      "@contexts/portfolio/*": ["./contexts/portfolio/src/*"]
    }
  },
  "include": ["contexts", "apps", "packages", "tests"]
}
```

For additional contexts, add keys such as `@contexts/orders/*` -> `./contexts/orders/src/*`; if aliases are not needed, omit the entire `paths` object.

`package.json` scripts (exact underlying commands; Devbox calls these through `npm run` so `node_modules/.bin` is on `PATH`):

```json
{
  "scripts": {
    "lint": "tsc --noEmit",
    "arch:check": "vitest run tests/architecture",
    "test:fast": "vitest run --exclude 'tests/architecture/**'",
    "test": "vitest run"
  },
  "devDependencies": {
    "archunit": "2.7.2",
    "typescript": "~5.9.3",
    "vitest": "^5.1.2"
  }
}
```

## Commands

Merge these entries into the target `devbox.json` under `shell.scripts` (the common pre-commit template calls the exact names `lint`, `arch:check`, `test:fast`, and `test`). Values go through `npm run` because a Devbox script does not put the project's `node_modules/.bin` on `PATH`; the underlying package.json scripts are listed in section 7.

```json
{
  "shell": {
    "scripts": {
      "lint": "npm run lint",
      "arch:check": "npm run arch:check",
      "test:fast": "npm run test:fast",
      "test": "npm run test",
      "check": "pre-commit run --all-files && npm run test"
    }
  }
}
```

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `npm run lint` (runs `tsc --noEmit`)
- `{{ARCH_CHECK_COMMAND}}` -> `npm run arch:check` (runs `vitest run tests/architecture`)
- `{{TEST_FAST_COMMAND}}` -> `npm run test:fast` (runs `vitest run --exclude 'tests/architecture/**'`)
- `{{TEST_COMMAND}}` -> `npm run test` (runs `vitest run`, including architecture)

Native install/test without Devbox (CI uses Node 22.12+ or 24):

```bash
npm install                         # or `npm ci` once package-lock.json exists
npm run lint                        # tsc --noEmit, whole-program typecheck/static gate
npm run arch:check                  # vitest run tests/architecture
npm run test:fast                   # unit tests only, excludes tests/architecture
npm run test                        # all Vitest tests, including architecture
```

## Pre-commit and CI

The common `.pre-commit-config.yaml.tmpl` already defines the local hooks with `pass_filenames: false` and `always_run: true`; no TypeScript-specific pre-commit repository is required:

- pre-commit `static-analysis` -> `devbox run lint` (whole-program `tsc --noEmit`; never pass staged filenames to `tsc`)
- pre-commit `architecture-check` -> `devbox run arch:check` (Vitest architecture suite; sub-second on a small monolith)
- pre-commit `fast-tests` -> `devbox run test:fast`
- pre-push `full-tests` -> `devbox run test`

Install both hook types as the SKILL procedure does:

```bash
pre-commit install --hook-type pre-commit --hook-type pre-push
```

The architecture and typecheck commands are whole-program graph/compiler runs, which is why the template sets `pass_filenames: false`. If the architecture suite outgrows the pre-commit budget, move only the `architecture-check` hook to `stages: [pre-push]` in the merged `.pre-commit-config.yaml`.

CI: install Devbox and run `devbox run check` (the template defines it as `pre-commit run --all-files && npm run test`), or without Devbox: `npm ci && npm run lint && npm run test`. Keep `npm run arch:check` as its own named CI step so architecture failures are distinct.

## Smoke test

Run in a throwaway directory (not the target repo). The following was executed against `archunit@2.7.2` + `vitest@5.1.2` on local Node 26; the common Devbox template provides Node 22.24.0 and the optional `nodejs_24` pin provides 24.24.0:

```bash
T="$(mktemp -d)/arch-smoke"; mkdir -p "$T"; cd "$T"
npm init -y >/dev/null
npm install --silent --save-dev archunit@2.7.2 vitest@5.1.2 typescript@~5.9.3
# Create the section 5 tree (contexts/core/src/{domain,application,infrastructure},
# apps/bootstrap/src) and the section 7 vitest.config.ts, tsconfig.json, and
# tests/architecture/architecture.test.ts. Add one plain unit test under
# contexts/core/src/ so `npm run test:fast` has a file.

npx vitest run tests/architecture
# Expected: Test Files  1 passed (1); Tests  7 passed (7) for the default one-context
# scaffold (six layer rules + one cycle rule; the context-pair suite has zero rows).

# Negative check — forbidden domain -> infrastructure dependency:
printf "import '../infrastructure/repo.js';\n" > contexts/core/src/domain/evil.ts
npx vitest run tests/architecture
# Expected: exit non-zero; "Tests  1 failed";
# "Error: Architecture rule failed with 1 violation" on the domain/infrastructure rule.
rm contexts/core/src/domain/evil.ts

# Negative check — cycle:
printf "import { B } from './b.js'; export class A { b?: B }\n" > contexts/core/src/domain/a.ts
printf "import { A } from './a.js'; export class B { a?: A }\n" > contexts/core/src/domain/b.ts
npx vitest run tests/architecture
# Expected: the "whole production graph is cycle free" test fails with 1 cycle violation.
rm contexts/core/src/domain/a.ts contexts/core/src/domain/b.ts

npx vitest run tests/architecture   # Expected: green again.
npm run lint                        # Expected: tsc exits 0.
```

If the cycle rule reports nothing, confirm the selector is an `inPath('{...}/**/*.ts')` file glob; `inFolder()` expects directory globs.

## Provenance

- The [`archunit.net`](https://www.archunit.net/#libraries) family is **third-party and independent**: the site footer states "Independent open-source projects. Not affiliated with TNG ArchUnit." and "Maintained by DragonSec AI" (site source: https://github.com/LukasNiessen/archunit.net).
- This TypeScript adapter uses ArchUnitTS (`archunit`), MIT licensed, source https://github.com/LukasNiessen/ArchUnitTS.
- Verified on 2026-12-30 against the npm registry (2.7.2), the downloaded package's TypeScript declarations, and a real Vitest 5 run covering green rules, a forbidden dependency, and a cycle. The archunit.net page version label (2.6.0), prose-only capabilities (metrics, diagrams, slices, Nx policies), and any future CLI were **documented but not exercised**; rely on the declaration files and https://lukasniessen.github.io/ArchUnitTS/ during bootstrap if those features are requested.
- Canonical alternative from the original ArchUnit lineage: **TNG ArchUnit** (https://www.archunit.org/, https://github.com/TNG/ArchUnit), JVM-only and therefore not applicable to TypeScript.
