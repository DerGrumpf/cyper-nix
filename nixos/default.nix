{
  pkgs,
  inputs,
  lib,
  config,
  primaryUser,
  isServer,
  ...
}:
{
  imports = [
    ./locale.nix
    ./wireguard.nix
    ./ssh.nix
    ./impermanence.nix
  ]
  ++ lib.optionals (!isServer) [
    ./virt.nix
    ./regreet.nix
    ./plymouth.nix
    ./audio.nix
    ./catppuccin.nix
    ./helium
  ];

  sops = {
    defaultSopsFile = ../secrets/system.yaml;
    defaultSopsFormat = "yaml";
    age.keyFile = "/persist/secrets/age-key.txt";

    secrets = {
      "nix/cache_priv_key" = {
        mode = "0400";
      };
      "nix/cachix_auth_token" = { };
      "system/${primaryUser}" = {
        neededForUsers = true;
      };
    };
  };

  nix = {
    settings = {
      trusted-users = [
        "root"
        primaryUser
      ];
      experimental-features = [
        "nix-command"
        "flakes"
        "auto-allocate-uids"
        "cgroups"
      ];
      extra-system-features = [ "uid-range" ];
      max-jobs = "auto";
      cores = 0;
      http-connections = 4;
      download-buffer-size = 268435456;
      substituters = [
        "https://cache.nixos.org"
        "https://hyprland.cachix.org"
        "https://nix-community.cachix.org"
        "https://cyper-cache.cachix.org"
        "https://cache.lantian.pub/lantian"
      ];
      secret-key-files = [ config.sops.secrets."nix/cache_priv_key".path ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "cyper-cache.cachix.org-1:pOpeWFEjGHg9XvqRg+DQpYnGRQNp+z+QEF8Ev2mbSoM="
        "cyper-nix:+YuG586UwrtNkXeGiivcr5GTCbZK70ILU2YqOxUoIWw="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
      auto-optimise-store = true;
      auto-allocate-uids = true;
      use-cgroups = true;

      keep-outputs = lib.mkForce false;
      keep-derivations = lib.mkForce false;
      warn-dirty = false;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  nixpkgs.config = {
    allowUnfree = true;
    permittedInsecurePackages = [ "olm-3.2.16" ];
  };

  documentation = {
    enable = true;
    doc.enable = false;
    man.enable = false;
    info.enable = false;
  };

  programs = {
    fish.enable = true;
  }
  // lib.optionalAttrs (!isServer) {
    dconf.enable = true;
    steam.enable = true;
    appimage = {
      enable = true;
      binfmt = true;
    };
    hyprland = {
      enable = true;
      package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    };
  };

  environment.systemPackages = with pkgs; [
    git
    nixos-container
  ];

  security = lib.mkIf (!isServer) {
    pam.services = {
      swaylock = { };
      hyprlock = { };
    };
    polkit.enable = true;
    apparmor.enable = false;
  };

  services = {
    prometheus.exporters.node = {
      enable = true;
      port = 9002;
    };

    gnome = lib.mkIf (!isServer) {
      tinysparql.enable = true;
      localsearch.enable = true;
      at-spi2-core.enable = true;
    };
  };

  systemd.services.cachix-push = {
    description = "Push new store paths to Cachix";
    after = [ "multi-user.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.bash}/bin/bash -c 'CACHIX_AUTH_TOKEN=$(cat ${
        config.sops.secrets."nix/cachix_auth_token".path
      }) ${pkgs.nix}/bin/nix path-info --recursive /run/current-system | CACHIX_AUTH_TOKEN=$(cat ${
        config.sops.secrets."nix/cachix_auth_token".path
      }) ${pkgs.cachix}/bin/cachix push cyper-cache'";
    };
  };

  networking = {
    hosts = {
      "10.10.0.1" = [ "proxy.cyperpunk.de" ];
      "10.10.0.2" = [ "controller.cyperpunk.de" ];
      "10.10.0.3" = [ "mac.cyperpunk.de" ];
      "10.10.0.30" = [ "node1.cyperpunk.de" ];
      "10.10.0.31" = [ "node2.cyperpunk.de" ];
      "10.10.0.40" = [ "desktop.cyperpunk.de" ];
    };
    firewall.allowedTCPPorts = [
      9002
      3100
    ];
  };

  users.users.${primaryUser} = {
    home = "/home/${primaryUser}";
    hashedPasswordFile = config.sops.secrets."system/${primaryUser}".path;
    shell = pkgs.fish;
    isNormalUser = true;
    extraGroups = [
      "wheel"
    ]
    ++ lib.optionals (!isServer) [
      "video"
      "audio"
      "libvirtd"
      "input"
    ];
  };
}
