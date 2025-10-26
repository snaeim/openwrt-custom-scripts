#!/bin/sh
# Simple OpenWrt script to download and install init scripts
# Requires: wget
# Usage: just run as root

BASE_URL="https://raw.githubusercontent.com/snaeim/openwrt-custom-scripts/refs/heads/main"
TARGET_DIR="/etc/init.d"

install_init_script() {
    name="$1"
    echo "Installing $name ..."

    wget -q -O "/tmp/${name}.sh" "${BASE_URL}/${name}.sh" || {
        echo "Download failed for $name"
        return 1
    }

    # Move to /etc/init.d without extension
    mv "/tmp/${name}.sh" "${TARGET_DIR}/${name}"
    chmod +x "${TARGET_DIR}/${name}"

    # Enable and start
    /etc/init.d/"$name" enable
    /etc/init.d/"$name" start

    echo "$name installed, enabled, and started."
}

# Run the jobs
install_init_script "network_status_led"
install_init_script "internet_monitor"
