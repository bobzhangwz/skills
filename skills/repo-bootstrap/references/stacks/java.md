# Java architecture adapter

## Selection branch

Accepted stack key: `java`.

## Inputs

Resolve from the user/project (see `references/inputs.md`):

- `PROJECT_SLUG`, Maven `groupId` (e.g. `com.acme`), and root Java package (e.g. `com.acme.shop`).
- `CONTEXTS` — bounded-context slugs; default one context named `core`.
- `ENTRY_MODULE` — default `apps/bootstrap` (the sole `main` class and composition root).
- Build tool — this adapter defaults to **Maven multi-module**, because the full JUnit + CLI path below was executed end-to-end with Maven 3.10.2 and JDK 25. A Gradle alternative is documented.
- **JDK 25 is required to run ArchUnitJava 1.0.0**: its jar is compiled with `--release 25` (class file version 69). JDK 21 fails with `UnsupportedClassVersionError`. The analyzed application classes themselves may target Java 8–25 (the tool reads bytecode without loading them).

## Devbox packages

Merge into `devbox.json` `packages`:

```json
{
  "packages": ["jdk25", "maven"]
}
```

Verified in the current Devbox 0.23 index: `jdk25` installs Zulu JDK 25.0.5 and `maven` installs Maven 3.10.2, with Maven using the JDK 25 `JAVA_HOME` when `jdk25` is the only JDK package. Do **not** also add plain `jdk`: in this snapshot plain `jdk` resolves to Zulu 21 and wins `JAVA_HOME` (observed `mvn -version` reporting Java 21 with both packages present), which cannot load the ArchUnitJava jar. The native build tool (Maven/Gradle) remains responsible for application libraries, including `archunitjava` and JUnit.

## Target layout mapping

Maven multi-module repository, one deployable now. `references/target-layout.md` summarizes Java as "Gradle subproject"; the physical module directories are identical under Maven, which is the verified default in this adapter — substitute `build.gradle.kts`/`settings.gradle.kts` only when the user's repo already standardizes on Gradle.

| Canonical logical layout            | Java/Maven physical path                                                                               |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `apps/bootstrap`                    | Maven module `apps/bootstrap/` with `.../bootstrap/Main.java` — only `main` class and composition root |
| `contexts/<context>/domain`         | Module `contexts/<context>/`, package `<group>.core.domain` (or `<rootpkg>.contexts.<context>.domain`) |
| `contexts/<context>/application`    | Same module, `...application`                                                                          |
| `contexts/<context>/infrastructure` | Same module, `...infrastructure`                                                                       |
| `contexts/<context>/transport`      | Same module, `...transport` (omit until needed)                                                        |
| `packages/contracts`                | Maven module `packages/contracts/` (published DTOs/events)                                             |
| `packages/platform`                 | Maven module `packages/platform/` (technical utilities)                                                |
| `tests/architecture`                | Maven module `tests/architecture/` holding `archunitjava.properties` runner test                       |

Each module has its own `pom.xml`; the root `pom.xml` lists `<modules>` in reactor order. Cross-context calls go through `packages/contracts`; the bootstrap module depends on every context module and wires implementations. Future extraction: split a context module into its own repository/deployable without changing its package names or the architecture globs.

## Architecture dependency

Third-party **ArchUnitJava** from the archunit.net family (the requested archunit.net adapter, distinct from TNG):

- Coordinates: **`io.github.tristankruse:archunitjava:1.0.0`**
- Verified on Maven Central on 2026-12-30: artifact path `io/github/tristankruse/archunitjava/1.0.0/` (also `0.1.0`); the Central search index lags, so use the direct repository or the Sonatype page.
- Maven: https://central.sonatype.com/artifact/io.github.tristankruse/archunitjava/1.0.0
- Jar/POM: https://repo1.maven.org/maven2/io/github/tristankruse/archunitjava/1.0.0/
- License: MIT (POM `<licenses>`). POM SCM: https://github.com/dragonsec-ai/ArchUnitJava (maintainer DragonSec AI / Lukas Niessen; original developer Tristan Kruse).
- Docs: https://dragonsec-ai.github.io/ArchUnitJava/
- Runtime: JDK 25+; no transitive compile dependencies (JUnit is optional/test scope in the published POM).

