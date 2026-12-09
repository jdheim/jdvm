#!/usr/bin/env bash
# VERIFY PROJECT

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

source "$(dirname "${BASH_SOURCE[0]}")/common/projectFunctions.sh"
source "$(dirname "${BASH_SOURCE[0]}")/common/summaryRun.sh"

declare -r MAVEN_VERSION_IGNORE="(?i).*-(M|alpha|beta|rc)[-.]?[0-9]+"
declare -r DEPENDENCY_UPDATES_FILE="dependency-updates.txt"
declare -r DEPENDENCY_UPDATES_PATH="target/${DEPENDENCY_UPDATES_FILE}"

usage() {
  cat << EOF
Usage: $(basename "$0") [OPTION]...

Verify Project

OPTIONS:
  --da, --dependency-analyze    Dependency Analyze
  -v                            Version check
  -u                            Version update
EOF
  return 1
}

main() {
  readOptions "$@"
  verify
}

readOptions() {
  while (( $# > 0 )); do
    case "${1}" in
      --da|--dependency-analyze) dependencyAnalyze "$@" ;;
      -v) versionCheck "$@" ;;
      -u) versionUpdate "$@" ;;
      -h|--help) usage ;;
      *) remainingOptions+=("${1}") ;;
    esac
    shift
  done
}

dependencyAnalyze() {
  step "Dependency Analyze"
  shift
  summaryRun --start "^[[]ERROR[]]" --end "^[[]ERROR[]] Re-run Maven" mvnw -ntp dependency:analyze -DfailOnWarning "$@"
  exit "$?"
}

versionCheck() {
  step "Version Check"
  shift
  run mvnw -ntp versions:display-property-updates \
    -pl . \
    -Dversions.outputFile="${DEPENDENCY_UPDATES_PATH}" \
    -Dversions.overwriteOutput=true \
    -Dmaven.version.ignore="${MAVEN_VERSION_IGNORE}" "$@"
  exit $?
}

versionUpdate() {
  step "Version Update"
  shift
  local dependencyUpdatesFiles dependencyUpdates isUpdated dependencyUpdatesFile moduleDir modulePath property oldVersion newVersion message
  dependencyUpdatesFiles="$(find "${PROJECT_DIR}" -type f -name "${DEPENDENCY_UPDATES_FILE}" -print)"
  if [[ -z "${dependencyUpdatesFiles}" ]]; then
    error "The \"${DEPENDENCY_UPDATES_FILE}\" file does not exist. Run: ./scripts/verify.sh -v"
    return 1
  fi
  while IFS= read -r dependencyUpdatesFile; do
    dependencyUpdates="$(awk '/version property updates are available/ { found=1 }
                                      found && /->/ {
                                        gsub(/^\$\{|\}$/, "", $1)
                                        print $1, $(NF-2), $NF
                                      }
                                      ' "${dependencyUpdatesFile}")"
    modulePath="${dependencyUpdatesFile%/"${DEPENDENCY_UPDATES_PATH}"}"
    moduleDir="${modulePath}"
    if [[ "${moduleDir}" == "${PROJECT_DIR}" ]]; then
      moduleDir="."
    else
      moduleDir="${modulePath#"${PROJECT_DIR}/"}"
    fi
    if [[ -n "${dependencyUpdates}" ]]; then
      while read -r property oldVersion newVersion; do
        isUpdated="true"
        message="Update ${property%.version} from ${oldVersion} to ${newVersion}"
        step "${message}"

        set +e
        mvnw versions:set-property \
          -pl "${moduleDir}" \
          -Dproperty="${property}" \
          -DnewVersion="${newVersion}" \
          -DgenerateBackupPoms=false
        local exitCode=$?
        set -e
        if (( exitCode == 0 )); then
          sed -i "\|^[[:space:]]*\${${property}}[[:space:]].*->[[:space:]]|d" "${dependencyUpdatesFile}"
          info "Committing changes..."
          git -C "${PROJECT_DIR}" add "${modulePath}/pom.xml"
          git -C "${PROJECT_DIR}" commit --only -m "deps: ${message}" -- "${modulePath}/pom.xml"
        else
          return 1
        fi
      done <<< "${dependencyUpdates}"
    fi
    rm "${dependencyUpdatesFile}"
  done <<< "${dependencyUpdatesFiles}"
  if ! "${isUpdated:-false}"; then
    warn "Nothing to update"
  fi
  exit $?
}

verify() {
  step "Dependency Analyze"
  run mvnw -ntp dependency:analyze -DfailOnWarning
  step "Integration Tests"
  run mvnw -ntp clean install \
    -pl test/jdvm-testcontainers \
    -Pintegration-tests,prepare-release \
    "${remainingOptions[@]}"
}

main "$@"
