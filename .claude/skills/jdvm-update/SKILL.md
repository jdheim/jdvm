---
name: jdvm-update
description: Upgrade JDVM to a new release version - bump dependency versions in versions.properties (LTS/stable only, with compatibility rules), build the image, run verify.sh, and get a skeptical review. Use when asked to "upgrade/update jdvm to X", "bump dependencies", or "update versions.properties".
license: Apache-2.0
---

# JDVM update

Upgrade the JDVM image to a new release and update its dependencies.

## 1. Project version

- The release version lives in `jreleaser.yml` (`project.version`, e.g. `26.12.1-ea`). If it is not already set to the target, set it there.
- Do NOT edit the poms by hand: `./scripts/build.sh` runs `versions:set` from `jreleaser.yml` automatically.

## 2. Find the latest versions

All versions live in `src/jdvm-resources/src/main/resources/versions.properties`. See how each one is used in `src/jdvm-docker/src/main/docker/Dockerfile` (download URL, `sdk install`, `npm install`, PPA deb name). Check each one against its primary source and put temporary files in the scratchpad:

| Source | How to check |
|---|---|
| GitHub release assets (gitstatus, kitty, upx, toolfetch, git-crypt, git-filter-repo, git-lfs, gh, async-profiler, bun, nvm, uv, docker-scout, dive, grype, hadolint, syft, krew, k3d, k9s, wasmtime, vhs, helm) | `gh api repos/<owner>/<repo>/releases/latest --jq .tag_name`. For wasmtime, list `releases?per_page=15`, because "latest" can point at an older patch line. |
| SDKMAN (Temurin JDK, jbang, jmeter, jreleaser, gradle, maven, springboot) | `curl -s https://api.sdkman.io/2/candidates/java/linuxx64/versions/list?installed= \| grep tem` and `.../candidates/<c>/linuxx64/versions/list?installed=` |
| Node | `curl -s https://nodejs.org/dist/index.json \| jq '[.[]\|select(.lts!=false)][0]'`. This also gives the bundled `npm`. |
| npm packages (npq, pnpm, gulp-cli, `@yarnpkg/cli-dist` for yarn) | `curl -s https://registry.npmjs.org/<pkg>/latest \| jq -r .version,.engines` |
| Go | `curl -s 'https://go.dev/dl/?mode=json' \| jq -r '.[].version'` |
| Rust | `curl -s https://static.rust-lang.org/dist/channel-rust-stable.toml \| grep -A2 '^\[pkg.rust\]'`. For `rustup.version`: `curl -s https://static.rust-lang.org/rustup/release-stable.toml`. Update `rustup.sha256` with `curl -sL https://static.rust-lang.org/rustup/archive/<rustup.version>/x86_64-unknown-linux-gnu/rustup-init \| sha256sum`. |
| Zig | `curl -s https://ziglang.org/download/index.json \| jq -r 'keys[]'` |
| kubectl | `curl -s https://update.k3s.io/v1-release/channels \| jq '.data[]\|select(.id=="stable")'`. See the rules below. |
| Kafka | `https://downloads.apache.org/kafka/` |
| Firefox | `https://ftp.mozilla.org/pub/firefox/releases/` for the newest patch of the Betterfox major. See the rules below. |
| Terraform | GitHub `hashicorp/terraform` |
| Valgrind | `https://sourceware.org/pub/valgrind/`. Update `valgrind.sha1` too. |
| Docker / containerd debs | `https://download.docker.com/linux/ubuntu/dists/<codename>/pool/stable/amd64/` |
| git PPA | `https://ppa.launchpadcontent.net/git-core/ppa/ubuntu/pool/main/g/git/` (`ubuntu<ubuntu.version>` builds) |
| Ansible PPA | `https://ppa.launchpadcontent.net/ansible/ansible/ubuntu/pool/main/a/ansible{,-core}/` (`<codename>`) |
| Mesa / libdrm (kisak) | `https://ppa.launchpadcontent.net/kisak/kisak-mesa/ubuntu/pool/main/{m/mesa,libd/libdrm}/` (`~r` for resolute) |

Before building, confirm that every bumped download URL returns 200 (`curl -sIL -o /dev/null -w '%{http_code}' <url>`).

## 3. Compatibility rules (owner's review remarks: mandatory)

1. **LTS/stable only, never EA / RC / alpha / beta / snapshot.**
2. **Firefox must match the Betterfox version.** The major version comes from the `version: N` header in `src/jdvm-docker/src/main/docker/etc/jdvm-config/betterfox-user.js` and from the upstream `yokoffing/Betterfox` releases. Use the newest Firefox `N.x`, even if Mozilla's current release is newer.
3. **npm must match what Node supports.** Use the npm bundled with the Node LTS (Node 26 → npm 11), not npm's `latest`.
4. **kubectl must match a stable k3s image.** Use the k3s `stable` channel version, and check that the image `rancher/k3s:v<kubectl.version>-k3s1` exists on Docker Hub. Do not take `dl.k8s.io/release/stable.txt` if k3s only has an RC for that version. `JDVMTest.testK3dCluster` creates the cluster with this image and asserts the server version.
5. **gitstatus stays at 1.5.4.** v1.5.5 is a source-only tag without `gitstatusd-linux-x86_64` (404).
6. Check related tools against each other: helm and k9s against the k8s minor, pnpm/yarn/npq `engines` against Node/npm, and gradle/spring-boot against the JDK LTS.
7. `yarn@latest` in the Dockerfile is intentional: it is Yarn Classic, used only to bootstrap `yarn set version`.
8. When adding a new tool, touch `NOTICE` only if the tool's license is not already listed there. The license lists name license kinds with one example each, not every tool.
9. **git-crypt comes from the `narrowin/git-crypt` fork** (marked `@Patch` in the Dockerfile), because upstream `AGWA/git-crypt` is not actively maintained and the fork carries extra upstream PRs. Check the fork's latest release (tag `v<version>`, e.g. `v0.8.0-narrowin.2`, asset `git-crypt-linux-amd64`) and store the version without the `v`. Also check `AGWA/git-crypt`: once upstream publishes a release newer than 0.8.0, tell the user so they can decide whether to switch back and remove the `@Patch`.

Before saying "updated", grep the repo (excluding `target/` and `.git/`) for hardcoded old version strings.

## 4. Build and verify

- Build: `./scripts/build.sh -i`. It takes 20+ minutes, so run it in the background and send the log to the scratchpad. On failure, grep the log for `ERROR [0-9]{3}` (a download 404) or the last `#N <time>` step lines before the error.
- Test: `./scripts/verify.sh` (dependency analyze plus integration tests, about 3 minutes). All tests must pass.
- If the user says "don't rebuild", run only `./scripts/verify.sh` against the existing image.
- Never commit unless asked. The user may amend commits while you work, so re-check `git status` and `git log` before reporting.

## 5. Skeptical review

Once the build and tests pass, run one read-only skeptical review agent (`general-purpose`). Give it:

- The diff of `versions.properties`.
- Every rule from section 3, as hard constraints to mark PASS or FAIL.
- Instructions to verify each bump and spot-check the "already latest" claims against primary sources, including asset URLs and checksums.
- The constraints: no builds, no tests, no file changes.

Relay its findings to the user and ask before applying fixes.

## 6. Report

Report to the user:

- A table of the changed versions (old → new).
- The versions deliberately held back, and why.
- The build and test results, including the test counts.
