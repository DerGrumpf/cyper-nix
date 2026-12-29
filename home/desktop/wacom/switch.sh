# shellcheck shell=bash
# usage: wacom-switch toggle | both | menu    (ICON is set in wacom.nix)

pinned() { hyprctl repl 'wacom_monitor'; }

label() {
  case "$1" in
    HDMI-A-2) echo "Side monitor" ;;
    DP-1)     echo "Main monitor" ;;
    *)        echo "Both monitors" ;;
  esac
}

pin() {
  local w h
  read -r w h < <(hyprctl monitors -j | jq -r --arg o "$1" '
    if $o == "" then
      "\(map(.x + .width / .scale) | max | floor) \(map(.y + .height / .scale) | max | floor)"
    else
      .[] | select(.name == $o) | "\(.width / .scale | floor) \(.height / .scale | floor)"
    end')
  hyprctl eval "hl.config({ input = { tablet = { output = \"$1\", region_position = { 0, 0 }, region_size = { $w, $h } } } })"
  hyprctl eval "wacom_monitor = \"$1\""
}

notify() {
  notify-send -i "$ICON" -h string:x-canonical-private-synchronous:wacom "$1" "$2" || true
}

case "${1:-}" in
  box)
    area=$(slurp -f '%x %y %w %h' </dev/null) || exit 0
    read -r x y w h <<<"$area"
    hyprctl eval "hl.config({ input = { tablet = { output = \"\", region_position = { $x, $y }, region_size = { $w, $h } } } })"
    notify "Wacom" "Box: ${w}x${h}"
    ;;
  both)
    pin ""
    notify "Wacom" "Both monitors"
    ;;
  toggle)
    if [[ $(pinned) == "HDMI-A-2" ]]; then
      monitor="DP-1" x=2880
    else
      monitor="HDMI-A-2" x=960
    fi
    pin "$monitor"
    hyprctl eval "hl.dispatch(hl.dsp.cursor.move({ x = $x, y = 540 }))"
    notify "Wacom" "$(label "$monitor")"
    ;;
    menu)
clients=$(hyprctl clients -j | jq '[.[] | select(.mapped)]')
    index=$(jq -r '.[] | "\(.class)  \(.title)\u0000icon\u001f\(.class)"' <<<"$clients" |
      rofi -dmenu -i -show-icons -format i -p window -theme "$HOME/.config/rofi/custom.rasi") || exit 0

    address=$(jq -r --argjson i "$index" '.[$i].address' <<<"$clients")
    app=$(jq -r --argjson i "$index" '.[$i].class' <<<"$clients")
    id=$(jq -r --argjson i "$index" '.[$i].monitor' <<<"$clients")
    monitor=$(hyprctl monitors -j | jq -r --argjson id "$id" '.[] | select(.id == $id) | .name')

    current=$(pinned)
    # pin first, so the pen cannot pull focus back
    if [[ $current == @(HDMI-A-2|DP-1) && $monitor == @(HDMI-A-2|DP-1) && $monitor != "$current" ]]; then
      pin "$monitor"
      current=$monitor
    fi

    sleep 0.1
    hyprctl eval "hl.dispatch(hl.dsp.focus({ window = \"address:$address\" }))"
    notify "Switched to $app" "Pad: $(label "$current")"
    ;;
esac
