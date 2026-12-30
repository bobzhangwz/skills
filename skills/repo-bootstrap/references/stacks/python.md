# Python architecture adapter

## Selection branch

Accepted stack key: `python`.

## Inputs

Resolve from the user/project (see `references/inputs.md`):

- `PROJECT_NAME`, `PROJECT_SLUG` — distribution name in `pyproject.toml`.
- `PKG` — import package name, snake_case of `PROJECT_SLUG` (e.g. `my_shop`).
- `CONTEXTS` — bounded-context slugs; default one context named `core`.
- `ENTRY_MODULE` — default `src/{{PKG}}/__main__.py` (the Python-native equivalent of `apps/bootstrap`).
- Python version — default 3.12 (library requires `>=3.10`); Devbox provides `python312`, and `uv` can also fetch interpreters.
- Test runner — pytest (verified with pytest 9.2.0); the library is runner-neutral and also documents unittest support.

## Devbox packages

Merge into `devbox.json` `packages`:

```json
{
  "packages": ["python312", "uv"]
}
```

The native package manager (`uv`/pip) remains responsible for application libraries and dev tools (`archunitpython`, pytest, ruff). `uv` is present in the current Devbox index (0.14.x); the smoke test used uv 0.8.x successfully.

## Target layout mapping

One deployable now: a single installable `src/`-layout distribution. The canonical directories become subpackages of `{{PKG}}` so imports and static analysis have one root; logical boundaries stay explicit.

| Canonical logical layout            | Python physical path                                                                                                 |
| ----------------------------------- | -------------------------------------------------------------------------------------------------------------------- |
| `apps/bootstrap`                    | `src/{{PKG}}/__main__.py` + `src/{{PKG}}/bootstrap/` (composition root; only place importing every concrete adapter) |
| `contexts/<context>/domain`         | `src/{{PKG}}/contexts/<context>/domain/`                                                                             |
| `contexts/<context>/application`    | `src/{{PKG}}/contexts/<context>/application/`                                                                        |
| `contexts/<context>/infrastructure` | `src/{{PKG}}/contexts/<context>/infrastructure/`                                                                     |
| `contexts/<context>/transport`      | `src/{{PKG}}/contexts/<context>/transport/` (omit until needed)                                                      |
| `packages/contracts`                | `src/{{PKG}}/contracts/`                                                                                             |
| `packages/platform`                 | `src/{{PKG}}/platform/`                                                                                              |
| `tests/architecture`                | `tests/architecture/test_architecture.py`                                                                            |

Every directory that is a Python package needs an `__init__.py` (namespace packages also work, but explicit files are simpler for the analyzer and pytest). Future extraction: promote `contexts/<context>` to a uv workspace member (`contexts/<context>/pyproject.toml`) when it needs its own release/runtime; the path globs in the architecture test do not change.

## Architecture dependency

Third-party **ArchUnitPython** from the archunit.net family (not TNG — TNG has no Python tool):

