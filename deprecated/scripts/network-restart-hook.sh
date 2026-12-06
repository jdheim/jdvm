#!/usr/bin/env bash
# FIX FOR MISSING NETWORK AFTER VMWARE RESUME
# COPY IT TO: /etc/vmware-tools/scripts/resume-vm-default.d

#
# Copyright 2024 JDHeim.com
# SPDX-License-Identifier: Apache-2.0
#

sudo systemctl restart NetworkManager docker >/dev/null
