#!/usr/bin/env bash
# STOPS CONTAINER

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

source "$(dirname "${BASH_SOURCE[0]}")/start.sh"

usage() {
  cat << EOF
Usage: $(basename "$0")

Stops container
EOF
  return 1
}

main() {
  readOptions "$@"
  enrichContainerData
  stop
  remove
}

stop() {
  local foundContainersToStop
  local -a containersToStop=()
  foundContainersToStop="$(docker container ls --filter "name=^jdvm" --filter "status=running" --filter "status=restarting" --format "{{.ID}}")"
  if [[ -n "${foundContainersToStop}" ]]; then
    mapfile -t containersToStop <<< "${foundContainersToStop}"
  fi
  if (( ${#containersToStop[@]} > 0 )); then
    step "Stop ${imageName}:${imageVersion}"
    run docker container stop "${containersToStop[@]}"
    sleep 0.2
  fi
}

remove() {
  local foundContainersToRemove
  local -a containersToRemove=()
  foundContainersToRemove="$(docker container ls --filter "name=^jdvm" --filter "status=exited" --format "{{.ID}}")"
  if [[ -n "${foundContainersToRemove}" ]]; then
    mapfile -t containersToRemove <<< "${foundContainersToRemove}"
  fi
  if (( ${#containersToRemove[@]} > 0 )); then
    step "Remove ${imageName}:${imageVersion}"
    run docker container rm "${containersToRemove[@]}"
  fi
}

main "$@"
