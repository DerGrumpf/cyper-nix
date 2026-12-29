{ pkgs, lib, ... }:
let
  wacom-pad = pkgs.writeShellApplication {
    name = "wacom-pad";
    runtimeInputs = [
      pkgs.evtest
      pkgs.coreutils
    ];
    text = ''
      outputs=("" "HDMI-A-2" "DP-1")   # both, left, right
      i=0

      stdbuf -oL evtest --grab /dev/input/wacom-pad | while read -r line; do
        case "$line" in
          *"(BTN_RIGHT), value 1"*)    # top right: switch monitor
            i=$(( (i + 1) % ''${#outputs[@]} ))
            hyprctl eval "hl.config({ input = { tablet = { output = \"''${outputs[$i]}\" } } })"
            ;;
          *"(BTN_LEFT), value 1"*)    : ;;   # bottom right: placeholder
          *"(BTN_FORWARD), value 1"*) : ;;   # top left: placeholder
          *"(BTN_BACK), value 1"*)    : ;;   # bottom left: placeholder
        esac
      done
    '';
  };

  wacom-pen = pkgs.writeShellApplication {
    name = "wacom-pen";
    runtimeInputs = [
      pkgs.evtest
      pkgs.coreutils
      pkgs.jq
      pkgs.ydotool
    ];
    text = ''
      apps=("kitty")   # window classes that need mouse clicks
      declare -A held

      stdbuf -oL evtest /dev/input/wacom-pen | while read -r line; do
        case "$line" in
          *"(BTN_TOUCH), value "*)   btn=0 ;;   # tip: left
          *"(BTN_STYLUS), value "*)  btn=1 ;;   # near tip: right
          *"(BTN_STYLUS2), value "*) btn=2 ;;   # far from tip: middle
          *) continue ;;
        esac

        if [[ $line == *"value 1" ]]; then
          class=$(hyprctl activewindow -j | jq -r '.class // ""')
          [[ " ''${apps[*]} " == *" $class "* ]] || continue
          ydotool click "0x4$btn"      # press
          held[$btn]=1
        elif [[ -n ''${held[$btn]:-} ]]; then
          ydotool click "0x8$btn"      # release
          unset "held[$btn]"
        fi
      done
    '';
  };

  mkService = description: package: {
    Unit = {
      Description = description;
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe package;
      Environment = [ "YDOTOOL_SOCKET=/run/ydotoold/socket" ];
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
in
{
  systemd.user.services = {
    wacom-pad = mkService "Wacom pad buttons" wacom-pad;
    wacom-pen = mkService "Wacom pen clicks" wacom-pen;
  };
}