Maven dependency for `tests/architecture/pom.xml`:

```xml
<dependency>
  <groupId>io.github.tristankruse</groupId>
  <artifactId>archunitjava</artifactId>
  <version>1.0.0</version>
</dependency>
```

Gradle alternative (the exact coordinate quoted on https://www.archunit.net/java/; not executed here — verify during bootstrap):

```kotlin
testImplementation("io.github.tristankruse:archunitjava:1.0.0")
```

Verified library surface (from the downloaded 1.0.0 jar with `javap` and direct execution):

- CLI main class: **`dev.archunitjava.cli.ArchUnitJavaCli`** (the jar has no `Main-Class` manifest attribute).
- Usage: `archunitjava <check|graph|explain|validate-config> --config <file> --root <approved-directory> [--result-format console|json|sarif|junit-xml] [--graph-format dot|mermaid|json|csv|d2|html]`
- Exit codes (verified live): `0` pass, `2` bad CLI usage, `3` invalid config/root, `4` analysis error, `5` policy violation.
- Programmatic runner: `new dev.archunitjava.cli.CliRunner().run(String[] args, Appendable out, Appendable err): int`; compare against `dev.archunitjava.cli.CliExitCode.SUCCESS.code()` (`0`; `POLICY_VIOLATION` is `5`).
- `dev.archunitjava.junit.ArchitectureAssertions.assertPasses(...)` exists, but its Java rule-builder API was not exercised; the verified path is the properties file plus `CliRunner` JUnit wrapper below.
- In 1.0.0 bytecode `CliRuleKind` contains only `DEPENDENCY` and `CYCLES`, and `CliGraphDomain` only `TYPES`/`PACKAGES`. The archunit.net page also describes layers/slices/members/metrics/baselines; treat those as documented-but-not-verified for this version and check the official docs before using them.

Canonical mature alternative: **TNG ArchUnit**, coordinates `com.tngtech.archunit:archunit-junit5:1.5.1` (latest release verified in Maven metadata on 2026-12-30; docs https://www.archunit.org/getting-started, source https://github.com/TNG/ArchUnit). It is the conventional choice for JUnit-native fluent rules; this adapter uses the requested archunit.net family.

## Complete architecture test

### 1. `archunitjava.properties` at the repository root

The schema and every key below were accepted by `validate-config` and executed by `check` against compiled classes. The example uses the verified default package layout (`com.example.core.<layer>`, `com.example.bootstrap`); substitute the resolved group/package and add one rule block per context. `inputs` is a comma-separated list of every module's compiled output.

```properties
schema=archunitjava.cli.v1
inputs=contexts/core/target/classes,apps/bootstrap/target/classes
rules=domainApp,domainInfra,domainBoot,appInfra,appBoot,infraBoot,contextCycles,graphCycles

# domain must not depend on application
rule.domainApp.domain=types
rule.domainApp.mode=no
rule.domainApp.origins=glob:com.example.core.domain.**
rule.domainApp.targets=glob:com.example.core.application.**
rule.domainApp.external=ignore

# domain must not depend on infrastructure
rule.domainInfra.domain=types
rule.domainInfra.mode=no
rule.domainInfra.origins=glob:com.example.core.domain.**
rule.domainInfra.targets=glob:com.example.core.infrastructure.**
rule.domainInfra.external=ignore

# domain must not depend on the bootstrap composition root
rule.domainBoot.domain=types
rule.domainBoot.mode=no
rule.domainBoot.origins=glob:com.example.core.domain.**
rule.domainBoot.targets=glob:com.example.bootstrap.**
rule.domainBoot.external=ignore

# application depends on domain/ports, never concrete infrastructure
rule.appInfra.domain=types
rule.appInfra.mode=no
rule.appInfra.origins=glob:com.example.core.application.**
rule.appInfra.targets=glob:com.example.core.infrastructure.**
rule.appInfra.external=ignore

# application must not depend on bootstrap wiring
rule.appBoot.domain=types
rule.appBoot.mode=no
rule.appBoot.origins=glob:com.example.core.application.**
rule.appBoot.targets=glob:com.example.bootstrap.**
rule.appBoot.external=ignore

# infrastructure implements ports; it must not depend on bootstrap
rule.infraBoot.domain=types
rule.infraBoot.mode=no
rule.infraBoot.origins=glob:com.example.core.infrastructure.**
rule.infraBoot.targets=glob:com.example.bootstrap.**
rule.infraBoot.external=ignore

# no package cycles inside/across contexts
rule.contextCycles.kind=cycles
rule.contextCycles.domain=packages
rule.contextCycles.origins=glob:com.example.core.**

# whole deployed graph acyclic (includes bootstrap and cross-context edges)
rule.graphCycles.kind=cycles
rule.graphCycles.domain=packages
rule.graphCycles.origins=glob:com.example.**
```

Notes: `mode=no` means the origin set must have **no** dependencies on the target set. Globs match qualified Java names (`com.example.core.domain.**`); `external=ignore` suppresses JDK/third-party edges. Empty origin/target selections fail analysis by default — keep globs aligned with packages that exist. For multiple contexts, generate additional dependency blocks per context and broaden `contextCycles.origins` to the shared contexts package (e.g. `glob:com.example.shop.contexts.**`).

### 2. JUnit 5/6 wrapper — `tests/architecture/src/test/java/com/example/arch/ArchitectureCliTest.java`

This exact class was compiled and run with JUnit Jupiter 6.1.3 and Surefire 3.6.0:

```java
package com.example.arch;

import dev.archunitjava.cli.CliExitCode;
import dev.archunitjava.cli.CliRunner;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class ArchitectureCliTest {

    @Test
    void architecturePasses() {
        StringBuilder out = new StringBuilder();
        StringBuilder err = new StringBuilder();
        int exit = new CliRunner().run(
                new String[] {"check", "--config", "archunitjava.properties", "--root", "."},
                out,
                err);
        // Include the rendered report in the assertion so CI shows the violations.
        assertEquals(CliExitCode.SUCCESS.code(), exit,
                out + System.lineSeparator() + err);
    }
}
```

### 3. Minimal Maven wiring

Root `pom.xml` (the two application/context module poms only need the parent and their own `<artifactId>`; `apps/bootstrap` additionally depends on the `core` module):

```xml
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>com.example</groupId>
  <artifactId>repo-bootstrap</artifactId>
  <version>0.0.1-SNAPSHOT</version>
  <packaging>pom</packaging>

  <modules>
    <module>contexts/core</module>
    <module>apps/bootstrap</module>
    <module>tests/architecture</module>
  </modules>

  <properties>
    <maven.compiler.release>25</maven.compiler.release>
    <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
    <junit.version>6.1.3</junit.version>
  </properties>

  <dependencyManagement>
    <dependencies>
      <dependency>
        <groupId>org.junit</groupId>
        <artifactId>junit-bom</artifactId>
        <version>${junit.version}</version>
        <type>pom</type>
        <scope>import</scope>
      </dependency>
    </dependencies>
  </dependencyManagement>

  <build>
    <plugins>
      <plugin>
        <groupId>org.apache.maven.plugins</groupId>
        <artifactId>maven-compiler-plugin</artifactId>
        <version>3.16.0</version>
        <configuration>
          <release>25</release>
          <compilerArgs><arg>-Xlint:all</arg></compilerArgs>
        </configuration>
      </plugin>
    </plugins>
    <pluginManagement>
      <plugins>
        <plugin>
          <groupId>org.apache.maven.plugins</groupId>
          <artifactId>maven-surefire-plugin</artifactId>
          <version>3.6.0</version>
        </plugin>
      </plugins>
    </pluginManagement>
  </build>
</project>
```

`tests/architecture/pom.xml` (the `workingDirectory` makes `archunitjava.properties` and `--root .` resolve at the repository root):

```xml
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <parent>
    <groupId>com.example</groupId>
    <artifactId>repo-bootstrap</artifactId>
    <version>0.0.1-SNAPSHOT</version>
    <relativePath>../../pom.xml</relativePath>
  </parent>
  <artifactId>architecture-tests</artifactId>

  <dependencies>
    <dependency>
      <groupId>io.github.tristankruse</groupId>
      <artifactId>archunitjava</artifactId>
      <version>1.0.0</version>
    </dependency>
    <dependency>
      <groupId>org.junit.jupiter</groupId>
      <artifactId>junit-jupiter</artifactId>
      <scope>test</scope>
    </dependency>
    <!-- Reactor ordering: build the analyzed modules before this test module. -->
    <dependency>
      <groupId>com.example</groupId>
      <artifactId>core</artifactId>
      <version>${project.version}</version>
      <scope>test</scope>
    </dependency>
    <dependency>
      <groupId>com.example</groupId>
      <artifactId>bootstrap</artifactId>
      <version>${project.version}</version>
      <scope>test</scope>
    </dependency>
  </dependencies>

  <build>
    <plugins>
      <plugin>
        <groupId>org.apache.maven.plugins</groupId>
        <artifactId>maven-surefire-plugin</artifactId>
        <configuration>
          <workingDirectory>${maven.multiModuleProjectDirectory}</workingDirectory>
        </configuration>
      </plugin>
    </plugins>
  </build>
</project>
```

## Commands

Merge these entries into the target `devbox.json` under `shell.scripts` (the common pre-commit template calls the exact names `lint`, `arch:check`, `test:fast`, and `test`):

```json
{
  "shell": {
    "scripts": {
      "lint": "mvn -q -DskipTests test-compile",
      "arch:check": "mvn -q -pl tests/architecture -am test",
      "test:fast": "mvn -q -pl contexts/core,apps/bootstrap test",
      "test": "mvn -q test",
      "check": "pre-commit run --all-files && mvn -q test"
    }
  }
}
```

For `templates/common/devbox.json.tmpl` substitution use the raw commands:

- `{{LINT_COMMAND}}` -> `mvn -q -DskipTests test-compile` (javac `-Xlint:all` is configured in the root POM)
- `{{ARCH_CHECK_COMMAND}}` -> `mvn -q -pl tests/architecture -am test`
- `{{TEST_FAST_COMMAND}}` -> `mvn -q -pl contexts/core,apps/bootstrap test`
- `{{TEST_COMMAND}}` -> `mvn -q test` (all modules, including `tests/architecture`)

Equivalent direct commands (with JDK 25 and Maven 3.9+):

```bash
mvn -DskipTests test-compile                 # compile + javac -Xlint:all static gate
mvn -pl tests/architecture -am test          # build upstream modules and run the architecture JUnit test
mvn -pl contexts/core,apps/bootstrap test    # fast module unit tests
mvn test                                     # all modules, including architecture
mvn verify                                   # full lifecycle gate used by CI

# Direct CLI without JUnit (jar is in ~/.m2 after the first Maven build):
java -cp "$HOME/.m2/repository/io/github/tristankruse/archunitjava/1.0.0/archunitjava-1.0.0.jar" \
  dev.archunitjava.cli.ArchUnitJavaCli check \
  --config archunitjava.properties --root .
# echo $? -> 0 pass, 5 policy violation, 4 analysis error, 3 bad config, 2 usage
```

Gradle repositories use `repositories { mavenCentral() }` and `./gradlew test`; install a Gradle release that supports JDK 25 (the Devbox `gradle` package in the current snapshot is 8.14.x — verify JDK 25 support or use the Gradle wrapper with a current Gradle 9.x during bootstrap).

## Pre-commit and CI

The common `.pre-commit-config.yaml.tmpl` already defines the local hooks with `pass_filenames: false` and `always_run: true`; no Java-specific pre-commit repository is required:

- pre-commit `static-analysis` -> `devbox run lint` (`mvn test-compile` with `-Xlint:all`; advisory warnings — add `<failOnWarning>true</failOnWarning>` to the compiler plugin for a harder gate)
- pre-commit `architecture-check` -> `devbox run arch:check` (builds the upstream modules and runs `ArchitectureCliTest`; failures print the CLI report and end with `expected: <0> but was: <5>`)
- pre-commit `fast-tests` -> `devbox run test:fast`
- pre-push `full-tests` -> `devbox run test` (full reactor, including the architecture module)

Install both hook types as the SKILL procedure does:

```bash
pre-commit install --hook-type pre-commit --hook-type pre-push
```

Maven reactor builds are whole-project, so `pass_filenames: false` is required. The common template runs `architecture-check` at pre-commit; on a large reactor move only that hook to `stages: [pre-push]` in the merged `.pre-commit-config.yaml` — `full-tests` already runs the architecture suite before push because `mvn test` includes `tests/architecture`.

CI: use a JDK 25 setup action and run `devbox run check` (the template defines it as `pre-commit run --all-files && mvn -q test`), or directly `mvn -B verify`. Keep `mvn -pl tests/architecture -am test` as a separate named CI step; upload `**/target/surefire-reports/` and, if configured, the CLI's `--result-format junit-xml`/`sarif` output.

## Smoke test

The following was executed on 2026-12-30 (Devbox `jdk25` = Zulu 25.0.5, Maven 3.10.2, archunitjava 1.0.0, JUnit Jupiter 6.1.3, Surefire 3.6.0) in a throwaway multi-module project:

```bash
T="$(mktemp -d)/arch-smoke"; mkdir -p "$T"; cd "$T"
devbox init >/dev/null
devbox add jdk25 maven
# Create the root/module poms, archunitjava.properties, the JUnit class from section 7,
# contexts/core classes in com.example.core.{domain,application,infrastructure}, and
# apps/bootstrap/src/main/java/com/example/bootstrap/Main.java.

devbox run -- mvn -q test
# Expected: exit 0; tests/architecture/target/surefire-reports/...ArchitectureCliTest.txt:
# "Tests run: 1, Failures: 0, Errors: 0, Skipped: 0"

# Negative check — domain imports infrastructure (domain -> infra plus infra -> domain
# creates both a policy violation and a package cycle):
cat > contexts/core/src/main/java/com/example/core/domain/Evil.java <<'JAVA'
package com.example.core.domain;
import com.example.core.infrastructure.InMemoryOrderRepository;
public class Evil { InMemoryOrderRepository r; }
JAVA
devbox run -- mvn -q -pl tests/architecture -am test
# Expected: exit 1; surefire failure:
# "[FAIL:POLICY] ... com.example.core.domain.** have no dependencies on ...infrastructure.**"
# "expected: <0> but was: <5>"
rm contexts/core/src/main/java/com/example/core/domain/Evil.java

# Direct CLI equivalence (after `mvn` populated ~/.m2):
java -cp "$HOME/.m2/repository/io/github/tristankruse/archunitjava/1.0.0/archunitjava-1.0.0.jar" \
  dev.archunitjava.cli.ArchUnitJavaCli check --config archunitjava.properties --root .
# Expected on the clean tree: [PASS] lines and exit 0 (`echo $?`).
```

The CLI was separately verified to return exit `5` on a policy violation, `4` on analysis errors (for example empty selected classes), `3` on invalid configuration, and `2` on usage errors.

## Provenance

- [`archunit.net`](https://www.archunit.net/#libraries) is an independent third-party family; the site states it is "Independent open-source projects. Not affiliated with TNG ArchUnit" and is maintained by DragonSec AI (site source https://github.com/LukasNiessen/archunit.net). This file provides the requested archunit.net **ArchUnitJava** adapter.
- Coordinates `io.github.tristankruse:archunitjava:1.0.0`, MIT license, JDK 25 runtime, CLI class/exit codes, properties schema keys, and the `CliRunner`/`CliExitCode` signatures were all verified on 2026-12-30 against Maven Central artifacts and by executing the jar and a full Maven/JUnit build (green and negative cases).
- The archunit.net Java page's richer claims (layer/slice/member/module rules, baselines, metrics, the `@ArchitectureTest` engine, Gradle execution) are documented in the jar (`dev/archunitjava/junit/ArchitectureTest.class`, engine classes exist) and at https://dragonsec-ai.github.io/ArchUnitJava/ but were not exercised end-to-end here; the 1.0.0 CLI config enum exposes only `dependency` and `cycles`. Verify those features during target bootstrap.
- Mature canonical alternative: **TNG ArchUnit** `com.tngtech.archunit:archunit-junit5:1.5.1` (verified latest on Maven Central metadata; https://www.archunit.org/, https://github.com/TNG/ArchUnit), which remains the conventional JUnit-native choice if the user later prefers the canonical lineage.
