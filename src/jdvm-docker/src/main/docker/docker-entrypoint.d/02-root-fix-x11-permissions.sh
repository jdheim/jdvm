#!/usr/bin/env bash
# FIXES X11 PERMISSIONS

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

set -o errexit  # ABORT ON NON-ZERO EXIT STATUS
set -o nounset  # TREAT UNSET VARIABLES AS AN ERROR AND EXIT
set -o pipefail # DON'T HIDE ERRORS WITHIN PIPES

main() {
  ( find -H /tmp/.X11-unix -maxdepth 1 -type s ! -perm -o=w -exec chmod -v o+w {} + 2>/dev/null ) || true
}

main
