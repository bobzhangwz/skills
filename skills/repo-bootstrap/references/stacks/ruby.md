# Ruby architecture adapter

## Selection branch

Exact stack key: `ruby`.

Use this file only when `STACK=ruby`. It covers plain Ruby gems/services and Rails modular monoliths. Do not mix this adapter's commands into another language branch.

## Inputs

Resolve the common inputs from [`../inputs.md`](../inputs.md), plus these Ruby-specific choices (ask in the same batch; use the default only after presenting it):

| Variable              | Purpose                                       | Default                                                                  |
| --------------------- | --------------------------------------------- | ------------------------------------------------------------------------ |
| `RUBY_FLAVOR`         | `gem` (plain Ruby) or `rails`                 | `gem`                                                                    |
| `RUBY_TEST_FRAMEWORK` | `rspec` or `minitest`                         | `rspec`                                                                  |
| `RUBY_VERSION`        | Minimum Ruby required by the architecture gem | `3.3` (ArchUnitRuby requires `>= 3.3`; Devbox resolves the latest 3.3.x) |
| `ENTRY_BIN`           | Executable name under `exe/`                  | `{{PROJECT_SLUG}}`                                                       |

The generated project stays **one deployable now**: one Ruby gem/application with `lib/{{PROJECT_SLUG}}/` as the single load path root. Bounded contexts are namespaces/folders, not separate gems yet; extract a context into its own gem only when a real deployment need appears.

## Devbox packages

Merge these packages into the target `devbox.json` `packages` array. `ruby@3.3` was verified with Devbox (`ruby 3.3.12`, Bundler `2.5.22`); Bundler ships with Ruby, so do not add a separate Bundler package.

```json
{
  "packages": ["ruby@3.3"]
}
```

If Devbox cannot resolve `ruby@3.3` on the target platform during bootstrap, run `devbox search ruby` and pin the newest available `3.3.x`, or use `ruby_3_3` as the Nix attribute name.

## Target layout mapping

Canonical logical layout from [`../target-layout.md`](../target-layout.md) mapped to idiomatic Ruby.

| Canonical path                         | Plain Ruby / gem mapping                                                                                                                                             | Rails mapping                                                                                             |
| -------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `apps/bootstrap` (entry + composition) | `exe/{{ENTRY_BIN}}` (executable requiring `lib/{{PROJECT_SLUG}}/bootstrap.rb`) and `lib/{{PROJECT_SLUG}}/bootstrap.rb` (only file that wires every concrete adapter) | `bin/rails` + `config/application.rb`; composition in `config/initializers/` or `app/contexts/bootstrap/` |
| `contexts/<context>/domain`            | `lib/{{PROJECT_SLUG}}/contexts/<context>/domain/**/*.rb`, module `::<Context>::Domain`                                                                               | `app/contexts/<context>/domain/**/*.rb` (Zeitwerk)                                                        |
| `contexts/<context>/application`       | `lib/{{PROJECT_SLUG}}/contexts/<context>/application/**/*.rb`                                                                                                        | `app/contexts/<context>/application/**/*.rb`                                                              |
| `contexts/<context>/infrastructure`    | `lib/{{PROJECT_SLUG}}/contexts/<context>/infrastructure/**/*.rb`                                                                                                     | `app/contexts/<context>/infrastructure/**/*.rb`                                                           |
| `packages/contracts`                   | `lib/{{PROJECT_SLUG}}/contracts/**/*.rb`                                                                                                                             | `app/contracts/**/*.rb` or `lib/contracts/**/*.rb`                                                        |
| `packages/platform`                    | `lib/{{PROJECT_SLUG}}/platform/**/*.rb`                                                                                                                              | `lib/platform/**/*.rb`                                                                                    |
| `tests/architecture`                   | `spec/architecture/architecture_spec.rb` for RSpec (or `test/architecture/architecture_test.rb` for Minitest)                                                        | Same                                                                                                      |
| Project manifest                       | `Gemfile` (plus `{{PROJECT_SLUG}}.gemspec` only when extracting/publishing)                                                                                          | `Gemfile` + Rails app files                                                                               |

