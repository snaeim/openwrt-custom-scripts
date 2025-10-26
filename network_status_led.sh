#!/bin/sh /etc/rc.common

START=99
STOP=10

USE_PROCD=1

# LAN configuration
LAN_GREEN="green:lan"
LAN_INTERFACES="lan1 lan2 lan3 lan4"

# WAN configuration
WAN_GREEN="green:wan"
WAN_AMBER="amber:wan"
WAN_INTERFACE="wan"

take_led_control() {
    local led_name="$1"
    local led_path="/sys/class/leds/${led_name}"
    local led_section=""
    local cfg sysfs

    [ -d "$led_path" ] || return 1

    config_load system 2>/dev/null
    for cfg in $(uci show system 2>/dev/null | grep "=led$" | cut -d. -f2 | cut -d= -f1); do
        sysfs=$(uci get "system.${cfg}.sysfs" 2>/dev/null)
        [ "$sysfs" = "$led_name" ] && {
            led_section="$cfg"
            break
        }
    done

    [ -n "$led_section" ] && {
        uci delete "system.${led_section}" 2>/dev/null
        uci commit system 2>/dev/null
        /etc/init.d/led restart >/dev/null 2>&1
        sleep 1
    }

    [ -w "${led_path}/trigger" ] && echo none > "${led_path}/trigger" 2>/dev/null

    return 0
}

set_led_brightness() {
    local led_name="$1"
    local brightness="$2"
    local led_path="/sys/class/leds/${led_name}"

    [ -r "${led_path}/brightness" ] && [ -w "${led_path}/brightness" ] || return 1

    local current_brightness=$(cat "${led_path}/brightness" 2>/dev/null)
    [ "$current_brightness" != "$brightness" ] && {
        echo "$brightness" > "${led_path}/brightness" 2>/dev/null
    }

    return 0
}

update_lan_led() {
    local carrier_found=0
    local iface carrier

    for iface in $LAN_INTERFACES; do
        [ -r "/sys/class/net/${iface}/carrier" ] || continue
        carrier=$(cat "/sys/class/net/${iface}/carrier" 2>/dev/null)
        [ "$carrier" = "1" ] && {
            carrier_found=1
            break
        }
    done

    set_led_brightness "$LAN_GREEN" "$carrier_found"
}

update_wan_led() {
    local wan_carrier=0

    # Check WAN link status
    if [ -r "/sys/class/net/${WAN_INTERFACE}/carrier" ]; then
        wan_carrier=$(cat "/sys/class/net/${WAN_INTERFACE}/carrier" 2>/dev/null)
    fi

    if [ "$wan_carrier" = "1" ]; then
        # WAN link is up - amber on, green off
        set_led_brightness "$WAN_GREEN" 0
        set_led_brightness "$WAN_AMBER" 1
    else
        # WAN link is down - both LEDs off
        set_led_brightness "$WAN_GREEN" 0
        set_led_brightness "$WAN_AMBER" 0
    fi
}

monitor() {
    # Initial update
    update_lan_led
    update_wan_led

    logread -f 2>/dev/null | while read -r line; do
        case "$line" in
            *netifd:*Network*device*\'lan[1-4]\'*link*)
                update_lan_led
                ;;
            *netifd:*Network*device*\'wan\'*link*)
                update_wan_led
                ;;
        esac
    done
}

start_service() {
    # Take control of LEDs
    take_led_control "$LAN_GREEN"
    take_led_control "$WAN_GREEN"
    take_led_control "$WAN_AMBER"

    procd_open_instance
    procd_set_param command /bin/sh -c ". /etc/init.d/network_status_led; monitor"
    procd_set_param respawn 60 5 0
    procd_set_param stdout 0
    procd_set_param stderr 0
    procd_close_instance
}

stop_service() {
    # Turn off all LEDs on stop
    set_led_brightness "$LAN_GREEN" 0
    set_led_brightness "$WAN_GREEN" 0
    set_led_brightness "$WAN_AMBER" 0
}