# Rust architecture adapter

## Selection branch

- `STACK=rust`

## Inputs

Resolve the common inputs from `references/inputs.md`. Stack-specific values:

- Rust/Cargo **1.85 or newer** (the `archunit` 1.x crate declares `rust-version = "1.85"`; verified with cargo/rustc 1.98.0).
- Rust **edition 2024** is supported from 1.85 and is the default in current Cargo; the generated crates use `edition = "2024"`.
- Defaults when the user supplies no contexts: one context named `core`; entry crate `bootstrap`.

## Devbox packages

Merge into the target `devbox.json` `packages` array. Verified in the Devbox/Nixhub index on 2026-12-30 (`rustc`, `cargo`, `rustfmt`, `clippy` 1.98.1 available; the adapter needs >= 1.85):

```json
{
  "packages": ["rustc", "cargo", "rustfmt", "clippy"]
}
```

If the target prefers rustup-managed toolchains instead, use `"rustup"` and run `rustup component add rustfmt clippy` after `devbox install`; record that extra bootstrap step in the project README.

## Target layout mapping

One Cargo **virtual workspace** at the repository root with one binary deployable now. A bounded context is one library crate whose domain/application/infrastructure layers are in-crate modules; a context can later be extracted to its own crate without changing the rule vocabulary.

| Canonical logical layout                  | Idiomatic Cargo physical layout                                                                                                                                                                                    |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `apps/bootstrap` (entry/composition)      | `crates/bootstrap/` binary crate (`src/main.rs`); the only crate depending on every concrete context crate                                                                                                         |
| `contexts/<context>/domain`               | `crates/<context>/src/domain/` modules (`mod.rs` or `domain.rs` + submodules)                                                                                                                                      |
| `contexts/<context>/application`          | `crates/<context>/src/application/` (depends on `super::domain` and port traits)                                                                                                                                   |
| `contexts/<context>/infrastructure`       | `crates/<context>/src/infrastructure/` (implements application ports; depends on application/domain)                                                                                                               |
| `contexts/<context>/transport` (optional) | `crates/<context>/src/transport/`                                                                                                                                                                                  |
| `packages/contracts`                      | `crates/contracts/` library crate (shared DTOs/events/ports)                                                                                                                                                       |
| `packages/platform`                       | `crates/platform/` library crate (technical primitives only)                                                                                                                                                       |
| `tests/architecture`                      | `crates/architecture-tests/tests/architecture.rs`, hosted by a `publish = false` library crate `architecture-tests` with `archunit` as a dev-dependency (a virtual workspace has no root package to host `tests/`) |

Root `Cargo.toml`:

```toml
[workspace]
resolver = "2"
members = ["crates/*"]
```

`crates/*` picks up `bootstrap`, every context crate, `contracts`, `platform`, and `architecture-tests`. Context crates live directly under `crates/<context>` (for example `crates/orders`); keep the logical context name as the package name.

## Architecture dependency

Requested archunit.net family adapter (independent third-party project):

- Crate: **`archunit`**, version **`1.0.0`** (latest stable; MIT; released 2026-12-26 on crates.io).

```bash
cargo add --dev archunit@=1.0.0 -p architecture-tests
```

or edit `crates/architecture-tests/Cargo.toml`:

```toml
[dev-dependencies]
archunit = "=1.0.0"
```

- Registry: https://crates.io/crates/archunit
- Source: https://github.com/dragonsec-ai/ArchUnitRust (the crate repository URL still points at `LukasNiessen/ArchUnitRust`, which redirects to `dragonsec-ai`)
- Docs: https://dragonsec-ai.github.io/ArchUnitRust/ and https://docs.rs/archunit
- The library discovers the Cargo workspace via `cargo_metadata`, parses `use`, `pub use`, `extern crate`, `mod`, qualified paths, and paths inside macros/attributes, and analyses production targets (test code is excluded by default).

Established native alternatives (the user explicitly chose the archunit.net family; record the choice in the ADR):

