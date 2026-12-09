#!/usr/bin/env bash
# VALIDATE ALL DOCKERFILES WITH HADOLINT

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

source "$(dirname "${BASH_SOURCE[0]}")/common/summaryRun.sh"

usage() {
  cat << EOF
Usage: $(basename "$0") [OPTION]...

Validate all Dockerfiles with Hadolint

OPTIONS:
  --gh                   Run in GitHub Actions mode
EOF
  return 1
}

main() {
  requireCommand docker
  readOptions "$@"
  hadolint
}

readOptions() {
  while (( $# > 0 )); do
    case "$1" in
      --gh) githubActionsMode ;;
      *) usage ;;
    esac
    shift
  done
}

hadolint() {
  step "Validate Dockerfiles"
  local foundDockerfiles dockerfile
  local -a dockerfiles=()
  local hadolintExitCode=0
  foundDockerfiles="$(find "${PROJECT_DIR}" -type d -name .git -prune -o -path "*/target/*" -name "Dockerfile" -type f -print | sort)"
  if [[ -n "${foundDockerfiles}" ]]; then
    mapfile -t dockerfiles <<< "${foundDockerfiles}"
  fi
  if (( ${#dockerfiles[@]} == 0 )); then
    error "Nothing to validate. Run: ./scripts/build.sh"
    return 1
  fi
  printf -- '- %s\n' "${dockerfiles[@]}"
  for dockerfile in "${dockerfiles[@]}"; do
    # Collect failures so every Dockerfile is checked, including in GitHub Actions mode
    # shellcheck disable=SC2310
    if summaryRun -q docker container run --pull always --rm -i hadolint/hadolint:latest hadolint --ignore DL3008 - < "${dockerfile}"; then
      continue
    else
      hadolintExitCode=$?
    fi
  done
  if (( hadolintExitCode == 0 )); then
    info "Hadolint passed"
  else
    error "Hadolint failed"
  fi
  return "${hadolintExitCode}"
}

main "$@"
