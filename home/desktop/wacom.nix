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
in
{
  systemd.user.services.wacom-pad = {
    Unit = {
      Description = "Wacom pad buttons";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe wacom-pad;
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
