#!/usr/bin/env bash
# PROJECT FUNCTIONS

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

if [[ -n "${PROJECT_FUNCTIONS_LOADED:-}" ]]; then
  return 0
fi
declare -r PROJECT_FUNCTIONS_LOADED="true"
source "$(dirname "${BASH_SOURCE[0]}")/functions.sh"

# Project functions

## Project version without modifier, e.g. "26.12.1-ea" -> "26.12.1"
projectVersion() {
  grep -m 1 "version:" "${PROJECT_DIR}/jreleaser.yml" | awk '{print $2}' | tr -d "'\"" | sed "s/-.*//"
}

projectPomVersion() {
  xmlProperty "version" "${PROJECT_DIR}/pom.xml"
}

projectArtifactId() {
  xmlProperty "artifactId" "${PROJECT_DIR}/pom.xml"
}
