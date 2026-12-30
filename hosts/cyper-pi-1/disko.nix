{
  disko.devices.disk = {
    usb = {
      type = "disk";
      device = "/dev/sda";
      content = {
        type = "gpt";
        partitions = {
          boot = {
            size = "512M";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [
                "umask=0077"
              ];
              extraArgs = [
                "-n"
                "NIXBOOT"
              ];
            };
          };

          swap = {
            size = "4G";
            content = {
              type = "swap";
              extraArgs = [
                "-L"
                "NIXSWAP"
              ];
            };
          };

          nix = {
            size = "13G";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/nix";
              mountOptions = [ "defaults" ];
              extraArgs = [
                "-L"
                "NIXSTORE"
              ];
            };
          };

          persist = {
            size = "100%";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/persist";
              extraArgs = [
                "-L"
                "NIXPERSIST"
              ];
            };
          };
        };
      };
    };
  };
}
