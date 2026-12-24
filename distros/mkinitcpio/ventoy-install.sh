#!/bin/bash
#************************************************************************************
# Copyright (c) 2020, longpanda <admin@ventoy.net>
# Copyright (c) 2026, VELHLKJ (vtoyboot-enhanced)
# 
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation; either version 3 of the
# License, or (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program; if not, see <http://www.gnu.org/licenses/>.
# 
#************************************************************************************

build() {
    add_binary "dd"
    add_binary "sort"
    add_binary "head"
    add_binary "find"
    add_binary "xzcat"
    add_binary "zcat"
    add_binary "basename"
    add_binary "awk"
    add_binary "grep"
    add_binary "dmsetup"
    add_binary "vtoydump"
    add_binary "vtoypartx"
    add_binary "vtoytool"

    for md in $(cat /sbin/vtoydrivers); do
        if [ -n "$md" ]; then
            if modinfo -n $md 2>/dev/null | grep -q '\.ko'; then
                add_module $md
            fi
        fi
    done

    if declare -F add_systemd_unit &>/dev/null; then
        add_file "/usr/lib/initcpio/hooks/ventoy" "/usr/bin/ventoy-hook" 755
        add_systemd_unit "ventoy-device-mapper.service"
        add_symlink "/usr/lib/systemd/system/initrd.target.wants/ventoy-device-mapper.service" "../ventoy-device-mapper.service"
    else
        add_runscript
    fi
}

help() {
  cat <<HELPEOF
This hook enables ventoy in initramfs.
HELPEOF
}
