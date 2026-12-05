#!/usr/bin/env bash
# SETUP SSH SERVER

#
# © 2024-2026 JDHeim.com
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

set -o errexit  # ABORT ON NON-ZERO EXIT STATUS
set -o nounset  # TREAT UNSET VARIABLES AS AN ERROR AND EXIT
set -o pipefail # DON'T HIDE ERRORS WITHIN PIPES

readonly INFO="\e[1;34m>\e[0m"

# SSH Server is opt-in: it is started only when the container is created with: --env SSH_SERVER=true
main() {
  # The entrypoint may be re-run by a non-root user (e.g. in tests), but systemctl and host key setup require root
  if [[ "${EUID}" -ne 0 ]]; then
    exec sudo JDVM_USER="${JDVM_USER}" SSH_SERVER="${SSH_SERVER:-false}" "${BASH_SOURCE[0]}"
  fi
  if [[ "${SSH_SERVER:-false}" != true ]]; then
    systemctl disable --quiet ssh.service
    return
  fi
  echo -e "${INFO} Enable SSH Server..."
  setupHostKey
  setupAuthorizedKeys
  systemctl enable --quiet ssh.service
}

# Host key lives in the user home volume, so clients don't see a changed host identity after the container is re-created
setupHostKey() {
  local configDir="/home/${JDVM_USER}/.config"
  local hostKeysDir="${configDir}/jdvm/ssh-host-keys"
  local key="${hostKeysDir}/ssh_host_ed25519_key"
  for dir in "${configDir}" "${configDir}/jdvm"; do
    if [[ ! -e "${dir}" ]]; then
      mkdir -v "${dir}"
      chown "${JDVM_USER}:${JDVM_USER}" "${dir}"
    fi
  done
  if [[ ! -e "${hostKeysDir}" ]]; then
    mkdir -v "${hostKeysDir}"
  fi
  chown root:root "${hostKeysDir}"
  chmod 700 "${hostKeysDir}"
  if [[ ! -f "${key}" ]]; then
    echo -e "${INFO} Generate SSH host key: ed25519..."
    rm -f "${key}.pub"
    ssh-keygen -q -t ed25519 -N "" -C "root@$(hostname)" -f "${key}"
  fi
  chown root:root "${key}" "${key}.pub"
  chmod 600 "${key}"
  chmod 644 "${key}.pub"
}

setupAuthorizedKeys() {
  local sshDir="/home/${JDVM_USER}/.ssh"
  if [[ ! -e "${sshDir}/authorized_keys" ]]; then
    echo -e "${INFO} Setup SSH authorized_keys..."
    install -d -m 700 -o "${JDVM_USER}" -g "${JDVM_USER}" "${sshDir}"
    install -m 600 -o "${JDVM_USER}" -g "${JDVM_USER}" /dev/null "${sshDir}/authorized_keys"
  fi
}

main
