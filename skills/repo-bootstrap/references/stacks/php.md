# PHP architecture adapter

## Selection branch

Exact stack key: `php`.

Use this file only when `STACK=php`. It covers Composer projects (plain libraries, Symfony, Laravel). The generated repository is one deployable Composer project now; bounded contexts live in one PSR-4 root and can later be extracted into separate Composer path packages without changing namespaces.

## Inputs

Resolve the common inputs from [`../inputs.md`](../inputs.md), plus:

| Variable             | Purpose                               | Default                                                                              |
| -------------------- | ------------------------------------- | ------------------------------------------------------------------------------------ |
| `PHP_VERSION`        | Runtime constraint                    | `^8.3` (ArchUnitPHP requires `php >= 8.3`; Devbox `php83` currently provides 8.3.38) |
| `PHP_ROOT_NS`        | PSR-4 root namespace mapped to `src/` | `App`                                                                                |
| `PHP_TEST_FRAMEWORK` | `phpunit` or `pest`                   | `phpunit`                                                                            |
| `PHP_ENTRY`          | Web and/or CLI entry                  | `public/index.php` plus optional `bin/bootstrap`                                     |
| `CONTEXTS`           | Bounded-context names (PascalCase)    | one placeholder context `Core`                                                       |

## Devbox packages

Merge into the target `devbox.json` `packages` array. Both coordinates were verified with `devbox info` during research: `php83` = PHP 8.3.38 and `php83Packages.composer` = Composer 2.11.4.

```json
{
  "packages": ["php83", "php83Packages.composer"]
}
```

If PHPUnit reports a missing extension, add the matching Devbox extension package, for example `php83Extensions.mbstring`, `php83Extensions.dom`, or `php83Extensions.tokenizer`, then rerun `devbox install`.

## Target layout mapping

| Canonical path                         | Idiomatic Composer mapping                                                                                                                                                         |
| -------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `apps/bootstrap` (entry + composition) | `public/index.php` (HTTP front controller) and/or `bin/bootstrap` (CLI, executable); composition root in `src/Bootstrap/Kernel.php` — the only class wiring every concrete adapter |
| `contexts/<context>/domain`            | `src/Contexts/<Context>/Domain/` → `{{PHP_ROOT_NS}}\Contexts\<Context>\Domain`                                                                                                     |
| `contexts/<context>/application`       | `src/Contexts/<Context>/Application/`                                                                                                                                              |
| `contexts/<context>/infrastructure`    | `src/Contexts/<Context>/Infrastructure/`                                                                                                                                           |
| `packages/contracts`                   | `src/Contracts/` (published DTOs/events/ports)                                                                                                                                     |
| `packages/platform`                    | `src/Platform/` (cross-cutting technical utilities)                                                                                                                                |
| `tests/architecture`                   | `tests/Architecture/ArchitectureTest.php` (PHPUnit `Architecture` suite)                                                                                                           |
| Manifest                               | `composer.json` with PSR-4 `{{PHP_ROOT_NS}}\\` → `src/` and dev PSR-4 `{{PHP_ROOT_NS}}\\Tests\\` → `tests/`                                                                        |

Framework variants: for **Laravel** put contexts under `app/Contexts/<Context>/...` (namespace `App\Contexts\...`) and use `public/index.php` + `artisan`; for **Symfony** keep `src/Contexts/...` with `public/index.php` + `bin/console`. Change the folder globs in the test below to match (`app/Contexts/...` for Laravel).

ArchUnitPHP reads Composer metadata and scans source statically; it does not boot the application. Every folder glob must match at least one PHP file or the rule fails with an empty-selection violation — generate one placeholder class in each layer directory the rules reference.

## Architecture dependency

The user chose the third-party ArchUnit-family adapter listed at <https://www.archunit.net/#libraries>. The PHP member is **ArchUnitPHP**, Composer package `archunit/archunit`.

Verified 2026-12-30 against Packagist and the cloned `v1.0.0` source:

