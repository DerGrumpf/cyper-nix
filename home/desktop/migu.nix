{ pkgs, inputs, ... }:
let
  migu = pkgs.rustPlatform.buildRustPackage {
    pname = "desktop-migu";
    version = "0.1.0";
    src = inputs.desktop-migu;
    cargoLock.lockFile = "${inputs.desktop-migu}/Cargo.lock";

    nativeBuildInputs = with pkgs; [
      pkg-config
      makeWrapper
    ];
    buildInputs = with pkgs; [
      alsa-lib
      libx11
    ];
    doCheck = false;

    postInstall = ''
      wrapProgram $out/bin/migu \
        --prefix LD_LIBRARY_PATH : ${
          pkgs.lib.makeLibraryPath (
            with pkgs;
            [
              wayland
              libxkbcommon
              vulkan-loader
              libGL
            ]
          )
        }
    '';
  };
in
{
  home.packages = [ migu ];
}