- Package: [`archunitpython`](https://pypi.org/project/archunitpython/)
- Verified version: **1.9.1** on PyPI (checked 2026-12-30; the archunit.net stack page labels "Stable 1.9.0", so trust the registry).
- License: MIT (`License-Expression: MIT` + `LICENSE` in the wheel).
- Requires-Python: `>=3.10`; **zero runtime dependencies** (only `dev` extras: pytest, mypy, ruff, build).
- No console script/entry point is published; rules run inside pytest/unittest.
- Source: https://github.com/LukasNiessen/ArchUnitPython
- Docs: https://lukasniessen.github.io/ArchUnitPython/

Install (exact, dev dependency via uv):

```bash
uv add --dev archunitpython==1.9.1
```

Verified API from the 1.9.1 wheel (`archunitpython/__init__.py` and submodules):

- `project_files(project_path: str | None = None)` (alias `files`)
- `.in_path(pattern)`, `.in_folder(pattern)`
- `.should()` / `.should_not()`
- `.depend_on_files().in_path(pattern)`
- `.have_no_cycles()`
- `.because(reason)`
- `project_layers(project_path=None)` with `.layer(name).defined_by(glob)` / `.defined_by_folder(glob)`, `.where_layer(name).may_not_depend_on_layers(...)` / `.may_only_depend_on_layers(...)`
- `assert_passes(checkable, options=None, *, color=None) -> None` — raises `AssertionError` with a formatted violation report.
- Also exported but not exercised here: `project_slices`, `metrics`, `rules_from_config`, `CheckOptions`.

Empirical gotcha (verified): glob **braces are not expanded** inside dependency target patterns. `.in_path("**/contexts/*/{application,infrastructure}/**")` matched zero dependencies and a forbidden import passed silently. Emit one rule per target layer as shown below.

## Complete architecture test

Write `tests/architecture/test_architecture.py`. `SRC` is the directory containing the top-level import package; with the layout above that is `src/{{PKG}}`. The default scaffold has one context (`core`); add slugs to `CONTEXTS` when the user supplies them. Every rule below was executed against the 1.9.1 wheel (green tree, forbidden dependency, and cycle injection).

```python
"""Executable architecture rules for {{PROJECT_NAME}}.

Generated by repo-bootstrap. Rules are path-based and analyze source without
importing the application. Do not replace assertions with workarounds; if a
rule is wrong for the design, change it deliberately with an ADR.
"""

from archunitpython import assert_passes, project_files

PKG = "{{PKG}}"
SRC = f"src/{PKG}"

# Resolved from CONTEXTS in inputs.md. The default scaffold ships ["core"].
CONTEXTS = ["core"]
CONTEXT_PAIRS = [(a, b) for a in CONTEXTS for b in CONTEXTS if a != b]


def test_domain_does_not_depend_on_application() -> None:
    rule = (
        project_files(SRC)
        .in_path("**/contexts/*/domain/**")
        .should_not()
        .depend_on_files()
        .in_path("**/contexts/*/application/**")
        .because("domain is pure; application depends on domain, not the reverse")
    )
    assert_passes(rule)


def test_domain_does_not_depend_on_infrastructure() -> None:
    rule = (
        project_files(SRC)
        .in_path("**/contexts/*/domain/**")
        .should_not()
        .depend_on_files()
        .in_path("**/contexts/*/infrastructure/**")
        .because("domain must work without databases, brokers, or SDKs")
    )
    assert_passes(rule)


def test_domain_does_not_depend_on_bootstrap() -> None:
    rule = (
        project_files(SRC)
        .in_path("**/contexts/*/domain/**")
        .should_not()
        .depend_on_files()
        .in_path("**/bootstrap/**")
        .because("only the composition root knows every concrete adapter")
    )
    assert_passes(rule)


def test_application_depends_on_domain_ports_not_infrastructure() -> None:
    rule = (
        project_files(SRC)
        .in_path("**/contexts/*/application/**")
        .should_not()
        .depend_on_files()
        .in_path("**/contexts/*/infrastructure/**")
        .because("application orchestrates use cases through domain ports")
    )
    assert_passes(rule)


def test_application_does_not_depend_on_bootstrap() -> None:
    rule = (
        project_files(SRC)
        .in_path("**/contexts/*/application/**")
        .should_not()
        .depend_on_files()
        .in_path("**/bootstrap/**")
    )
    assert_passes(rule)


def test_infrastructure_does_not_depend_on_bootstrap() -> None:
    rule = (
        project_files(SRC)
        .in_path("**/contexts/*/infrastructure/**")
        .should_not()
        .depend_on_files()
        .in_path("**/bootstrap/**")
        .because("wiring belongs only in the composition root")
    )
    assert_passes(rule)


def test_contexts_use_only_published_contracts() -> None:
    # One aggregated test: assert_passes raises on the first violating pair.
    # With the default single "core" context this loop is empty and passes;
    # add context slugs to CONTEXTS to enforce isolation between them.
    for source, target in CONTEXT_PAIRS:
        rule = (
            project_files(SRC)
            .in_path(f"**/contexts/{source}/**")
            .should_not()
            .depend_on_files()
            .in_path(f"**/contexts/{target}/**")
            .because(
                "one context may use another only via src/"
                f"{PKG}/contracts or published events, never its internals"
            )
        )
        assert_passes(rule)


def test_production_graph_has_no_cycles_including_between_contexts() -> None:
    rule = project_files(SRC).in_path("**/*.py").should().have_no_cycles()
    assert_passes(rule)
```

Supporting `pyproject.toml` (merge with any existing file; the architecture pin belongs in the dev group):

```toml
[project]
name = "{{PROJECT_SLUG}}"
version = "0.1.0"
requires-python = ">=3.10"
dependencies = []

[project.scripts]
"{{PROJECT_SLUG}}" = "{{PKG}}.__main__:main"

[dependency-groups]
dev = ["archunitpython==1.9.1", "pytest>=8", "ruff>=0.17"]

[build-system]
requires = ["hatchling"]
build-backend = "hatchling.build"

[tool.hatch.build.targets.wheel]
packages = ["src/{{PKG}}"]

[tool.pytest.ini_options]
pythonpath = ["src"]
testpaths = ["tests"]
markers = ["arch: executable architecture rules"]

[tool.ruff]
line-length = 100
target-version = "py310"

[tool.ruff.lint]
# Minimal stable gate: syntax/import errors and unused imports. Widen deliberately.
select = ["E4", "E7", "E9", "F"]
```

Minimal `src/{{PKG}}/__main__.py` composition root:

```python
from {{PKG}}.bootstrap.composition import build_app


def main() -> None:
    build_app()


if __name__ == "__main__":
    main()
```

## Commands

Merge these entries into the target `devbox.json` under `shell.scripts` (the common pre-commit template calls the exact names `lint`, `arch:check`, `test:fast`, and `test`):

```json
{
  "shell": {
    "scripts": {
      "lint": "uv run ruff check .",
      "arch:check": "uv run pytest tests/architecture -q",
      "test:fast": "uv run pytest tests --ignore=tests/architecture -q",
      "test": "uv run pytest -q",
      "check": "pre-commit run --all-files && uv run pytest -q"
    }
  }
}
```

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `uv run ruff check .`
- `{{ARCH_CHECK_COMMAND}}` -> `uv run pytest tests/architecture -q`
- `{{TEST_FAST_COMMAND}}` -> `uv run pytest tests --ignore=tests/architecture -q`
- `{{TEST_COMMAND}}` -> `uv run pytest -q`

First-run setup and native commands without Devbox (uv manages the virtualenv):

```bash
uv sync                                # create .venv and install the dev group
uv run ruff check .                    # stack lint/static analysis
uv run pytest tests/architecture -q    # architecture rules only
uv run pytest tests --ignore=tests/architecture -q   # fast unit tests
uv run pytest -q                       # full tests incl. architecture
uv run python -m {{PKG}}               # run the single deployable
```

Ensure the scaffold contains at least one non-architecture test under `tests/` so `test:fast` collects a file (pytest exits non-zero on empty collection otherwise).

## Pre-commit and CI

The common `.pre-commit-config.yaml.tmpl` already defines the local hooks with `pass_filenames: false` and `always_run: true`; no Python-specific pre-commit repository is required (Ruff runs through `uv run`, so the hook needs no pre-commit Ruff repo):

- pre-commit `static-analysis` -> `devbox run lint` (`uv run ruff check .`, project-wide)
- pre-commit `architecture-check` -> `devbox run arch:check` (static analysis; the target app is not imported, and the sample suite runs in well under a second)
- pre-commit `fast-tests` -> `devbox run test:fast`
- pre-push `full-tests` -> `devbox run test`

Install both hook types as the SKILL procedure does:

```bash
pre-commit install --hook-type pre-commit --hook-type pre-push
```

CI: install Devbox and run `devbox run check` (the template defines it as `pre-commit run --all-files && uv run pytest -q`), or without Devbox: `uv sync && uv run ruff check . && uv run pytest -q`. Keep `uv run pytest tests/architecture -q` as its own named CI step.

## Smoke test

Executed on 2026-12-30 with Python 3.12.11, archunitpython 1.9.1, pytest 9.2.0, ruff 0.17.8:

```bash
T="$(mktemp -d)/arch-smoke"; mkdir -p "$T"; cd "$T"
uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python archunitpython==1.9.1 pytest ruff
# Create the section 5 src/{{PKG}} tree (core/domain, application, infrastructure,
# bootstrap), tests/architecture/test_architecture.py from section 7, and run pytest
# with PYTHONPATH=src (or use the section 7 pyproject.toml + `uv sync`).

.venv/bin/python -m pytest tests/architecture -q
# Expected for the default one-context scaffold: 8 passed
# (six layer rules, the context-isolation test looping zero pairs, and the cycle rule).

# Negative check — domain imports infrastructure (concrete package name "shop"):
cat > src/shop/contexts/core/domain/evil.py <<'PY'
from shop.contexts.core.infrastructure.repo import InMemoryOrderRepository
PY
.venv/bin/python -m pytest tests/architecture -q
# Expected: exit non-zero; "FAILED ... test_domain_does_not_depend_on_infrastructure";
# AssertionError containing "Found 1 architecture violation(s)".
rm src/shop/contexts/core/domain/evil.py

# Negative check — cycle:
printf 'from shop.contexts.core.domain.b import B\nclass A: ...\n' > src/shop/contexts/core/domain/a.py
printf 'from shop.contexts.core.domain.a import A\nclass B: ...\n' > src/shop/contexts/core/domain/b.py
.venv/bin/python -m pytest tests/architecture -q
# Expected: test_production_graph_has_no_cycles... fails with a cycle report.
rm src/shop/contexts/core/domain/a.py src/shop/contexts/core/domain/b.py

.venv/bin/python -m pytest tests/architecture -q   # Expected: green again.
.venv/bin/ruff check src tests                     # Expected: "All checks passed!"
```

If a dependency rule unexpectedly passes, check that the target glob does not use `{braces}` (unsupported here) and that `project_files()` points at the directory containing the top-level package (`src/{{PKG}}` for this layout, not the repository root).

## Provenance

- [`archunit.net`](https://www.archunit.net/#libraries) is an independent third-party family; the site states it is "Not affiliated with TNG ArchUnit" and is maintained by DragonSec AI (site source: https://github.com/LukasNiessen/archunit.net). TNG ArchUnit is JVM-only, so ArchUnitPython is the requested third-party adapter for Python.
- Package `archunitpython` 1.9.1 verified on PyPI on 2026-12-30; MIT license and zero runtime dependencies verified from the wheel metadata; API names verified against the shipped `archunitpython/__init__.py` and fluent modules, not only the website.
- Verified by execution: green pytest suite, a forbidden-dependency failure, a cycle failure, and the ruff gate. Layer DSL (`project_layers`) signatures were read from source but not run in the smoke; slices/metrics/JSON-config rules are documented exports only — verify against https://lukasniessen.github.io/ArchUnitPython/ if the user requests them.
