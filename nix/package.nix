{
  lib,
  rustPlatform,
  pkg-config,
  installShellFiles,
  makeWrapper,
  libGL,
  libxkbcommon,
  wayland,
  xorg,
  xdg-utils,
  withUsb ? false,
}:

let
  cargoToml = lib.importTOML ../Cargo.toml;

  # The window loads these with dlopen when it starts (eframe/glutin/winit),
  # so the linker never sees them: the same list as linux/package/nfpm.yaml.
  runtimeLibs = [
    libGL
    libxkbcommon
    wayland
    xorg.libX11
    xorg.libXcursor
    xorg.libXi
    xorg.libXrandr
  ];
in
rustPlatform.buildRustPackage {
  pname = "m-flasher";
  inherit (cargoToml.package) version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../Cargo.toml
      ../Cargo.lock
      ../build.rs
      ../.cargo
      ../src
      ../assets
      ../data
      ../linux
    ];
  };

  cargoLock.lockFile = ../Cargo.lock;

  buildFeatures = lib.optionals withUsb [ "usb" ];

  nativeBuildInputs = [
    pkg-config
    installShellFiles
    makeWrapper
  ];

  postInstall = ''
    installManPage linux/package/m-flasher.1
    install -Dm644 linux/package/io.github.jvitkauskas.m-flasher.desktop \
      -t $out/share/applications
    install -Dm644 linux/package/io.github.jvitkauskas.m-flasher.metainfo.xml \
      -t $out/share/metainfo
    install -Dm644 linux/m-flasher.png \
      $out/share/icons/hicolor/256x256/apps/io.github.jvitkauskas.m-flasher.png
    # picked up by services.udev.packages (see nix/module.nix)
    install -Dm644 linux/70-m-flasher.rules -t $out/lib/udev/rules.d
  '';

  # The libraries on the binary's own search path rather than LD_LIBRARY_PATH,
  # so that they don't leak into the programs it starts (xdg-open).
  postFixup = ''
    patchelf --add-rpath ${lib.makeLibraryPath runtimeLibs} $out/bin/m-flasher
    wrapProgram $out/bin/m-flasher --suffix PATH : ${lib.makeBinPath [ xdg-utils ]}
  '';

  passthru = { inherit runtimeLibs; };

  meta = {
    inherit (cargoToml.package) description;
    homepage = "https://github.com/jvitkauskas/m-flasher";
    license = with lib.licenses; [
      mit
      ofl
    ];
    mainProgram = "m-flasher";
    platforms = lib.platforms.linux;
  };
}