- **cargo-deny** **0.22.3** (Embark Studios; https://github.com/EmbarkStudios/cargo-deny): `deny.toml` policies for crate dependencies, licenses, bans and advisories via `cargo deny check` — dependency-graph governance, not source-layer rules.
- **arch-lint** **0.13.2** (MIT OR Apache-2.0; https://github.com/ynishi/arch-lint): AST-based architecture linter with CLI (`arch-lint-cli`).
- **archaven** **1.1.0** (MIT OR Apache-2.0; https://github.com/mtanasiewicz/rust-archaven): dependency rule checker for modular architectures.
- TNG's canonical ArchUnit is JVM-only (https://www.archunit.org/); there is no TNG Rust port.

## Complete architecture test

`crates/architecture-tests/Cargo.toml`:

```toml
[package]
name = "architecture-tests"
version = "0.0.0"
edition = "2024"
publish = false

[dependencies]

[dev-dependencies]
archunit = "=1.0.0"
```

Create an empty `crates/architecture-tests/src/lib.rs` and the rule file `crates/architecture-tests/tests/architecture.rs`:

```rust
use archunit::{assert_passes, project_files, project_layers};

#[test]
fn clean_layers_point_inward() {
    let rule = project_layers()
        .layer("domain")
        .defined_by("crates/*/src/domain/**")
        .layer("application")
        .defined_by("crates/*/src/application/**")
        .layer("infrastructure")
        .defined_by("crates/*/src/infrastructure/**")
        .layer("bootstrap")
        .defined_by("crates/bootstrap/src/**")
        .where_layer("domain")
        .may_only_depend_on_layers(&[])
        .where_layer("application")
        .may_only_depend_on_layers(&["domain"])
        .where_layer("infrastructure")
        .may_only_depend_on_layers(&["application", "domain"])
        .where_layer("bootstrap")
        .may_only_depend_on_layers(&["application", "infrastructure", "domain"]);

    assert_passes!(rule);
}

#[test]
fn workspace_has_no_cycles() {
    let rule = project_files()
        .in_path("crates/**")
        .should()
        .have_no_cycles();

    assert_passes!(rule);
}
```

Verified semantics (1.0.0 source and a live `cargo test` run against this exact workspace layout):

- `may_only_depend_on_layers(&[])` **seals** a layer (the `&[&str]` target list is required; use an empty slice, not a missing argument).
- `crates/*/src/domain/**` matches the domain module files of every context crate while keeping `*` within one path segment. Dependencies with both endpoints inside the same declared layer are allowed; endpoints outside every declared layer (contracts/platform crate roots) are ignored by the layer policy.
- `project_layers()` with no path discovers the workspace root from the test process via Cargo metadata, so the command works when invoked as `cargo test -p architecture-tests --test architecture`.
- A selector matching zero files fails by default; set `CheckOptions::with_allow_empty_tests(true)` only for intentionally empty scopes.
- For context-to-context isolation through contracts, use the slices family (`project_slices()` / `defined_by("crates/(**)/src/**")`) documented at https://dragonsec-ai.github.io/ArchUnitRust/slices.html; do not invent slice names.

## Commands

Merge these entries into the target `devbox.json` under `shell.scripts` (the common pre-commit template calls the exact names `lint`, `arch:check`, `test:fast`, and `test`):

```json
{
  "shell": {
    "scripts": {
      "lint": "cargo fmt --all -- --check && cargo clippy --workspace --all-targets -- -D warnings",
      "arch:check": "cargo test -p architecture-tests --test architecture",
      "test:fast": "cargo test --workspace",
      "test": "cargo test --workspace --all-targets",
      "check": "pre-commit run --all-files && cargo test --workspace --all-targets"
    }
  }
}
```

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `cargo fmt --all -- --check && cargo clippy --workspace --all-targets -- -D warnings`
- `{{ARCH_CHECK_COMMAND}}` -> `cargo test -p architecture-tests --test architecture`
- `{{TEST_FAST_COMMAND}}` -> `cargo test --workspace`
- `{{TEST_COMMAND}}` -> `cargo test --workspace --all-targets`

Native restore/build/test (without Devbox), from the repository root:

```bash
cargo fetch
cargo build --workspace
cargo test --workspace
cargo test --test architecture -p architecture-tests
```

The upstream project's own CI also runs `cargo +1.85.0 check --workspace --all-targets --locked` and `cargo fmt --all -- --check`; keep `Cargo.lock` committed for a binary workspace.

## Pre-commit and CI

The common `.pre-commit-config.yaml.tmpl` already maps the hooks; no Rust-specific pre-commit repository is required:

- pre-commit `static-analysis` -> `devbox run lint` (`cargo fmt --check` + `cargo clippy -D warnings`)
- pre-commit `architecture-check` -> `devbox run arch:check`
- pre-commit `fast-tests` -> `devbox run test:fast`
- pre-push `full-tests` -> `devbox run test`

```bash
pre-commit install --hook-type pre-commit --hook-type pre-push
```

Minimal GitHub Actions equivalent:

```yaml
- uses: dtolnay/rust-toolchain@stable
  with:
    components: rustfmt, clippy
- uses: Swatinem/rust-cache@v2
- run: cargo fmt --all -- --check
- run: cargo clippy --workspace --all-targets -- -D warnings
- run: cargo test --workspace
```

## Smoke test

Exact temporary validation (executed successfully on darwin/arm64 with cargo 1.98.0 and `archunit` 1.0.0):

```bash
set -e
T=$(mktemp -d)/demo && mkdir -p "$T"/crates/{bootstrap/src,orders/src/{domain,application,infrastructure},architecture-tests/{src,tests}} && cd "$T"
cat > Cargo.toml <<'EOF'
[workspace]
resolver = "2"
members = ["crates/*"]
EOF
printf '[package]\nname="orders"\nversion="0.0.0"\nedition="2024"\npublish=false\n' > crates/orders/Cargo.toml
printf 'pub mod application;\npub mod domain;\npub mod infrastructure;\n' > crates/orders/src/lib.rs
printf 'pub struct Order { pub id: u64 }\nimpl Order { pub fn new(id: u64) -> Self { Self { id } } }\n' > crates/orders/src/domain/mod.rs
printf 'use crate::domain::Order;\npub fn place_order(id: u64) -> Order { Order::new(id) }\n' > crates/orders/src/application/mod.rs
printf 'use crate::{application::place_order, domain::Order};\npub fn load() -> Order { place_order(1) }\n' > crates/orders/src/infrastructure/mod.rs
printf '[package]\nname="bootstrap"\nversion="0.0.0"\nedition="2024"\npublish=false\n[dependencies]\norders={path="../orders"}\n' > crates/bootstrap/Cargo.toml
printf 'fn main(){ println!("{}", orders::infrastructure::load().id); }\n' > crates/bootstrap/src/main.rs
printf '[package]\nname="architecture-tests"\nversion="0.0.0"\nedition="2024"\npublish=false\n[dev-dependencies]\narchunit="=1.0.0"\n' > crates/architecture-tests/Cargo.toml
: > crates/architecture-tests/src/lib.rs
# Paste crates/architecture-tests/tests/architecture.rs from "Complete architecture test", then:
cargo test -p architecture-tests --test architecture
```

Expected result: `test clean_layers_point_inward ... ok`, `test workspace_has_no_cycles ... ok`, `test result: ok. 2 passed; 0 failed`.

Negative check: change the application clause to `.where_layer("application").may_only_depend_on_layers(&[])` and rerun. Expected: `clean_layers_point_inward ... FAILED` with `Layer 'application' depends on layer 'domain', which is outside its allowed layer set` and a `crates/orders/src/application/mod.rs` source reference. Restore and confirm green; remove the temp directory (including its `target/`).

## Provenance

- The archunit.net libraries are **independent third-party projects**; the site footer states "Independent open-source projects. Not affiliated with TNG ArchUnit." The `archunit` crate is **MIT** (`license = "MIT"` in `Cargo.toml` and the crates.io 1.0.0 metadata), Copyright (c) 2026 Lukas Niessen, and the repository states it is inspired by ArchUnit but not affiliated.
- Verified during authoring (2026-12-30): crates.io version/license/repository metadata for `archunit` 1.0.0 (published 2026-12-26), the tagged source API (`project_layers`, `layer`/`defined_by`, `where_layer`/`may_only_depend_on_layers`, `project_files`/`in_path`/`have_no_cycles`, `assert_passes!`), and a live positive + forced-failure `cargo test` in the exact workspace layout above with cargo 1.98.0.
- Native alternatives and their verified versions/licenses are listed above. During target bootstrap run `cargo search archunit` or consult https://crates.io/crates/archunit for the current 1.x, commit `Cargo.lock`, and record the resolved version/checksum in the architecture-tool ADR required by `references/architecture-governance.md`. If a newer 1.x changes macro paths, verify against https://docs.rs/archunit before editing the test.
