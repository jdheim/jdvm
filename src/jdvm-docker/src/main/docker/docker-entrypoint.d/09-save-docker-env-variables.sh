#!/usr/bin/env bash
# SAVES DOCKER ENV VARIABLES TO A FILE

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

set -o errexit  # ABORT ON NON-ZERO EXIT STATUS
set -o nounset  # TREAT UNSET VARIABLES AS AN ERROR AND EXIT
set -o pipefail # DON'T HIDE ERRORS WITHIN PIPES

main() {
  if [[ ! -e "/etc/jdvm-templates/base/docker-env" ]]; then
    printenv | grep -Ev "^(HOME|LANG|LOGNAME|LS_COLORS|MAIL|PATH|PWD|SHELL|SHLVL|TERM|USER|_)=" | grep -v "^SUDO_" | sed "s/^/export /" \
      | sudo tee "/etc/jdvm-templates/base/docker-env"
  fi
}

main
