#!/bin/sh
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

vtoy_version="$(cat "$(dirname "$0")/VERSION" 2>/dev/null || echo "dev")"

VTOY_TARGET_DISK=""
VTOY_SKIP_LEGACY_GRUB=0
VTOY_FORCE_GRUB_MENU=0
VTOY_YES=0
PASS_ARGS=""

while [ $# -gt 0 ]; do
    case "$1" in
        -d|--disk)
            shift
            VTOY_TARGET_DISK="${1:-}"
            ;;
        --no-legacy-grub)
            VTOY_SKIP_LEGACY_GRUB=1
            ;;
        --force-grub-menu)
            VTOY_FORCE_GRUB_MENU=1
            ;;
        -y|--yes)
            VTOY_YES=1
            ;;
        -h|--help)
            echo "Usage: ./vtoyboot.sh [OPTIONS]"
            echo "  -d, --disk <dev>       Specify target disk (e.g. /dev/loop1, /dev/vda) for chroot/multi-disk installs"
            echo "      --no-legacy-grub   Skip Legacy BIOS GRUB MBR installation (UEFI only)"
            echo "      --force-grub-menu  Force GRUB timeout=30 and visible menu (legacy behavior)"
            echo "  -y, --yes              Non-interactive mode"
            echo "  -s                     Recover shim EFI (passed to distro hook)"
            exit 0
            ;;
        __vtoyloop__)
            ;;
        *)
            PASS_ARGS="$PASS_ARGS $1"
            ;;
    esac
    shift
done

export VTOY_TARGET_DISK VTOY_SKIP_LEGACY_GRUB VTOY_FORCE_GRUB_MENU VTOY_YES

if echo "$*" | grep -q __vtoyloop__; then
    :
else
    if readlink /proc/$$/exe | grep -q dash; then
        exec /bin/bash "$0" "$@" __vtoyloop__
    fi
fi

vtoy_get_initrdtool_type() {  
    . ./distros/initramfstool/check.sh
    . ./distros/mkinitcpio/check.sh
    . ./distros/dracut/check.sh

    if vtoy_check_initramfs_tool; then
        echo 'initramfstool'; return
    elif vtoy_check_mkinitcpio; then
        echo 'mkinitcpio'; return
    elif vtoy_check_dracut; then
        echo 'dracut'; return
    else
        echo 'unknown'; return
    fi
}

echo ''
echo '**********************************************'
echo "      vtoyboot $vtoy_version"
echo "      Based on vtoyboot by longpanda (GPLv3)"
echo "      Enhanced by VELHLKJ"
echo '**********************************************'
echo ''

if [ "$(id -u)" -ne 0 ]; then
    echo "Please run this script as root or use sudo"
    echo ""
    exit 1
fi

if ! [ -d ./distros ]; then
    echo "Please run the script in the right directory"
    echo ""
    exit 1
fi

if [ -e /dev/mapper/ventoy ] || [ -n "$VTOY_TARGET_DISK" ]; then
    :
else    
    if ls -1 /dev | grep -q '[svh]db$'; then
        echo "More than one disks found. Use --disk <dev> to specify the target disk."
        echo ""
        exit 1
    fi
fi

initrdtool=$(vtoy_get_initrdtool_type)

if ! [ -f ./distros/$initrdtool/vtoy.sh ]; then
    echo 'Current OS is not supported!'
    exit 1
fi

vtoyboot_need_proc_ibt() {
    vtTool=$1
    vtKv=$(uname -r)
    vtMajor=$(echo $vtKv | awk -F. '{print $1}')
    vtMinor=$(echo $vtKv | awk -F. '{print $2}')
    
    #ibt was supported since linux kernel 5.18
    if [ $vtMajor -lt 5 ]; then
        false; return
    elif [ $vtMajor -eq 5 ]; then
        if [ $vtMinor -lt 18 ]; then
            false; return
        fi
    fi
    
    if grep -q ' ibt=off' /proc/cmdline; then
        false; return
    fi

    #hardware CPU doesn't support IBT
    if $vtTool vtoykmod -I; then
        :
    else
        false; return
    fi
    
    #dot.CONFIG not enabled
    if grep -q ' ibt_restore$' /proc/kallsyms; then
        :
    else
        false; return
    fi
    
    true
}

#prepare vtoydump
if uname -a | grep -Eq "x86_64|amd64"; then
    vtdumpcmd=./tools/vtoydump64
    partxcmd=./tools/vtoypartx64
    vtcheckcmd=./tools/vtoycheck64
    vtoytool=./tools/vtoytool_64
elif uname -a | grep -Eq "aarch64|arm64"; then
    vtdumpcmd=./tools/vtoydumpaa64
    partxcmd=./tools/vtoypartxaa64
    vtcheckcmd=./tools/vtoycheckaa64
    vtoytool=./tools/vtoytool_aa64
else
    vtdumpcmd=./tools/vtoydump32
    partxcmd=./tools/vtoypartx32
    vtcheckcmd=./tools/vtoycheck32
    vtoytool=./tools/vtoytool_32
fi

chmod +x "$vtdumpcmd" "$partxcmd" "$vtcheckcmd" "$vtoytool"

for vsh in $(ls ./distros/$initrdtool/*.sh); do
    chmod +x $vsh
done

echo "Current system use $initrdtool as initramfs tool"
. ./distros/$initrdtool/vtoy.sh $PASS_ARGS
if [ $? -eq 0 ]; then
    sync
    echo ""
    echo "vtoyboot process successfully finished."
    echo ""
else
    echo ""
    echo "vtoyboot process failed, please check."
    echo ""
    exit 1
fi
