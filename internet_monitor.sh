#!/bin/sh /etc/rc.common

START=99
STOP=10

USE_PROCD=1
DEPENDS="network_status_led"

# WAN configuration
WAN_GREEN="green:wan"
WAN_AMBER="amber:wan"
WAN_INTERFACE="wan"

# Internet check configuration
CHECK_INTERVAL=10
CHECK_HOSTS="8.8.8.8 1.1.1.1 9.9.9.9"
PING_TIMEOUT=2
PING_COUNT=1

set_led_brightness() {
    local led_name="$1"
    local brightness="$2"
    local led_path="/sys/class/leds/${led_name}/brightness"
    local current_brightness

    [ -w "$led_path" ] || return 1

    current_brightness=$(cat "$led_path" 2>/dev/null)
    [ "$current_brightness" != "$brightness" ] && {
        echo "$brightness" > "$led_path" 2>/dev/null
    }

    return 0
}

internet_monitor() {
    local wan_carrier_path="/sys/class/net/${WAN_INTERFACE}/carrier"
    local wan_carrier has_internet host

    while true; do
        sleep $CHECK_INTERVAL

        # Check WAN link
        wan_carrier=0
        [ -r "$wan_carrier_path" ] && wan_carrier=$(cat "$wan_carrier_path" 2>/dev/null)
        [ "$wan_carrier" != "1" ] && continue

        # Check internet connectivity
        has_internet=0
        for host in $CHECK_HOSTS; do
            ping -c $PING_COUNT -W $PING_TIMEOUT "$host" >/dev/null 2>&1 && {
                has_internet=1
                break
            }
        done

        # Update LEDs based on internet status
        if [ "$has_internet" = "1" ]; then
            set_led_brightness "$WAN_GREEN" 1
            set_led_brightness "$WAN_AMBER" 0
        else
            set_led_brightness "$WAN_GREEN" 0
            set_led_brightness "$WAN_AMBER" 1
        fi
    done
}

start_service() {
    procd_open_instance
    procd_set_param command /bin/sh -c ". /etc/init.d/internet_monitor; internet_monitor"
    procd_set_param respawn 60 5 0
    procd_set_param stdout 0
    procd_set_param stderr 0
    procd_close_instance
}

stop_service() {
    local wan_carrier_path="/sys/class/net/${WAN_INTERFACE}/carrier"
    local wan_carrier=0

    # Check if WAN interface has carrier
    [ -r "$wan_carrier_path" ] && wan_carrier=$(cat "$wan_carrier_path" 2>/dev/null)

    if [ "$wan_carrier" = "1" ]; then
        # Has link - amber on, green off (back to link-only state)
        set_led_brightness "$WAN_GREEN" 0
        set_led_brightness "$WAN_AMBER" 1
    else
        # No link - both LEDs off
        set_led_brightness "$WAN_GREEN" 0
        set_led_brightness "$WAN_AMBER" 0
    fi
}