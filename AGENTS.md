# AGENTS.md

Keep this file up to date with the repository. If you discover outdated information or make changes that affect these instructions, update the relevant sections in the same change. Limit updates to maintaining information already present; do not add new sections unless explicitly requested. Keep it compact: short, concrete instructions only, without explanations that the code or scripts already give. Do not fold long lines: keep each paragraph and list item on one line.

## Project overview

The JDVM is a powerful development environment designed specifically for Java Developers working on Windows or Linux. This Virtual Machine is based on Ubuntu, providing a familiar Linux environment that integrates seamlessly with Windows through Docker Desktop (on WSL) or Linux through Docker Engine.

This project contains the configuration and tooling required to build the JDVM Docker image.

## Technology stack

| Area            | Technologies                                              |
|-----------------|-----------------------------------------------------------|
| Build           | Maven (wrapper), Java 25, Docker Buildx                   |
| Image           | Ubuntu, systemd, Bash entrypoint scripts                  |
| Static analysis | Hadolint, Maven Dependency Plugin (`analyze`), ShellCheck |
| Testing         | JUnit Jupiter, AssertJ, Testcontainers                    |
| Release         | JReleaser, GitHub Actions                                 |

## Commands

| Task                               | Command                                                                                  |
|------------------------------------|------------------------------------------------------------------------------------------|
| Build without the image            | `scripts/build.sh`                                                                       |
| Build the image                    | `scripts/build.sh --image`; `--remove-buildx-cache` also removes the Buildx cache        |
| Run one test class                 | `./mvnw -pl test/jdvm-testcontainers -Pintegration-tests -Dtest=VersionsTest test`       |
| Dependency analysis and all tests  | `scripts/verify.sh`                                                                      |
| Dependency analysis only           | `scripts/verify.sh --dependency-analyze`                                                 |
| Lint the Dockerfile                | `scripts/hadolint.sh`                                                                    |
| Lint Bash scripts                  | `scripts/shellcheck.sh` (checks only `scripts/`, not the scripts that go into the image) |
| Check for Maven dependency updates | `scripts/verify.sh -v`; `-u` then applies the updates and **commits** each one           |
| JReleaser dry-run                  | `scripts/build.sh --release`                                                             |
| Start or stop a local container    | `scripts/start.sh`, `scripts/stop.sh`                                                    |

## Gotchas

- Building the image can take 20+ minutes. Run it in the background, and only when the change affects the image.
- Tests run against the already built local image, so rebuild it with `scripts/build.sh --image` after changing anything that goes into it. Tests are skipped unless the `integration-tests` profile is active.
- Do not edit the project version in the `pom.xml` files. Set it in `jreleaser.yml`; `scripts/build.sh` copies it to them without the `-ea` suffix.
- Tool versions live in `src/jdvm-resources/src/main/resources/versions.properties`. Use the `jdvm-update` skill to update them: some are held back on purpose.
- Maven replaces `${...}` placeholders only in the image files listed as filtered in `src/jdvm-docker/pom.xml`. To use placeholders in another file, add it to both the `excludes` and the `includes` there.
- `scripts/hadolint.sh` checks the filtered Dockerfile in `target/`, so run `scripts/build.sh` first.
- `scripts/build.sh --release` needs `test/jdvm-testcontainers/target/versions.md`, which `scripts/verify.sh` generates and `scripts/build.sh` deletes. It uses the `GITHUB_TOKEN` env variable itself: never read, print, or set `GITHUB_TOKEN` yourself.

## Repository conventions

- Preserve the copyright and SPDX headers; follow existing headers for new source files.
- Pin every Maven plugin version as a property in the root `pom.xml`, with an entry in `pluginManagement`.
- Mark temporary workarounds with `@Patch` and a link to the reason.
