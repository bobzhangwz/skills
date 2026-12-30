# Common tooling

## Devbox and direnv

`devbox.json` owns system-level toolchains and stable task entry points. Native package managers still own application libraries and language-specific dependencies.

The generated `.envrc` must activate Devbox before loading project environment files:

```bash
#!/usr/bin/env bash
eval "$(devbox generate direnv --print-envrc)"
dotenv_if_exists .env.dev
```

Run `direnv allow` after writing it. Commit `.env.dev.example`; ignore `.env.dev`, `.env`, and `.env.local`.

Use these Devbox scripts as the stable interface:

```json
{
  "scripts": {
    "format": "npx --yes oxfmt@0.85.0 --write '**/*.{toml,md,markdown,yaml,yml,json,jsonc}'",
    "format:check": "npx --yes oxfmt@0.85.0 --check '**/*.{toml,md,markdown,yaml,yml,json,jsonc}'",
    "lint": "<stack static analysis command>",
    "arch:check": "<stack architecture command>",
    "test:fast": "<stack fast test command>",
    "test": "<full stack test command>",
    "check": "pre-commit run --all-files && <full stack test command>"
  }
}
```

The selected stack adapter supplies exact `lint`, `arch:check`, `test:fast`, and full `test` commands.

## Oxfmt scope

Oxfmt `0.85.0` supports `--check`, `--write`, and glob paths. The requested document/config scope is:

```text
\.(toml|md|markdown|ya?ml|json|jsonc)$
```

Do not let the default pre-commit oxfmt hook restrict the run to JavaScript/TypeScript. The generated local hook overrides file selection. A standalone check is:

```bash
npx --yes oxfmt@0.85.0 --check '**/*.{toml,md,markdown,yaml,yml,json,jsonc}'
```

If the repository contains source files handled by a native formatter, keep that formatter separate; this oxfmt scope is for documentation and configuration files.

## EditorConfig

Commit `.editorconfig` with UTF-8, LF, final newline, and trailing whitespace rules. Markdown gets trailing-whitespace allowance because two trailing spaces can be intentional line breaks.

## Pre-commit layering

Pre-commit is client-side and bypassable; CI remains authoritative.

- `pre-commit` stage: whitespace/conflict checks, YAML/JSON/TOML syntax, private-key/large-file guards, EditorConfig, oxfmt, stack-specific static analysis, fast architecture check, and fast unit tests.
- `pre-push` stage: full test suite and complete checks when they are too slow for commit.
- Whole-graph architecture checks use `pass_filenames: false` and `always_run: true` because a change in one staged file can create a forbidden edge elsewhere.

The generated common `.pre-commit-config.yaml.tmpl` and `devbox.json.tmpl` are authoritative for hook IDs, stages, and script names. Stack adapter YAML/JSON snippets explain what each command does; do not append duplicate `lint`, architecture, or test hooks unless the adapter explicitly supplies a native hook repository that the common template lacks.

Install both hook types:

```bash
pre-commit install --hook-type pre-commit
pre-commit install --hook-type pre-push
```

Pinned common hook revisions verified during skill authoring:

- `pre-commit/pre-commit-hooks` `v6.0.0`;
- `editorconfig-checker/editorconfig-checker.python` `3.11.1`;
- oxfmt local hook dependency `oxfmt@0.85.0`.

Run `pre-commit autoupdate` only when the user asks to update pinned revisions; otherwise reproducibility matters more than newest tags.

## Verification commands

```bash
devbox install
direnv allow
devbox run format
devbox run format:check
pre-commit run --all-files
devbox run arch:check
devbox run test:fast
```

A missing host `direnv`, Nix, or Devbox prerequisite is an environment setup failure to report, not a reason to delete the Devbox contract.