- Package: [`archunit/archunit` `v1.0.0`](https://packagist.org/packages/archunit/archunit) (stable tag published 2026-12-26; also `v0.1.0-beta.1` and `dev-main`), license **MIT**, requirement **PHP `^8.3`**, runtime dependency `nikic/php-parser ^5.10`.
- Source: <https://github.com/dragonsec-ai/ArchUnitPHP> (tag `v1.0.0`; includes `CLA.md`).
- Docs: <https://dragonsec-ai.github.io/ArchUnitPHP/> and repo `README.md`, `docs/files.md`, `docs/namespaces.md`, `docs/layers.md`.
- Stack page: <https://www.archunit.net/php/>.
- Test integration: `ArchUnitPHP\Testing\PHPUnit\ArchitectureConstraint` extends PHPUnit's `Constraint`; upstream develops against `phpunit/phpunit ^12.5` (dev requirement) and documents Pest 4 usage through the same constraint.

Install as a dev dependency (Devbox commands; drop the `devbox run` prefix inside an active Devbox shell):

```bash
devbox run composer require --dev archunit/archunit:^1.0
devbox run composer require --dev phpunit/phpunit:^12.5
```

The exact API was confirmed in source (`src/ArchUnit.php`, `src/Files/FileSelection.php`, `src/Files/FilePredicates.php`, `src/Testing/ArchAssert.php`, `src/Testing/PHPUnit/ArchitectureConstraint.php`):

- `ArchUnitPHP\ArchUnit::files(?string $location = null)` (alias `projectFiles`)
- `->inFolder(string ...$patterns)`; `->should()` / `->shouldNot()`
- `->dependOnFiles()->inFolder('...')`; `->haveNoCycles()`; `->because('...')`
- `ArchUnitPHP\Testing\ArchAssert::passes($rule)` for plain PHP
- `new ArchitectureConstraint(bool $expectPassing = true, ?CheckOptions $options = null)` with `self::assertThat($rule, $constraint)`

## Complete architecture test

Merge this minimal `composer.json` (replace the vendor name `app` and `{{PROJECT_SLUG}}`; keep the PSR-4 mapping):

```json
{
  "name": "app/{{PROJECT_SLUG}}",
  "type": "project",
  "require": {
    "php": "^8.3"
  },
  "require-dev": {
    "archunit/archunit": "^1.0",
    "phpunit/phpunit": "^12.5"
  },
  "autoload": {
    "psr-4": {
      "App\\": "src/"
    }
  },
  "autoload-dev": {
    "psr-4": {
      "App\\Tests\\": "tests/"
    }
  },
  "config": {
    "allow-plugins": false,
    "sort-packages": true
  }
}
```

Create `phpunit.xml.dist` with separate suites so `test:fast` and `arch:check` are independently runnable:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<phpunit xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:noNamespaceSchemaLocation="vendor/phpunit/phpunit/phpunit.xsd"
         bootstrap="vendor/autoload.php"
         colors="true">
    <testsuites>
        <testsuite name="Unit">
            <directory>tests/Unit</directory>
        </testsuite>
        <testsuite name="Architecture">
            <directory>tests/Architecture</directory>
        </testsuite>
    </testsuites>
</phpunit>
```

Create `tests/Architecture/ArchitectureTest.php`. Replace `Core`/`Billing` with resolved PascalCase context names. It encodes: acyclic graph over `src/`, domain independence from application/infrastructure, application independence from infrastructure, and no cross-context internal dependencies (cross-context calls go through `src/Contracts/`).

```php
<?php

declare(strict_types=1);

namespace App\Tests\Architecture;

use ArchUnitPHP\ArchUnit;
use ArchUnitPHP\Testing\PHPUnit\ArchitectureConstraint;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class ArchitectureTest extends TestCase
{
    /** @var list<string> */
    private const CONTEXTS = ['Core']; // e.g. ['Core', 'Billing']

    public function testProductionGraphHasNoCycles(): void
    {
        $rule = ArchUnit::files()->inFolder('src/**')->should()->haveNoCycles();
        self::assertThat($rule, new ArchitectureConstraint());
    }

    /**
     * @return array<string, array{0:string, 1:string}>
     */
    public static function forbiddenDependencies(): array
    {
        $cases = [];
        foreach (self::CONTEXTS as $ctx) {
            $cases["{$ctx} domain must not depend on application"] = [
                "src/Contexts/{$ctx}/Domain/**",
                "src/Contexts/{$ctx}/Application/**",
            ];
            $cases["{$ctx} domain must not depend on infrastructure"] = [
                "src/Contexts/{$ctx}/Domain/**",
                "src/Contexts/{$ctx}/Infrastructure/**",
            ];
            $cases["{$ctx} application must not depend on infrastructure"] = [
                "src/Contexts/{$ctx}/Application/**",
                "src/Contexts/{$ctx}/Infrastructure/**",
            ];
            foreach (self::CONTEXTS as $other) {
                if ($other === $ctx) {
                    continue;
                }
                $cases["{$ctx} internals must not depend on {$other} internals"] = [
                    "src/Contexts/{$ctx}/**",
                    "src/Contexts/{$other}/**",
                ];
            }
        }
        return $cases;
    }

    #[DataProvider('forbiddenDependencies')]
    public function testForbiddenDependency(string $source, string $target): void
    {
        $rule = ArchUnit::files()
            ->inFolder($source)
            ->shouldNot()->dependOnFiles()
            ->inFolder($target)
            ->because('Follow the clean/DDD dependency rule; cross-context calls use src/Contracts');
        self::assertThat($rule, new ArchitectureConstraint());
    }
}
```

Provide at least one real unit test so the `Unit` suite is non-empty, for example `tests/Unit/SkeletonTest.php` with a trivial assertion replaced by real tests.

Pest alternative (verified in the upstream README): install `pestphp/pest:^4` and write `expect($rule)->toMatchConstraint(new ArchitectureConstraint());`. Do not invent Pest-specific rule methods; the same `$rule` builder is used.

Framework-free CI step alternative — `architecture_check.php` at the repo root:

```php
<?php

declare(strict_types=1);

require __DIR__ . '/vendor/autoload.php';

use ArchUnitPHP\ArchUnit;
use ArchUnitPHP\Testing\ArchAssert;

$rule = ArchUnit::files(__DIR__)->inFolder('src/**')->should()->haveNoCycles();
ArchAssert::passes($rule);
```

Run with `php architecture_check.php`; `ArchAssert::passes` throws `ArchUnitPHP\Testing\ArchitectureAssertionFailed` (non-zero exit) on violations.

## Commands

Merge into the target `devbox.json` `shell.scripts`:

```json
{
  "shell": {
    "scripts": {
      "setup": "composer install",
      "lint": "find src tests -type f -name '*.php' -print0 | xargs -0 -n 1 php -l",
      "arch:check": "vendor/bin/phpunit --testsuite Architecture",
      "test:fast": "vendor/bin/phpunit --testsuite Unit",
      "test": "vendor/bin/phpunit",
      "check": "find src tests -type f -name '*.php' -print0 | xargs -0 -n 1 php -l && vendor/bin/phpunit"
    }
  }
}
```

`lint` uses `php -l`, which is available with `php83` and exits non-zero on any parse error; if the project adopts PHPStan/PHP_CodeSniffer later, add those as Composer dev dependencies and extend `lint` (the upstream package itself uses `phpstan` and `phpcs`, but they are not required by consumers). Underlying commands: `vendor/bin/phpunit --testsuite Architecture|Unit`, `vendor/bin/phpunit`, `composer validate --strict`.

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `find src tests -type f -name '*.php' -print0 | xargs -0 -n 1 php -l`
- `{{ARCH_CHECK_COMMAND}}` -> `vendor/bin/phpunit --testsuite Architecture`
- `{{TEST_FAST_COMMAND}}` -> `vendor/bin/phpunit --testsuite Unit`
- `{{TEST_COMMAND}}` -> `vendor/bin/phpunit`

## Pre-commit and CI

```yaml
repos:
  - repo: local
    hooks:
      - id: php-lint
        name: PHP syntax lint
        entry: devbox run lint
        language: system
        pass_filenames: false
        files: '\.php$'
      - id: php-arch-check
        name: ArchUnitPHP architecture rules
        entry: devbox run arch:check
        language: system
        pass_filenames: false
        files: '(\.php$|(^|/)composer\.(json|lock)$|(^|/)phpunit\.xml(\.dist)?$)'
```

Minimal CI job (Devbox provides PHP 8.3 + Composer; commit `composer.lock` and `devbox.lock`):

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

Without Devbox in CI use `shivammathur/setup-php@v2` with `php-version: '8.3'`, tools `composer`, then `composer install` and `vendor/bin/phpunit`.

## Smoke test

1. Install and run the full suite in the scaffolded target:

   ```bash
   devbox run setup
   devbox run test
   ```

   Expected: PHPUnit exits `0`; the `Architecture` suite runs the cycle test plus one data-provider case per generated rule.

2. Negative control — add a forbidden reference from the `Core` domain to its infrastructure adapter in `src/Contexts/Core/Domain/Order.php` (the architecture check parses source and does not load the class, so the temporary edge is enough):

   ```php
   public function __construct(
       private string $id,
       private \App\Contexts\Core\Infrastructure\OrderRepo $repo,
   ) {}
   ```

   ```bash
   devbox run arch:check
   ```

   Expected: non-zero exit; the `ArchitectureConstraint` failure output lists the forbidden `Domain -> Infrastructure` dependency with the source file and evidence.

3. Revert the temporary constructor and rerun:

   ```bash
   devbox run arch:check   # expected: OK, exit 0
   devbox run check        # lint + all tests green
   ```

4. Registry/coordinate check:

   ```bash
   curl -fsSL https://packagist.org/packages/archunit/archunit.json \
     | grep -o '"v1.0.0"' | head -1
   # expected: "v1.0.0"
   ```

If Composer cannot resolve `archunit/archunit`, report the exact solver output. Because the package is newly published, do not replace it with a similarly named package; use the framework-free `ArchAssert` script only when the package itself is installed, otherwise fall back to a small dependency-boundary test built on `nikic/php-parser` (or the mature alternatives below) and record the substitution in the ADR.

## Provenance

- **Third-party status:** ArchUnitPHP is an independent community member of the ArchUnit family listed at <https://www.archunit.net/#libraries>. The archunit.net footer states the family is maintained by DragonSec AI and is "Not affiliated with TNG ArchUnit." Source: `dragonsec-ai/ArchUnitPHP` (repository created 2026-08; stable `v1.0.0` and Packagist record both date to 2026-12-26; the archunit.net snapshot reported 0 downloads and 1 GitHub star). Treat it as **very early/adopter-stage**: pin `^1.0` with `composer.lock`, prefer the explicit PHPUnit constraint over unreleased Pest helpers, and re-verify the registry during bootstrap. The repository includes a contributor `CLA.md`.
- **License:** MIT (Packagist metadata and repository `LICENSE`).
- **Verified vs documented:** package name, `v1.0.0` tag, PHP/parser requirements, autoload mapping, class/method names, PHPUnit constraint constructor, Pest expression, and plain-PHP assertion were verified 2026-12-30 via the Packagist API and a shallow source clone. The archunit.net PHP snippets match the upstream `README.md`. The exact PHPUnit class shipped here was executed under Devbox `php83` (PHP 8.3.38) with `phpunit/phpunit 12.5.52`: `composer install` resolved `archunit/archunit v1.0.0`; the shipped single-`Core` default passed 5/5, and a two-context instantiation (`Core` + `Billing`) passed 10/10 (one unit plus nine architecture cases); injecting a domain-to-infrastructure constructor reference failed both the cycle rule and the boundary rule with `has a forbidden dependency on ... (type-reference at line ...)`; reverting restored green. Every globbed layer must contain a PHP file or the rule fails with `No subjects matched the rule selectors` — the scaffold must emit a placeholder class per layer.
- **Canonical alternatives (mature):** [Deptrac](https://github.com/deptrac/deptrac) is the established dependency-layer analyzer for PHP/Composer (`deptrac/deptrac`; verify the current Composer coordinate and config schema during bootstrap), and [PHPArkitect](https://github.com/phparkitect/PhpArkitect) provides fluent architecture rules (`phparkitect/phparkitect`; verify current coordinates). Either is the safer default for an existing production codebase; ArchUnitPHP is the explicitly chosen family adapter here. Record the choice, version, maturity status, and non-affiliation in the architecture-tool ADR.
