# Go architecture adapter

## Selection branch

- `STACK=go`

## Inputs

Resolve the common inputs from `references/inputs.md`. Stack-specific values:

- Go **1.26+** (the `ArchUnitGo` v1.0.0 `go.mod` declares `go 1.26`; verified with go1.26.12).
- The root module path, for example `github.com/<org>/<project>` or `example.com/<slug>` (`GO_MODULE`).
- Defaults when the user supplies no contexts: one context named `core`; entry package `cmd/bootstrap`.

## Devbox packages

Merge into the target `devbox.json` `packages` array. Verified in the Devbox/Nixhub index on 2026-12-30 (`go` 1.26.12 and 1.27.x available; the adapter needs 1.26+):

```json
{
  "packages": ["go@1.26"]
}
```

## Target layout mapping

One Go module at the repository root (`go.mod`); one deployable binary now. Layer and context boundaries are enforced by ArchUnitGo globs even where packages live in one module.

| Canonical logical layout                  | Idiomatic Go physical layout                                                                           |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `apps/bootstrap` (entry/composition)      | `cmd/bootstrap/main.go` (`package main`); the only place that imports every concrete adapter           |
| `contexts/<context>/domain`               | `internal/contexts/<context>/domain/` (`package domain`)                                               |
| `contexts/<context>/application`          | `internal/contexts/<context>/application/` (`package application`; imports domain and port interfaces) |
| `contexts/<context>/infrastructure`       | `internal/contexts/<context>/infrastructure/` (`package infrastructure`; implements application ports) |
| `contexts/<context>/transport` (optional) | `internal/contexts/<context>/transport/` or `internal/adapters/primary/...`                            |
| `packages/contracts`                      | `internal/contracts/` (shared DTOs/events/port interfaces; future extracted module)                    |
| `packages/platform`                       | `internal/platform/` (technical utilities, never business contexts)                                    |
| `tests/architecture`                      | `tests/architecture/architecture_test.go` (`package architecture`)                                     |

`internal/` is compiler-enforced private to the module, which fits the single deployable; a context can later move to its own `go.mod` without rewriting the rule vocabulary. Do not create empty layer packages just to fill the tree.

## Architecture dependency

Requested archunit.net family adapter (independent third-party project):

- Module: **`github.com/LukasNiessen/ArchUnitGo`**, version **`v1.0.0`** (only v1 stable; the module path stays `github.com/LukasNiessen/ArchUnitGo` even though the repository now lives under the `dragonsec-ai` GitHub org).

```bash
go get github.com/LukasNiessen/ArchUnitGo@v1.0.0
go mod tidy
```

- Registry/documentation: https://pkg.go.dev/github.com/LukasNiessen/ArchUnitGo
- Source: https://github.com/dragonsec-ai/ArchUnitGo
- Docs: https://dragonsec-ai.github.io/ArchUnitGo/
- Requires `golang.org/x/tools` v0.49.0 for import resolution (pulled in automatically).

Established native/canonical alternatives (the user explicitly chose the archunit.net family; record the choice in the ADR):

- **go-arch-lint** **v1.19.3** (verified via the Go module proxy, release 2026-11-27): YAML policy in `.go-arch-lint.yml`, CLI `go run github.com/fe3dback/go-arch-lint@v1.19.3 check` (or `go install github.com/fe3dback/go-arch-lint@v1.19.3` then `go-arch-lint check`). Source: https://github.com/fe3dback/go-arch-lint
- **arch-go** **v1.7.0** (verified via the proxy): policy in `arch-go.yml`, CLI https://github.com/arch-go/arch-go
- TNG's canonical ArchUnit is JVM-only (https://www.archunit.org/); there is no TNG Go port.

## Complete architecture test

Create `tests/architecture/architecture_test.go` (the directory is a dedicated test-only package; `ProjectLayers(nil)`/`ProjectFiles(nil)` locate the nearest `go.mod` by walking up from the test working directory):

```go
package architecture

import (
	"testing"

	archunit "github.com/LukasNiessen/ArchUnitGo"
)

func TestCleanLayersPointInward(t *testing.T) {
	rule := archunit.ProjectLayers(nil).
		Layer("domain").DefinedByFolder("internal/contexts/**/domain/**").
		Layer("application").DefinedByFolder("internal/contexts/**/application/**").
		Layer("infrastructure").DefinedByFolder("internal/contexts/**/infrastructure/**").
		Layer("bootstrap").DefinedByFolder("cmd/bootstrap/**").
		WhereLayer("domain").MayOnlyDependOnLayers().
		WhereLayer("application").MayOnlyDependOnLayers("domain").
		WhereLayer("infrastructure").MayOnlyDependOnLayers("application", "domain").
		WhereLayer("bootstrap").MayOnlyDependOnLayers("application", "infrastructure", "domain")

	archunit.AssertPasses(t, rule, nil)
}

func TestContextsHaveNoCycles(t *testing.T) {
	rule := archunit.ProjectFiles(nil).
		InFolder("internal/contexts/**").
		Should().HaveNoCycles()

	archunit.AssertPasses(t, rule, nil)
}
```

Verified semantics (v1.0.0 source and a live `go test` run):

- `MayOnlyDependOnLayers()` with no targets **seals** the layer (domain may depend on no other declared layer; the Go standard library and third-party modules are not declared layers).
- Intra-layer imports are always allowed; imports ending outside every declared layer are ignored by the layer policy (for example `internal/platform`).
- `internal/contexts/**/domain/**` matches every context's domain package. A selector that matches no files fails by default (`EmptyTestViolation`), so a renamed directory cannot silently disable the rule.
- Production `.go` files are analysed; `_test.go` files are excluded by default. Pass `&archunit.AssertOptions{}`/`CheckOptions` only when test files or alternate build constraints must be included; see https://dragonsec-ai.github.io/ArchUnitGo/running.html
- For cross-context isolation (context A may use context B only through `internal/contracts`), add a slices rule (`archunit.ProjectSlices(nil).DefinedBy("internal/contexts/(**)/**")...`) using the verified API in https://dragonsec-ai.github.io/ArchUnitGo/slices.html rather than inventing selectors.