Rules use project-relative `/`-separated globs. `*` stays inside one path segment; `**` crosses directories. Every folder selected by a rule must contain at least one matching Ruby file, otherwise ArchUnitRuby raises an empty-selection violation; create the placeholder class for every layer directory you generate.

Rails note: Zeitwerk code often has no explicit `require`, so for Rails apps analyze constants too. Use the CLI flag `--dependency-analysis imports_and_constants` (verified in the upstream guide) or the equivalent check options; see the [official guide](https://dragonsec-ai.github.io/ArchUnitRuby/) for the current options shape.

## Architecture dependency

The user chose the third-party ArchUnit-family adapter listed at <https://www.archunit.net/#libraries>. For Ruby the library is **ArchUnitRuby**, published as the `archunit` gem.

Verified 2026-12-30 against RubyGems and the tagged source:

- Gem: [`archunit` `1.2.0`](https://rubygems.org/gems/archunit) (published 2026-11-28; older: 1.1.0, 1.0.0, 0.0.1), license **MIT**, `required_ruby_version >= 3.3`.
- Runtime dependencies (declared in the gemspec): `prism >= 1.0, < 2.0`, `json >= 2.7, < 3.0`, `csv >= 3.3, < 4.0`. RSpec/Minitest are optional integrations, not runtime dependencies.
- Source: <https://github.com/dragonsec-ai/ArchUnitRuby> (tag `v1.2.0`; MIT `LICENSE`).
- Docs: <https://dragonsec-ai.github.io/ArchUnitRuby/> and the repo's `README.md`, `GUIDE.md`, `API.md`.
- Stack page: <https://www.archunit.net/ruby/>.

Add to the target `Gemfile`:

```ruby
# Gemfile
source 'https://rubygems.org'

group :development, :test do
  gem 'archunit', '~> 1.2.0'
  gem 'rspec', '~> 3.13'        # omit if RSpec already present; for Minitest omit this line
  gem 'rubocop', '~> 1.75', require: false
end
```

Install:

```bash
devbox run bundle install
# or, without Devbox: bundle install
```

The exact DSL used below was cross-checked against the gem source (`lib/archunit.rb`, `lib/archunit/testing/rspec_adapter.rb`, `lib/archunit/testing/minitest_adapter.rb`): entry `ArchUnit.project_files`; selectors `in_folder` / `in_path`; moods `should` / `should_not`; predicates `have_no_cycles`, `depend_on_files.in_folder(...)`; terminal `because(...)`; RSpec matcher `expect(rule).to pass`; Minitest `assert_passes(rule)`; framework-neutral `ArchUnit.assert_passes(rule)`.

## Complete architecture test

Create `spec/architecture/architecture_spec.rb`. Replace `{{PROJECT_SLUG}}` and the `CONTEXTS` list with resolved values (one default context `core` is allowed only as a clearly labeled placeholder). This file encodes: acyclic graph over production code, DDD layer direction (`domain` independent of outer layers, `application` independent of `infrastructure`), and no access from one context's internals to another context's internals (cross-context calls go through `lib/{{PROJECT_SLUG}}/contracts/`).

```ruby
# frozen_string_literal: true

require 'archunit'

PROJECT_SLUG = '{{PROJECT_SLUG}}'
CONTEXTS = %w[{{CONTEXTS}}].freeze # e.g. %w[core billing]

RSpec.describe 'Architecture rules' do
  it 'keeps the production dependency graph acyclic' do
    rule = ArchUnit.project_files.in_path('lib/**/*.rb').should.have_no_cycles
    expect(rule).to pass
  end

  CONTEXTS.each do |ctx|
    %w[application infrastructure].each do |outer|
      it "forbids #{ctx}/domain -> #{outer}" do
        rule = ArchUnit.project_files
                       .in_folder("lib/#{PROJECT_SLUG}/contexts/#{ctx}/domain/**")
                       .should_not.depend_on_files
                       .in_folder("lib/#{PROJECT_SLUG}/contexts/#{ctx}/#{outer}/**")
                       .because('Domain code must not depend on outer layers (dependency rule)')
        expect(rule).to pass
      end
    end

    it "forbids #{ctx}/application -> infrastructure" do
      rule = ArchUnit.project_files
                     .in_folder("lib/#{PROJECT_SLUG}/contexts/#{ctx}/application/**")
                     .should_not.depend_on_files
                     .in_folder("lib/#{PROJECT_SLUG}/contexts/#{ctx}/infrastructure/**")
                     .because('Application depends on domain and ports, not concrete adapters')
      expect(rule).to pass
    end

    (CONTEXTS - [ctx]).each do |other|
      it "forbids #{ctx} internals -> #{other} internals" do
        rule = ArchUnit.project_files
                       .in_folder("lib/#{PROJECT_SLUG}/contexts/#{ctx}/**")
                       .should_not.depend_on_files
                       .in_folder("lib/#{PROJECT_SLUG}/contexts/#{other}/**")
                       .because('Use the published contracts namespace between bounded contexts')
        expect(rule).to pass
      end
    end
  end
end
```

For a Rails layout replace the `lib/{{PROJECT_SLUG}}/contexts/...` prefixes with `app/contexts/...` and add the constant-analysis option documented upstream for Zeitwerk apps.

Minitest equivalent (if `RUBY_TEST_FRAMEWORK=minitest`): create `test/architecture/architecture_test.rb`, require `minitest/autorun` **before** `archunit`, and call `assert_passes rule` inside `test` blocks; the same rule builders apply. Plain-Ruby/CI form is `ArchUnit.assert_passes(rule)` (raises `ArchUnit::AssertionFailure`).

Minimal RuboCop config so `lint` passes on the generated skeleton (`.rubocop.yml`):

```yaml
AllCops:
  TargetRubyVersion: 3.3
  NewCops: disable
Style/Documentation:
  Enabled: false
Metrics/BlockLength:
  Exclude:
    - "spec/**/*"
```

Optional CLI baseline (ArchUnitRuby 1.1+, useful in `existing` mode): `bundle exec archunit init`, `bundle exec archunit baseline --output .archunit-baseline.json`, then `bundle exec archunit check --baseline .archunit-baseline.json`. Verify the current CLI flags with `bundle exec archunit --help` during bootstrap.

## Commands

Merge these scripts into the target `devbox.json` `shell.scripts` object:

```json
{
  "shell": {
    "scripts": {
      "setup": "bundle install",
      "lint": "bundle exec rubocop",
      "arch:check": "bundle exec rspec spec/architecture",
      "test:fast": "bundle exec rspec --exclude-pattern 'spec/architecture/**/*_spec.rb'",
      "test": "bundle exec rspec",
      "check": "bundle exec rubocop && bundle exec rspec"
    }
  }
}
```

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `bundle exec rubocop`
- `{{ARCH_CHECK_COMMAND}}` -> `bundle exec rspec spec/architecture`
- `{{TEST_FAST_COMMAND}}` -> `bundle exec rspec --exclude-pattern 'spec/architecture/**/*_spec.rb'`
- `{{TEST_COMMAND}}` -> `bundle exec rspec`

Underlying commands without Devbox:

```bash
bundle exec rubocop
bundle exec rspec spec/architecture          # arch:check
bundle exec rspec                            # full test (includes architecture specs)
```

If RSpec is not the chosen framework, replace the RSpec commands with `bundle exec ruby -Itest -e 'Dir.glob("test/**/*_test.rb").each { |f| require File.expand_path(f) }'` or `bundle exec rake test` for a Rails gem; keep the script names `arch:check`, `test:fast`, `test`, `lint`, `check` unchanged.

## Pre-commit and CI

Merge the stack-specific local hooks into `.pre-commit-config.yaml`. The common formatter/editor hooks come from the skill templates; these are the Ruby static-analysis and architecture hooks:

```yaml
repos:
  - repo: local
    hooks:
      - id: ruby-lint
        name: RuboCop static analysis
        entry: devbox run lint
        language: system
        pass_filenames: false
        files: '\.rb$'
      - id: ruby-arch-check
        name: ArchUnitRuby architecture rules
        entry: devbox run arch:check
        language: system
        pass_filenames: false
        files: '(\.rb$|(^|/)Gemfile(\.lock)?$|\.rubocop\.yml$)'
```

Install hooks with `pre-commit install --hook-type pre-commit --hook-type pre-push` as the main skill directs.

CI (`.github/workflows/ci.yml` minimal Devbox job; pin the Devbox installer/version via `devbox.lock` for reproducibility):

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

Without Devbox in CI: `ruby/setup-ruby@v1` with `ruby-version: '3.3'`, bundler cache, then `bundle exec rubocop` and `bundle exec rspec`.

## Smoke test

Run inside the scaffolded target root after `devbox run bundle install`.

1. Positive run:

   ```bash
   devbox run arch:check
   ```

   Expected: RSpec exits `0`, all generated architecture examples pass (the cycle example plus one example per generated rule).

2. Negative control — introduce a forbidden dependency from the `core` domain to its infrastructure adapter:

   ```bash
   printf "\nrequire_relative '../infrastructure/<one_infrastructure_file>'\n" \
     >> "lib/{{PROJECT_SLUG}}/contexts/core/domain/<one_domain_file>.rb"
   devbox run arch:check
   ```

   Expected: non-zero exit and an ArchUnitRuby report containing `File dependency violation` and a `depends on forbidden file` line naming both paths and the offending source line.

3. Revert the temporary line (`git checkout -- <file>` or delete it) and rerun:

   ```bash
   devbox run arch:check   # expected: exit 0
   ```

4. Registry/coordinate check (no project needed):

   ```bash
   curl -fsSL https://rubygems.org/api/v1/gems/archunit.json | grep -E '"version"|"licenses"'
   # expected: "version":"1.2.0" and "licenses":["MIT"]
   ```

If the gem cannot be installed from RubyGems in the target environment, report the exact Bundler error; do not substitute an invented gem name. The conservative fallback is the framework-neutral assertion path (`ArchUnit.assert_passes`) or a plain dependency-boundary test using `RubyVM::InstructionSequence`/`Prism` only if the `archunit` gem itself is unavailable — otherwise use the gem.

## Provenance

- **Third-party status:** ArchUnitRuby is an independent community implementation in the ArchUnit family listed on <https://www.archunit.net/#libraries>. The archunit.net site states it is "Maintained by DragonSec AI" and is "Not affiliated with TNG ArchUnit." The gem metadata names authors as "ArchUnitRuby contributors"; the source repository is `dragonsec-ai/ArchUnitRuby` (created 2026-08, ~105 stars and ~3.6k total gem downloads at the 2026-12-30 verification — young and low-adoption; pin the version and keep `Gemfile.lock`).
- **License:** MIT (verified in gemspec, RubyGems metadata, and repository `LICENSE`).
- **Verified vs documented:** gem name `archunit`, version `1.2.0`, Ruby `>= 3.3`, runtime dependencies, install command, RSpec/Minitest/plain-Ruby assertions, CLI existence, and the exact fluent chain used above were verified against RubyGems and a shallow clone of the tagged source on 2026-12-30. The archunit.net marketing page was used only as an index; its snippets were confirmed against upstream `README.md`/`GUIDE.md`/source. The exact RSpec block shipped here was then executed under Devbox `ruby@3.3` (3.3.12) with the published `archunit 1.2.0`: 9/9 examples passed; injecting `require_relative '../infrastructure/order_repo'` into a domain file failed with the documented `File dependency violation ... depends on forbidden file ...`; the shipped `.rubocop.yml` plus aligned-chain formatting passes `rubocop` clean. Rails constant-analysis option details and the latest RuboCop 1.x version should still be re-confirmed during target bootstrap.
- **Canonical alternatives:** [Shopify Packwerk](https://github.com/Shopify/packwerk) (with `packwerk-extensions`) is the established Rails/package-boundary tool and is the safer choice for an existing Rails monolith; [ArchRuby](https://github.com/archruby/archruby) is a separate older community architecture checker (verify its current gem coordinates before use). Native RSpec/Minitest boundary tests remain the zero-dependency fallback. Record the tool choice and its third-party status in the architecture-tool ADR required by the main skill.
