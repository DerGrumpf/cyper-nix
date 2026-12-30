{
  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/sda";
    content = {
      type = "gpt";
      partitions = {

        ESP = {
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
          size = "8G";
          content = {
            type = "swap";
            extraArgs = [
              "-L"
              "NIXSWAP"
            ];
          };
        };

        nix = {
          size = "80G";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/nix";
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
}
