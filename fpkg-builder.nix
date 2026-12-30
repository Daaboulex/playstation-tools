{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  fontconfig,
  gtk3,
  icu,
  openssl,
  xdg-utils,
  zlib,
  libGL,
  libICE,
  libSM,
  libX11,
  libXcursor,
  libXext,
  libXi,
  libXrandr,
}:

let
  pin = lib.importJSON ./fpkg-builder.json;
  releaseNames = {
    x86_64-linux = "x64";
    aarch64-linux = "arm64";
  };
  inherit (stdenv.hostPlatform) system;
  loadedAtRuntime = [
    fontconfig
    gtk3
    icu
    openssl
    zlib
    libGL
    libICE
    libSM
    libX11
    libXcursor
    libXext
    libXi
    libXrandr
  ];
in
stdenv.mkDerivation {
  pname = "psviethoa-fpkg-builder";
  inherit (pin) version;

  src = fetchurl {
    url = "https://github.com/thanhsondev/PSVIETHOA-FPKG-Builder/releases/download/v${pin.version}/PSVIETHOA-FPKG-Builder-${pin.version}-Linux-${releaseNames.${system}}.tar.gz";
    hash = pin.hashes.${system};
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    copyDesktopItems
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    fontconfig
  ];

  autoPatchelfIgnoreMissingDeps = [ "liblttng-ust.so.0" ];

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    find . -name '._*' -delete
    mkdir -p $out/libexec/psviethoa-fpkg-builder
    cp -r app fpkg-cli sony-sdk orbis-pub $out/libexec/psviethoa-fpkg-builder/
    install -Dm644 psviethoa-fpkg-builder.png $out/share/pixmaps/psviethoa-fpkg-builder.png
    makeWrapper $out/libexec/psviethoa-fpkg-builder/fpkg-cli/fpkg-cli $out/bin/fpkg-cli \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath loadedAtRuntime}
    makeWrapper $out/libexec/psviethoa-fpkg-builder/app/PsViethoa.FpkgBuilder.App $out/bin/psviethoa-fpkg-builder \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath loadedAtRuntime} \
      --suffix PATH : ${lib.makeBinPath [ xdg-utils ]}
    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "psviethoa-fpkg-builder";
      desktopName = "PSVIETHOA FPKG Builder";
      comment = "Build PS5 fake packages from game dumps";
      exec = "psviethoa-fpkg-builder";
      icon = "psviethoa-fpkg-builder";
      categories = [
        "Utility"
        "Development"
      ];
    })
  ];

  meta = {
    description = "Builder for PS5 fake packages (FIH debug) from game dumps, with the fpkg-cli command line";
    homepage = "https://github.com/thanhsondev/PSVIETHOA-FPKG-Builder";
    changelog = "https://github.com/thanhsondev/PSVIETHOA-FPKG-Builder/releases/tag/v${pin.version}";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [
      binaryNativeCode
      binaryBytecode
    ];
    platforms = lib.attrNames releaseNames;
    mainProgram = "fpkg-cli";
  };
}
