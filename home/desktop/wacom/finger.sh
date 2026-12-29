# shellcheck shell=bash

notify() {
  notify-send -i "$1" -h string:x-canonical-private-synchronous:wacom-touch "Wacom" "$2" || true
}

stdbuf -oL evtest /dev/input/wacom-finger | while read -r line; do
  case "$line" in
    *"(SW_MUTE_DEVICE), value 1"*) notify "$ICON_OFF" "Gesture off" ;;
    *"(SW_MUTE_DEVICE), value 0"*) notify "$ICON_ON" "Gesture on" ;;
  esac
done
