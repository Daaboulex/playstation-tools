final: _prev: {
  playstation-tools = final.callPackage ./package.nix { };
  psviethoa-fpkg-builder = final.callPackage ./fpkg-builder.nix { };
}
