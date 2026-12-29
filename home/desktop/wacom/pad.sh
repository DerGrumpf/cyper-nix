# shellcheck shell=bash

pressed=0

stdbuf -oL evtest --grab /dev/input/wacom-pad | while read -r line; do
  case "$line" in
    *"(BTN_RIGHT), value 1"*)    # top right pressed
      pressed=$(date +%s%3N)
      ;;
    *"(BTN_RIGHT), value 0"*)    # released: long = both, short = toggle
      if (( $(date +%s%3N) - pressed >= 500 )); then
        wacom-switch both || true
      else
        wacom-switch toggle || true
      fi
      ;;
    *"(BTN_LEFT), value 1"*)    wacom-switch menu & ;;   # bottom right
    *"(BTN_FORWARD), value 1"*) : ;;   # top left: placeholder
    *"(BTN_BACK), value 1"*)    : ;;   # bottom left: placeholder
  esac
done
