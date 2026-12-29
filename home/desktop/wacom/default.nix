{ pkgs, lib, ... }:
let
  wacom-switch = pkgs.writeShellApplication {
    name = "wacom-switch";
    runtimeInputs = with pkgs; [
      coreutils
      jq
      libnotify
      slurp
    ];
    runtimeEnv.ICON = "${./monitor.png}"; # keep your current icon path
    text = builtins.readFile ./switch.sh;
  };

  wacom-pad = pkgs.writeShellApplication {
    name = "wacom-pad";
    runtimeInputs = [
      pkgs.evtest
      pkgs.coreutils
      wacom-switch
    ];
    text = builtins.readFile ./pad.sh;
  };

  wacom-pen = pkgs.writeShellApplication {
    name = "wacom-pen";
    runtimeInputs = with pkgs; [
      evtest
      coreutils
      jq
      ydotool
      procps
    ];
    text = builtins.readFile ./pen.sh;
  };

  wacom-finger = pkgs.writeShellApplication {
    name = "wacom-finger";
    runtimeInputs = with pkgs; [
      evtest
      coreutils
      libnotify
    ];
    runtimeEnv = {
      ICON_ON = "${./touch-on.png}";
      ICON_OFF = "${./touch-off.png}";
    };
    text = builtins.readFile ./finger.sh;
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
  home.packages = [ wacom-switch ];

  systemd.user.services = {
    wacom-pad = mkService "Wacom pad buttons" wacom-pad;
    wacom-pen = mkService "Wacom pen clicks" wacom-pen;
    wacom-finger = mkService "Wacom finger switch" wacom-finger;
  };
}
