#!/usr/bin/env bash
# RUNS INIT SCRIPTS IN /DOCKER-ENTRYPOINT.D/ AND THEN STARTS SYSTEMD

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

set -o errexit  # ABORT ON NON-ZERO EXIT STATUS
set -o nounset  # TREAT UNSET VARIABLES AS AN ERROR AND EXIT
set -o pipefail # DON'T HIDE ERRORS WITHIN PIPES

readonly DOCKER_ENTRYPOINT_DIR="/docker-entrypoint.d"

readonly STEP="[\e[1;96mSTEP\e[0m]"
readonly LINE="\e[1;96m-----\e[0m"
readonly INFO="[\e[1;34mINFO\e[0m]"
readonly ERROR="[\e[1;31mERROR\e[0m]"
readonly SUCCESS="[\e[1;32mSUCCESS\e[0m]"

main() {
  init
  startSystemd
}

step() {
    local message="${1}"
    echo -e "${STEP} ${LINE} ${message} ${LINE}"
}

init() {
  step "Start initialization"
  if [[ -d "${DOCKER_ENTRYPOINT_DIR}" ]]; then
    for file in "${DOCKER_ENTRYPOINT_DIR}/"*.sh; do
      [[ "$(basename "${file}")" == "$(basename "${0}")" ]] && continue
      if [[ -x "${file}" ]]; then
        echo -e "${INFO} Running ${file}"
        if [[ "${file}" == *-root-* ]]; then
          if [[ "${EUID}" -eq 0 ]]; then
            "${file}"
          else
            sudo -E "${file}"
          fi
        elif [[ "${file}" == *-docker-env-* ]]; then
          sudo -E -u "${JDVM_USER}" bash "${file}"
        else
          sudo -u "${JDVM_USER}" bash "${file}"
        fi
      else
        echo -e "${ERROR} ${file} is not executable"
        exit 1
      fi
    done
    echo -e "${SUCCESS} Initialization complete"
  fi
}

startSystemd() {
  step "Start systemd"
  echo -e "${INFO} Executing systemd"
  (
    until ! journalctl 2>&1 | grep -q "No journal files were found"; do
      sleep 0.5
    done
    sleep 0.5
    journalctl --follow --no-tail
  ) &
  echo -e "${SUCCESS} Happy coding! ;)"
  exec /usr/lib/systemd/systemd
}

main
