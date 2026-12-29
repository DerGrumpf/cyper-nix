# shellcheck shell=bash

pressed=0
timer=""

stdbuf -oL evtest --grab /dev/input/wacom-pad | while read -r line; do
  case "$line" in
    *"(BTN_RIGHT), value 1"*)    # top right pressed
      pressed=$(date +%s%3N)
      ;;
    *"(BTN_RIGHT), value 0"*)    # released: hold = both, single = toggle, double = box
      if (( $(date +%s%3N) - pressed >= 500 )); then
        [[ -n $timer ]] && kill "$timer" 2>/dev/null || true
        timer=""
        wacom-switch both || true
      elif [[ -n $timer ]] && kill -0 "$timer" 2>/dev/null; then
        kill "$timer" 2>/dev/null || true
        timer=""
        wacom-switch box &
      else
        ( sleep 0.35; wacom-switch toggle ) &
        timer=$!
      fi
      ;;
    *"(BTN_LEFT), value 1"*)    wacom-switch menu & ;;   # bottom right
    *"(BTN_FORWARD), value 1"*) : ;;   # top left: placeholder
    *"(BTN_BACK), value 1"*)    : ;;   # bottom left: placeholder
  esac
done