## Commands

Merge these entries into the target `devbox.json` under `shell.scripts` (the common pre-commit template calls the exact names `lint`, `arch:check`, `test:fast`, and `test`):

```json
{
  "shell": {
    "scripts": {
      "lint": "test -z \"$(gofmt -l .)\" && go vet ./...",
      "arch:check": "go test ./tests/architecture -count=1",
      "test:fast": "go test ./... -count=1",
      "test": "go test ./... -count=1",
      "check": "pre-commit run --all-files && go test ./... -count=1"
    }
  }
}
```

If the Devbox machine has no C toolchain, the `-race` flag in `test` requires cgo; replace it with `go test ./... -count=1` and run the race variant in CI.

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `test -z "$(gofmt -l .)" && go vet ./...`
- `{{ARCH_CHECK_COMMAND}}` -> `go test ./tests/architecture -count=1`
- `{{TEST_FAST_COMMAND}}` -> `go test ./... -count=1`
- `{{TEST_COMMAND}}` -> `go test ./... -count=1` (use `-race` only when cgo is available)

Native restore/build/test (without Devbox), from the repository root:

```bash
go mod download
go build ./...
go vet ./...
go test ./... -count=1
```

Run only the architecture suite verbosely: `go test ./tests/architecture -v -count=1`.

## Pre-commit and CI

The common `.pre-commit-config.yaml.tmpl` already maps the hooks; no Go-specific pre-commit repository is required:

- pre-commit `static-analysis` -> `devbox run lint` (`gofmt` drift check + `go vet`)
- pre-commit `architecture-check` -> `devbox run arch:check`
- pre-commit `fast-tests` -> `devbox run test:fast`
- pre-push `full-tests` -> `devbox run test`

```bash
pre-commit install --hook-type pre-commit --hook-type pre-push
```

Minimal GitHub Actions equivalent:

```yaml
- uses: actions/setup-go@v5
  with:
    go-version: "1.26"
- run: go mod download
- run: test -z "$(gofmt -l .)"
- run: go vet ./...
- run: go test ./... -race -count=1
```

## Smoke test

Exact temporary validation (executed successfully on darwin/arm64 with go1.26.12 and `ArchUnitGo` v1.0.0):

```bash
set -e
T=$(mktemp -d)/demo && mkdir -p "$T"/{cmd/bootstrap,tests/architecture,internal/contexts/orders/{domain,application,infrastructure}} && cd "$T"
cat > go.mod <<'EOF'
module example.com/demo

go 1.26
EOF
printf 'package domain\ntype Order struct{ ID int64 }\nfunc New(id int64) Order { return Order{ID: id} }\n' \
  > internal/contexts/orders/domain/order.go
printf 'package application\nimport "example.com/demo/internal/contexts/orders/domain"\nfunc PlaceOrder(id int64) domain.Order { return domain.New(id) }\n' \
  > internal/contexts/orders/application/service.go
printf 'package infrastructure\nimport (\n "example.com/demo/internal/contexts/orders/application"\n "example.com/demo/internal/contexts/orders/domain"\n)\nfunc Load() domain.Order { return application.PlaceOrder(1) }\n' \
  > internal/contexts/orders/infrastructure/store.go
printf 'package main\nimport (\n "fmt"\n "example.com/demo/internal/contexts/orders/infrastructure"\n)\nfunc main(){ fmt.Println(infrastructure.Load().ID) }\n' \
  > cmd/bootstrap/main.go
# Paste tests/architecture/architecture_test.go from "Complete architecture test", then:
go get github.com/LukasNiessen/ArchUnitGo@v1.0.0
go mod tidy
go test ./tests/architecture -v -count=1
```

Expected result: `--- PASS: TestCleanLayersPointInward` and `--- PASS: TestContextsHaveNoCycles`, final `ok example.com/demo/tests/architecture`.

Negative check: change the application clause to `.WhereLayer("application").MayOnlyDependOnLayers()` and rerun. Expected: `--- FAIL: TestCleanLayersPointInward` with `layer "application": may only depend on no layers; it depends on domain` and the offending `service.go:3` import line. Restore and confirm green; remove the temp directory.

## Provenance

- The archunit.net libraries are **independent third-party projects**; the site footer states "Independent open-source projects. Not affiliated with TNG ArchUnit." The ArchUnitGo LICENSE is **MIT**, Copyright (c) 2026 Lukas Niessen, and states it is inspired by ArchUnit but not affiliated.
- Verified during authoring (2026-12-30): module versions and the v1.0.0 origin hash via `proxy.golang.org` (`v1.0.0`, tag commit `42c599e6072e527fb6bcb95cde2fbb051e174402`), the exported API in the tagged source (`ProjectLayers`, `Layer`/`DefinedByFolder`, `WhereLayer`/`MayOnlyDependOnLayers`, `ProjectFiles`/`InFolder`/`HaveNoCycles`, `AssertPasses`), and a live positive + forced-failure smoke with go1.26.12.
- Canonical/native alternatives and their verified versions are listed above. During target bootstrap re-run `go list -m -versions github.com/LukasNiessen/ArchUnitGo` (or consult https://pkg.go.dev/github.com/LukasNiessen/ArchUnitGo), record the resolved version and `go.sum` hashes in the architecture-tool ADR required by `references/architecture-governance.md`.
