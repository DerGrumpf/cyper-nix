{ pkgs, primaryUser, ... }:
{
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "wacom-udev";
      destination = "/etc/udev/rules.d/70-wacom.rules";
      text = ''
        SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Wacom Intuos PT S 2 Pad", TAG+="uaccess", SYMLINK+="input/wacom-pad"
        SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Wacom Intuos PT S 2 Pen", TAG+="uaccess", SYMLINK+="input/wacom-pen"
        SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Wacom Intuos PT S 2 Finger", TAG+="uaccess", SYMLINK+="input/wacom-finger"
      '';
    })
  ];

  programs.ydotool.enable = true;
  users.users.${primaryUser}.extraGroups = [ "ydotool" ];
}
