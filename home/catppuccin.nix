{
  inputs,
  pkgs,
  ...
}:
let
  miku-cursor = pkgs.stdenvNoCC.mkDerivation {
    pname = "miku-cursor";
    version = "319e9ff";
    src = pkgs.fetchFromGitHub {
      owner = "supermariofps";
      repo = "hatsune-miku-windows-linux-cursors";
      rev = "319e9ffbe38a6c8f31c7d6ad65c5c9a8337eba7c";
      hash = "sha256-1Rq15Up90Vnn0c7ScgbmRZsc8k70J9pTW+Rtm0xBvGM=";
    };
    installPhase = ''
      mkdir -p $out/share/icons
      cp -r miku-cursor-linux $out/share/icons/
    '';
  };
in
{
  imports = [ inputs.catppuccin.homeModules.catppuccin ];

  home.pointerCursor = {
    enable = true;
    package = miku-cursor;
    name = "miku-cursor-linux";
    size = 32;
    gtk.enable = true;
    x11.enable = true;
  };

  catppuccin = {
    enable = true;
    autoEnable = false;
    accent = "sky";
    flavor = "mocha";
    eza.enable = true;
    fzf.enable = true;
    bat.enable = true;
    aerc.enable = true;
    element-desktop = {
      enable = true;
      accent = "green";
    };
    btop.enable = true;
    cava = {
      enable = true;
      transparent = true;
    };
    kitty.enable = true;
    lazygit.enable = true;
    yazi.enable = true;
    fish.enable = true;
    cursors = {
      enable = false;
      accent = "sapphire";
    };
    hyprland.enable = false;
    hyprlock = {
      enable = true;
      useDefaultConfig = false;
    };
    waybar = {
      enable = true;
      mode = "createLink";
    };
    mako.enable = true;
    mpv.enable = true;
    newsboat.enable = true;
    mangohud.enable = true;
    gtk.icon.enable = true;
    kvantum = {
      enable = true;
      apply = true;
    };
    opencode.enable = true;
  };
}
