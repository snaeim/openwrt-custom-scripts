# openwrt-custom-scripts

Small collection of OpenWrt init scripts to control router LEDs based on network and internet status.

## Installation / Usage

To install and run the bundled installer directly on an OpenWrt router (no local download), run:

```sh
wget -qO- https://raw.githubusercontent.com/snaeim/openwrt-custom-scripts/refs/heads/main/installer.sh | sh
```

This one-liner downloads and executes the `installer.sh` from the repository, which places the two scripts into `/etc/init.d/` (without a `.sh` extension), makes them executable, enables them, and starts them.

## Scripts

### `network_status_led`
Simple init script (placed in `/etc/init.d/network_status_led`) that monitors LAN and WAN link state and updates the router LEDs accordingly. Key behavior:
- Runs as an OpenWrt init service (`/etc/rc.common` style).
- Controls LAN and WAN LEDs (variables at the top of the script like `LAN_GREEN`, `WAN_GREEN`, `WAN_AMBER`).
- Watches configured LAN interfaces and the WAN interface carrier state and sets LED brightness to indicate link/no-link state.
- Configurable variables are located at the top of the script.

### `internet_monitor`
Init script (placed in `/etc/init.d/internet_monitor`) that depends on `network_status_led` and performs periodic internet reachability checks. Key behavior:
- Uses the WAN link state as a precondition and then checks external hosts to determine whether the internet is reachable.
- Updates WAN LEDs to reflect internet-up vs internet-down states (uses the same LED names as `network_status_led`).
- Interval and probe targets are configurable via variables near the top of the script (e.g. `CHECK_INTERVAL`).