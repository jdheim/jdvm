#!/usr/bin/env bash
# STARTS CONTAINER

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

source "$(dirname "${BASH_SOURCE[0]}")/common/projectFunctions.sh"

usage() {
  cat << EOF
Usage: $(basename "$0")

Starts container
EOF
  return 1
}

main() {
  readOptions "$@"
  enrichContainerData
  start
}

readOptions() {
  while (( $# > 0 )); do
    case "${1}" in
      *) usage ;;
    esac
    shift
  done
}

enrichContainerData() {
  imageNamespace="$(grep "image.namespace" "${PROJECT_DIR}/src/jdvm-resources/src/main/resources/buildx.properties" | sed "s/.*=//" )"
  imageName="$(projectArtifactId)"
  imageVersion="$(projectVersion)"
  containerName="${imageName}"
}

start() {
  step "Start ${imageName}:${imageVersion}"
  local x11Socket
  x11Socket="$(getX11Socket)"
  run docker container run --privileged -d \
    --name "${containerName}" \
    --hostname "${containerName}" \
    --mount type=bind,source="${PROJECT_DIR}/src/jdvm-docker/src/main/docker/docker-entrypoint.d",target=/docker-entrypoint.d \
    --mount type=bind,source="${x11Socket}",target=/tmp/.X11-unix \
    --env DISPLAY="${DISPLAY}" \
    --env HEADLESS="true" \
    --ipc host \
    --shm-size 2g \
    "${imageNamespace}/${imageName}:${imageVersion}"
}

getX11Socket() {
  if [[ -L "/tmp/.X11-unix" ]]; then
    readlink "/tmp/.X11-unix"
  else
    printf '%s\n' "/tmp/.X11-unix"
  fi
}

# The file is not executed, but sourced in another script
[[ "${BASH_SOURCE[0]}" != "${0}" ]] && return 0

main "$@"
