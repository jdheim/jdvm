#!/usr/bin/env bash
# FIXES USER VOLUME

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

set -o errexit  # ABORT ON NON-ZERO EXIT STATUS
set -o nounset  # TREAT UNSET VARIABLES AS AN ERROR AND EXIT
set -o pipefail # DON'T HIDE ERRORS WITHIN PIPES

readonly INFO="\e[1;34m>\e[0m"

main() {
  fixUserVolumePermissions "/home/${JDVM_USER}/projects"
  fixUserVolumePermissions "/home/${JDVM_USER}/.m2"
  fixUserVolumePermissions "/home/${JDVM_USER}"
}

fixUserVolumePermissions() {
  local path="${1}"
  if [[ -d "${path}" ]] && [[ "$(stat -c %u "${path}")" != "$(id -u "${JDVM_USER}")" || "$(stat -c %g "${path}")" != "$(id -g "${JDVM_USER}")" ]]; then
    echo -e "${INFO} Fix User Volume Permissions for ${path}..."
    chown --recursive "$(id -u "${JDVM_USER}"):$(id -g "${JDVM_USER}")" "${path}"
  fi
}

main
