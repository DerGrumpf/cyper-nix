{ pkgs, ... }:
{
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "wacom-pad-udev";
      destination = "/etc/udev/rules.d/70-wacom-pad.rules";
      text = ''
        SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Wacom Intuos PT S 2 Pad", TAG+="uaccess", SYMLINK+="input/wacom-pad"
      '';
    })
  ];
}
