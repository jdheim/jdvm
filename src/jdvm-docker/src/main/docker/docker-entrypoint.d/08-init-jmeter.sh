#!/usr/bin/env bash
# INITIALIZES JMETER

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

set -o errexit  # ABORT ON NON-ZERO EXIT STATUS
set -o nounset  # TREAT UNSET VARIABLES AS AN ERROR AND EXIT
set -o pipefail # DON'T HIDE ERRORS WITHIN PIPES

readonly INFO="\e[1;34m>\e[0m"

main() {
  initJMeter
}

initJMeter() {
  if [[ ! -e "/home/${USER}/.java/.userPrefs/org/apache/jmeter" && -d "/opt/java/current" && -x "/opt/jmeter/bin/jmeter" ]]; then
    echo -e "${INFO} Initialize JMeter..."
    JAVA_HOME="/opt/java/current" /opt/jmeter/bin/jmeter -n --version -j /dev/null
  fi
}

main
