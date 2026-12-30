# Zig architecture adapter

## Selection branch

Exact stack key: `zig`.

Use this file only when `STACK=zig`. The generated project is one Zig executable/module now; bounded contexts are directories inside the single `src/` module tree and can later become separate Zig packages without moving logic.

## Inputs

Resolve the common inputs from [`../inputs.md`](../inputs.md), plus:

| Variable          | Purpose                                         | Default                                                    |
| ----------------- | ----------------------------------------------- | ---------------------------------------------------------- |
| `ZIG_VERSION`     | Exact compiler version supported by ArchUnitZig | `0.16.0` (the adapter supports exactly this version)       |
| `ZIG_ENTRY`       | Executable root                                 | `src/main.zig`                                             |
| `ZIG_ROOT_MODULE` | Library/unit-test root                          | `src/root.zig` (created by `zig init`; add only if needed) |
| `CONTEXTS`        | Bounded-context slugs                           | one placeholder context `core`                             |

Zig has no central package registry. The architecture library is consumed as a pinned GitHub source archive with a content hash.

## Devbox packages

Merge into the target `devbox.json` `packages` array. `zig@0.16.0` was confirmed present in the Devbox registry (`devbox search zig`) during verification.

```json
{
  "packages": ["zig@0.16.0"]
}
```

If `devbox info zig@0.16.0` does not offer a binary for the target platform during bootstrap, install Zig `0.16.0` from <https://ziglang.org/download/0.16.0/> (or use `goto-bus-stop/setup-zig` in CI) and report the deviation. Do not silently use Zig 0.15.x or 0.17.x: ArchUnitZig `v1.0.0` is tested against exactly `0.16.0`.

## Target layout mapping

| Canonical path                         | Idiomatic Zig mapping                                                                                                                            |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `apps/bootstrap` (entry + composition) | `src/main.zig` — process entry and the only place that references every concrete adapter; optional `src/bootstrap.zig` for composition functions |
| `contexts/<context>/domain`            | `src/contexts/<context>/domain/root.zig` (or `domain.zig`)                                                                                       |
| `contexts/<context>/application`       | `src/contexts/<context>/application/root.zig` (or `application.zig`)                                                                             |
| `contexts/<context>/infrastructure`    | `src/contexts/<context>/infrastructure/root.zig` (or `infrastructure.zig`)                                                                       |
| `packages/contracts`                   | `src/contracts/root.zig`                                                                                                                         |
| `packages/platform`                    | `src/platform/root.zig`                                                                                                                          |
| `tests/architecture`                   | `test/architecture.zig` (ArchUnitZig convention; native `zig test` block)                                                                        |
| Build/manifest                         | `build.zig` + `build.zig.zon` at repository root                                                                                                 |

Zig imports are literal relative `@import("...")` strings; ArchUnitZig parses them statically with the Zig AST and never executes `build.zig`. Every glob selected by a rule must match at least one `.zig` file or the check fails with an empty-test violation — generate a placeholder source file in each layer directory the rules reference.

## Architecture dependency

The user chose the third-party ArchUnit-family adapter listed at <https://www.archunit.net/#libraries>. The Zig member is **ArchUnitZig**.

Verified 2026-12-30 from the GitHub repository, its `v1.0.0` release, and cloned source:

