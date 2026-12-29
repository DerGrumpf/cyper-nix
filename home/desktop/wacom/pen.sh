# shellcheck shell=bash

apps=("kitty")   # window classes that get these actions
declare -A held
timer=""

in_list() {
  pgrep rofi >/dev/null && return 0   # rofi menus always get clicks
  local class
  class=$(hyprctl activewindow -j | jq -r '.class // ""')
  [[ " ${apps[*]} " == *" $class "* ]]
}

copy()  { ydotool key 29:1 42:1 46:1 46:0 42:0 29:0; }   # Ctrl+Shift+C
paste() { ydotool key 29:1 42:1 47:1 47:0 42:0 29:0; }   # Ctrl+Shift+V

stdbuf -oL evtest /dev/input/wacom-pen | while read -r line; do
  case "$line" in
    *"(BTN_TOUCH), value "*)    button=tip ;;
    *"(BTN_STYLUS), value "*)   button=near ;;
    *"(BTN_STYLUS2), value 1"*)          # far: single = copy, double = paste
      in_list || continue
      if [[ -n $timer ]] && kill -0 "$timer" 2>/dev/null; then
        kill "$timer"
        timer=""
        paste
      else
        ( sleep 0.35; copy ) &
        timer=$!
      fi
      continue
      ;;
    *) continue ;;
  esac

  # tip and near button: left click and drag
  if [[ $line == *"value 1" ]]; then
    in_list || continue
    ydotool click 0x40
    held[$button]=1
  elif [[ -n ${held[$button]:-} ]]; then
    ydotool click 0x80
    unset "held[$button]"
  fi
done
