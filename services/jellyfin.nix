{ config, ... }: {
  sops.secrets."services/jellyfin" = {
    owner = config.services.jellyfin.user;
    group = config.services.jellyfin.group;
    mode = "0440";
  };

  environment.persistence."/persist".directories = [
    {
      directory = "/var/lib/jellyfin";
      user = config.services.jellyfin.user;
      group = config.services.jellyfin.group;
      mode = "0700";
    }
  ];

  services.declarative-jellyfin = {
    enable = true;
    openFirewall = true;

    libraries.Movies = {
      enabled = true;
      contentType = "homevideos";
      pathInfos = [ "/storage/fast/Videos" ];
    };

    users.admin = {
      mutable = false;
      hashedPasswordFile = config.sops.secrets."services/jellyfin".path;
      permissions.isAdministrator = true;
    };
  };
}