- Package/module name: `archunit` (`@import("archunit")`); stable version `1.0.0`, license **MIT**, compiler **exactly Zig 0.16.0**.
- Source: <https://github.com/dragonsec-ai/ArchUnitZig>; release: <https://github.com/dragonsec-ai/ArchUnitZig/releases/tag/v1.0.0>.
- Docs: <https://dragonsec-ai.github.io/ArchUnitZig/>; version-specific release record with the canonical hash: <https://github.com/dragonsec-ai/ArchUnitZig/blob/v1.0.0/release/v1.0.0.md>.
- Stack page: <https://www.archunit.net/zig/>.
- Transitive dependency: `regex` (`zoptia0regex` `v0.4.0`, pinned in ArchUnitZig's `build.zig.zon`; Apache-2.0/BSD-derived notices in its `THIRD_PARTY_LICENSES.md`).

Install with the exact immutable archive (recommended; Zig computes and writes the hash itself):

```bash
zig fetch --save-exact=archunit \
  https://github.com/dragonsec-ai/ArchUnitZig/archive/refs/tags/v1.0.0.tar.gz
```

Reviewed `build.zig.zon` dependency pair from the official release record (the hash is the post-`paths` content hash; prefer the `zig fetch` command, and commit the resulting `build.zig.zon`/`build.zig.zon` hash):

```zig
.dependencies = .{
    .archunit = .{
        .url = "https://github.com/dragonsec-ai/ArchUnitZig/archive/refs/tags/v1.0.0.tar.gz",
        .hash = "archunit-1.0.0-7Czg3OOlGQDupyvQq8_jfKAtvVsZpkkc2sdi05d-hJNH",
    },
},
```

The API used below is copied from the project's own CI-tested README consumer fixture and confirmed in `src/root.zig` / `src/testing/native.zig`: `archunit.files(allocator, .{})`, `files.inPath(&.{.{ .glob = "..." }})`, `scope.should()` / `scope.shouldNot()`, `should.haveNoCycles()`, `shouldNot.dependOnFiles()` then `.inPath(...)`, and `archunit.expectPasses(&rule, .init(.init(allocator, std.testing.io)))` with explicit `deinit` ownership at every stage.

## Complete architecture test

First generate the Zig skeleton in the target root (`devbox run zig init` creates `build.zig`, `build.zig.zon`, `src/main.zig`), then run the `zig fetch` command above. Replace the generated `build.zig` with this complete file (executable plus separate unit and architecture test steps, using only Zig 0.16 APIs seen in ArchUnitZig's own `build.zig`):

```zig
const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const archunit_dep = b.dependency("archunit", .{
        .target = target,
        .optimize = optimize,
    });
    const archunit_mod = archunit_dep.module("archunit");

    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });
    const exe = b.addExecutable(.{ .name = "{{PROJECT_SLUG}}", .root_module = exe_mod });
    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| run_cmd.addArgs(args);
    b.step("run", "Run the bootstrap entry").dependOn(&run_cmd.step);

    const unit_tests = b.addTest(.{ .root_module = exe_mod });
    const run_unit_tests = b.addRunArtifact(unit_tests);
    const test_unit_step = b.step("test-unit", "Run native unit tests");
    test_unit_step.dependOn(&run_unit_tests.step);

    const arch_mod = b.createModule(.{
        .root_source_file = b.path("test/architecture.zig"),
        .target = target,
        .optimize = optimize,
    });
    arch_mod.addImport("archunit", archunit_mod);
    const arch_tests = b.addTest(.{ .root_module = arch_mod });
    const run_arch_tests = b.addRunArtifact(arch_tests);
    run_arch_tests.setCwd(b.path(".")); // globs are resolved from the repository root
    const arch_step = b.step("arch-test", "Run ArchUnitZig architecture rules");
    arch_step.dependOn(&run_arch_tests.step);

    const test_step = b.step("test", "Run unit and architecture tests");
    test_step.dependOn(&run_unit_tests.step);
    test_step.dependOn(&run_arch_tests.step);
}
```

Create `test/architecture.zig`. The cycle test is verbatim from the upstream quickstart; the boundary tests follow the verified `shouldNot().dependOnFiles().inPath(...)` ownership pattern. Add one copy of each boundary test per generated context and context pair.

```zig
const std = @import("std");
const archunit = @import("archunit");

test "production files have no cycles" {
    const a = std.testing.allocator;
    var files = try archunit.files(a, .{});
    defer files.deinit();
    var production = try files.inPath(&.{
        .{ .glob = "src/*.zig" },
        .{ .glob = "src/**/*.zig" },
    });
    defer production.deinit();
    var should = try production.should();
    defer should.deinit();
    var rule = try should.haveNoCycles();
    defer rule.deinit(a);
    try archunit.expectPasses(&rule, .init(.init(a, std.testing.io)));
}

test "core domain does not depend on application" {
    const a = std.testing.allocator;
    var files = try archunit.files(a, .{});
    defer files.deinit();
    var source = try files.inPath(&.{.{ .glob = "src/contexts/core/domain/**" }});
    defer source.deinit();
    var mood = try source.shouldNot();
    defer mood.deinit();
    var relation = try mood.dependOnFiles();
    defer relation.deinit();
    var rule = try relation.inPath(&.{.{ .glob = "src/contexts/core/application/**" }});
    defer rule.deinit(a);
    try archunit.expectPasses(&rule, .init(.init(a, std.testing.io)));
}

test "core domain does not depend on infrastructure" {
    const a = std.testing.allocator;
    var files = try archunit.files(a, .{});
    defer files.deinit();
    var source = try files.inPath(&.{.{ .glob = "src/contexts/core/domain/**" }});
    defer source.deinit();
    var mood = try source.shouldNot();
    defer mood.deinit();
    var relation = try mood.dependOnFiles();
    defer relation.deinit();
    var rule = try relation.inPath(&.{.{ .glob = "src/contexts/core/infrastructure/**" }});
    defer rule.deinit(a);
    try archunit.expectPasses(&rule, .init(.init(a, std.testing.io)));
}

test "core application does not depend on infrastructure" {
    const a = std.testing.allocator;
    var files = try archunit.files(a, .{});
    defer files.deinit();
    var source = try files.inPath(&.{.{ .glob = "src/contexts/core/application/**" }});
    defer source.deinit();
    var mood = try source.shouldNot();
    defer mood.deinit();
    var relation = try mood.dependOnFiles();
    defer relation.deinit();
    var rule = try relation.inPath(&.{.{ .glob = "src/contexts/core/infrastructure/**" }});
    defer rule.deinit(a);
    try archunit.expectPasses(&rule, .init(.init(a, std.testing.io)));
}

test "core internals do not depend on billing internals" {
    const a = std.testing.allocator;
    var files = try archunit.files(a, .{});
    defer files.deinit();
    var source = try files.inPath(&.{.{ .glob = "src/contexts/core/**" }});
    defer source.deinit();
    var mood = try source.shouldNot();
    defer mood.deinit();
    var relation = try mood.dependOnFiles();
    defer relation.deinit();
    var rule = try relation.inPath(&.{.{ .glob = "src/contexts/billing/**" }});
    defer rule.deinit(a);
    try archunit.expectPasses(&rule, .init(.init(a, std.testing.io)));
}
```

Cross-context calls are allowed only through `src/contracts/` (the `core/**` and `billing/**` globs do not include that tree). If a selected layer directory has no source file yet, either create its placeholder `.zig` file or omit that test.

Conservative fallback (only if the pinned package cannot be fetched on the target network): keep a zero-dependency textual boundary check as `scripts/check-boundaries.sh` and wire `arch:check` to it, clearly labeling it as a crude import-pattern check with **no cycle graph**:

```bash
#!/usr/bin/env bash
set -euo pipefail
# Fallback only: textual domain boundary scan. Not a cycle analyzer.
if grep -RnE '@import\("[^"]*(application|infrastructure)/' \
    src/contexts/*/domain --include='*.zig' 2>/dev/null; then
  echo "domain must not import application/infrastructure" >&2
  exit 1
fi
```

## Commands

Merge into the target `devbox.json` `shell.scripts`:

```json
{
  "shell": {
    "scripts": {
      "setup": "zig fetch --save-exact=archunit https://github.com/dragonsec-ai/ArchUnitZig/archive/refs/tags/v1.0.0.tar.gz",
      "lint": "zig fmt --check build.zig build.zig.zon src test",
      "arch:check": "zig build arch-test",
      "test:fast": "zig build test-unit",
      "test": "zig build test",
      "check": "zig fmt --check build.zig build.zig.zon src test && zig build test"
    }
  }
}
```

Run `devbox run zig fmt build.zig build.zig.zon src test` once after scaffolding so `lint` is green. Underlying commands: `zig build arch-test`, `zig build test-unit`, `zig build test`, `zig build run`.

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `zig fmt --check build.zig build.zig.zon src test`
- `{{ARCH_CHECK_COMMAND}}` -> `zig build arch-test`
- `{{TEST_FAST_COMMAND}}` -> `zig build test-unit`
- `{{TEST_COMMAND}}` -> `zig build test`

## Pre-commit and CI

```yaml
repos:
  - repo: local
    hooks:
      - id: zig-fmt
        name: zig fmt check
        entry: devbox run lint
        language: system
        pass_filenames: false
        files: '\.zig$|\.zon$'
      - id: zig-arch-check
        name: ArchUnitZig architecture rules
        entry: devbox run arch:check
        language: system
        pass_filenames: false
        files: '(\.zig$|(^|/)build\.zig\.zon$)'
```

Minimal CI job (the Devbox package pins Zig 0.16.0; commit `devbox.lock`):

```yaml
name: ci
on:
  push: { branches: [main] }
  pull_request:
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install Devbox
        run: curl -fsSL https://get.jetify.com/devbox | bash -s -- -y
      - run: devbox install
      - run: devbox run check
```

A native-Zig CI alternative is the `goto-bus-stop/setup-zig` action with `version: 0.16.0`, then `zig build test`.

## Smoke test

1. Verify coordinates/hash without scaffolding:

   ```bash
   curl -fsSL https://github.com/dragonsec-ai/ArchUnitZig/releases/download/v1.0.0/v1.0.0.json
   ```

   Expected JSON contains `"version": "1.0.0"`, `"zig_version": "0.16.0"`, `"license": "MIT"`, and `"package_hash": "archunit-1.0.0-7Czg3OOlGQDupyvQq8_jfKAtvVsZpkkc2sdi05d-hJNH"`.

2. In the scaffolded target:

   ```bash
   devbox run arch:check
   ```

   Expected: `zig build arch-test` exits `0` and all architecture tests pass.

3. Negative control — add a literal forbidden import to a domain file (the architecture module parses `src/` from disk and does not compile the executable, so the temporary import does not need to be wired into `main.zig`). The import path is relative to the edited file; for `src/contexts/core/domain/<file>.zig` reaching `src/contexts/core/infrastructure/<file>.zig` use one `../`:

   ```zig
   const forbidden = @import("../infrastructure/order_repo.zig");
   ```

   A wrong number of `../` makes the reference unresolved, so ArchUnitZig reports no edge — use the resolved path shown in the failure output when adapting this to deeper folders.

   ```bash
   devbox run arch:check
   ```

   Expected: non-zero exit with an `ArchitectureViolation`/file-dependency diagnostic naming the domain and infrastructure files.

4. Remove the temporary import and rerun `devbox run arch:check`; expected exit `0`. Run `devbox run check` for the full format + unit + architecture gate.

If `zig build` fails for reasons that look like compiler-version drift, confirm `zig version` prints `0.16.0`; the library does not claim compatibility with any other compiler version.

## Provenance

- **Third-party status:** ArchUnitZig is an independent community member of the ArchUnit family listed at <https://www.archunit.net/#libraries>. The archunit.net footer states the family is maintained by DragonSec AI and is "Not affiliated with TNG ArchUnit." Source repository: `dragonsec-ai/ArchUnitZig` (created 2026-08, ~91 stars at verification; `v1.0.0` published 2026-12-26). It is a young, single-organization project; the pinned archive hash is the main supply-chain control because Zig has no registry audit trail.
- **License:** MIT (repository `LICENSE` and release metadata); its `regex` dependency is separately licensed (Apache-2.0/BSD-derived notices in `THIRD_PARTY_LICENSES.md`).
- **Verified vs documented:** repository, tag, release metadata, canonical hash, supported Zig version, public exports (`files`, `expectPasses`, `assertAllPass`, `ResultFactory`), and the exact fluent/ownership calls were verified 2026-12-30 against the cloned `v1.0.0` source and the upstream README consumer fixture that their CI runs. The exact `build.zig` and `test/architecture.zig` shipped here were also executed under Devbox `zig@0.16.0`: `zig fetch --save-exact=archunit` recorded the hash `archunit-1.0.0-7Czg3OOlGQDupyvQq8_jfKAtvVsZpkkc2sdi05d-hJNH` (matching the release record), `zig build arch-test` passed 5/5 for the exact five-test file shipped here and `zig build test` passed, and injecting `const forbidden = @import("../infrastructure/order_repo.zig");` into a domain file failed the build with `Reason: depends on forbidden internal files` and the resolved edge `domain/order.zig -> infrastructure/order_repo.zig`; reverting restored 5/5 green. Note the import path is relative to the edited file (one `../` for a sibling layer). The archunit.net Zig page examples match the upstream README verbatim.
- **Canonical alternatives:** there is no widely adopted ArchUnit-equivalent package for Zig. The conservative native path is ordinary `zig test` plus a small `std.fs`/`std.mem` import scan, or the shell boundary check above; record the ArchUnitZig choice, exact version/hash, and the no-affiliation status in the architecture-tool ADR.
