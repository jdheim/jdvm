#!/usr/bin/env bash
# SYNCHRONIZES LOCAL TEMPLATES IF THEY ARE MISSING

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

set -o errexit  # ABORT ON NON-ZERO EXIT STATUS
set -o nounset  # TREAT UNSET VARIABLES AS AN ERROR AND EXIT
set -o pipefail # DON'T HIDE ERRORS WITHIN PIPES

main() {
  rsync -v --ignore-existing --archive "/etc/jdvm-templates/local/" "/home/${USER}/"
}

main
