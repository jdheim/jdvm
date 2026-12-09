#!/usr/bin/env bash
# BUILD PROJECT

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

source "$(dirname "${BASH_SOURCE[0]}")/common/projectFunctions.sh"

declare -r CURRENT_VERSIONS="${PROJECT_DIR}/test/jdvm-testcontainers/target/versions.md"
declare -r CHANGELOG_TEMPLATE="${PROJECT_DIR}/test/jdvm-testcontainers/target/changelog.tpl"

usage() {
  cat << EOF
Usage: $(basename "$0") [OPTION]...

Build Project

OPTIONS:
  -d, --release                 Run JReleaser release in dry-run mode
  -i, --image                   Build image and remove unused images
  -r, --remove-buildx-cache     Remove buildx cache
EOF
  return 1
}

main() {
  readOptions "$@"
  build
  forceRemoveBuildxCache
}

readOptions() {
  while (( $# > 0 )); do
    case "${1}" in
      -i|--image) profiles+="build-image," ;;
      -r|--remove-buildx-cache) profiles+="remove-buildx-cache," ;;
      -d|--release) jreleaserReleaseDryRun ;;
      -h|--help) usage ;;
      *) remainingOptions+=("${1}") ;;
    esac
    shift
  done
  if [[ -n "${profiles-}" ]]; then
    remainingOptions=("-P${profiles%,}" "${remainingOptions[@]}")
    if [[ "${profiles}" == *"remove-buildx-cache"* && "${profiles}" != *"build-image"* ]]; then
      isForceRemoveBuildxCache="true"
    fi
  fi
}

build() {
  updateVersion
  step "Build Project"
  run mvnw -ntp clean install "${remainingOptions[@]}"
}

updateVersion() {
  local oldVersion newVersion
  oldVersion="$(projectPomVersion)"
  newVersion="$(projectVersion)"
  if [[ "${oldVersion}" != "${newVersion}" ]]; then
    step "Update version: ${oldVersion} -> ${newVersion}"
    run mvnw -ntp -q versions:set -DnewVersion="${newVersion}" -DprocessAllModules -DgenerateBackupPoms=false
  fi
}

forceRemoveBuildxCache() {
  if [[ "${isForceRemoveBuildxCache:-false}" == "true" ]] && docker volume ls -q | grep -q "jdvm"; then
    local volumeName
    volumeName="$(docker volume ls -q | grep "jdvm")"
    step "Remove ${volumeName} volume"
    run docker volume rm "${volumeName}"
    run docker buildx prune --all --force
  fi
}

validateJReleaserGitHubToken() {
  if [[ -z "${GITHUB_TOKEN-}" ]]; then
    error "The GITHUB_TOKEN env variable is not set"
    return 1
  fi
}

jreleaserReleaseDryRun() {
  step "JReleaser: Dry-run Release"
  if [[ ! -f "${CURRENT_VERSIONS}" ]]; then
    error "The \"${CURRENT_VERSIONS}\" file does not exist. Run VersionsTest#versionsOutput to generate it"
    return 1
  fi
  validateJReleaserGitHubToken
  printf "## Changelog\n\n{{changelogChanges}}{{changelogContributors}}%s" "$(<"${CURRENT_VERSIONS}")" > "${CHANGELOG_TEMPLATE}"
  export "JRELEASER_GITHUB_TOKEN=${GITHUB_TOKEN-}"
  run jreleaser release --dry-run --basedir="${PROJECT_DIR}" --config-file="${PROJECT_DIR}/jreleaser.yml" --output-directory="${PROJECT_DIR}/target"
  exit $?
}

main "$@"
