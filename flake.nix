{
  description = "pst, a command-line tool for jailbroken PS4 and PS5 consoles: status, payload updates, game folders, fake packages, saves, Y2JB and avatars";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    std = {
      url = "github:Daaboulex/nix-packaging-standard/release";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
    };
    ps5-linux-patches = {
      url = "github:ps5-linux/ps5-linux-patches";
      flake = false;
    };
  };

  outputs =
    inputs@{ flake-parts, self, ... }:
    let
      inherit (inputs.nixpkgs) lib;
      patchSetHeaders = lib.filter (match: match != null) (
        map (builtins.match "# Linux/x86 ([0-9]+\\.[0-9]+\\.[0-9]+) Kernel Configuration") (
          lib.splitString "\n" (builtins.readFile "${inputs.ps5-linux-patches}/.config")
        )
      );
      patchSetKernel =
        if patchSetHeaders == [ ] then
          throw "ps5-linux-patches: its .config names no Linux/x86 kernel version"
        else
          builtins.head (builtins.head patchSetHeaders);
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      imports = [
        inputs.std.flakeModules.base
        {
          perSystem.std.option-reference = {
            "NixOS module" = inputs.self.nixosModules.default;
          };
        }
      ];

      flake.overlays =
        let
          glueOverlay = import ./overlay.nix;
          dir = ./overlays;
          names = if builtins.pathExists dir then builtins.attrNames (builtins.readDir dir) else [ ];
          fixOverlays = map (n: (import (dir + "/${n}")).overlay) (
            builtins.filter (n: inputs.nixpkgs.lib.hasSuffix ".nix" n) names
          );
        in
        {
          default = inputs.nixpkgs.lib.composeManyExtensions ([ glueOverlay ] ++ fixOverlays);
          probe = glueOverlay;
        };

      flake.nixosModules.default = import ./module.nix {
        inherit (inputs) ps5-linux-patches;
        inherit patchSetKernel;
      };

      perSystem =
        { config, system, ... }:
        let
          pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = [ self.overlays.default ];
            config.allowUnfreePredicate = pkg: lib.getName pkg == "psviethoa-fpkg-builder";
          };
          python = pkgs.python3.withPackages (python: [ python.pillow ]);
        in
        {

          packages = {
            default = pkgs.playstation-tools;
            inherit (pkgs) psviethoa-fpkg-builder;
          };

          checks = {
            pst = pkgs.runCommand "pst-check" { } ''
              cp ${./pst.py} pst.py
              cp ${./check.py} check.py
              cp -r ${./fixtures} fixtures
              ${python}/bin/python3 check.py
              touch "$out"
            '';
            fpkg-playgo-boundary = pkgs.callPackage ./fixtures/playgo-trigger.nix { };
            fpkg-builder-opens-its-window = inputs.std.lib.guiStartsBare {
              inherit pkgs;
              app = pkgs.psviethoa-fpkg-builder;
              program = "${pkgs.psviethoa-fpkg-builder}/bin/psviethoa-fpkg-builder";
              absent =
                lib.genAttrs [ "wine" "wine64" ] (_: "the README names Wine as yours to install")
                // lib.genAttrs [ "liblttng-ust.so.0" "liblttng-ust-tracepoint.so.0" ] (
                  _: ".NET traces itself with it, and runs without"
                )
                // {
                  "liblibc.so" = ".NET puts lib and .so around each name it is given before it tries the name itself";
                };
            };
            fpkg-builder-smoke = pkgs.runCommand "fpkg-builder-smoke" { } ''
              export HOME="$TMPDIR/home"
              mkdir -p "$HOME"
              if ! ${lib.getExe pkgs.psviethoa-fpkg-builder} info > info.txt 2>&1; then
                cat info.txt
                echo "fpkg-cli info exited non-zero"
                exit 1
              fi
              if ! grep -q '^\[OK\] LibProsperoPkg engine' info.txt; then
                cat info.txt
                echo "fpkg-cli info did not report the LibProsperoPkg engine as loaded"
                exit 1
              fi
              touch "$out"
            '';
          }
          // lib.optionalAttrs (system == "x86_64-linux") (
            let
              ps5Kernel = {
                ps5-linux.kernel.enable = true;
              };
              ps5System = lib.nixosSystem {
                inherit system;
                modules = [
                  self.nixosModules.default
                  ps5Kernel
                  {
                    boot.isContainer = true;
                    system.stateVersion = lib.trivial.release;
                  }
                ];
              };
            in
            {
              module-eval-nixos = inputs.std.lib.nixosModuleCheck {
                inherit (inputs) nixpkgs;
                inherit system;
                module = self.nixosModules.default;
                config = ps5Kernel;
              };
              ps5-kernel-config = lib.findFirst (
                check: check.name == "ps5-kernel-config"
              ) (throw "the module added no ps5-kernel-config check") ps5System.config.system.checks;
            }
          );

          apps.after-lock-update =
            let
              kernelPin = pkgs.writeShellApplication {
                name = "sync-kernel-pin";
                runtimeInputs = [
                  pkgs.jq
                  pkgs.curl
                  pkgs.openssl
                  pkgs.coreutils
                ];
                runtimeEnv.PATCH_SET_KERNEL = patchSetKernel;
                text = builtins.readFile ./scripts/sync-kernel-pin.sh;
              };
              fpkgBuilderPin = pkgs.writeShellApplication {
                name = "sync-fpkg-builder-pin";
                runtimeInputs = [
                  pkgs.jq
                  pkgs.curl
                  pkgs.coreutils
                ];
                text = builtins.readFile ./scripts/sync-fpkg-builder-pin.sh;
              };
            in
            {
              type = "app";
              program = lib.getExe (
                pkgs.writeShellApplication {
                  name = "after-lock-update";
                  text = ''
                    ${lib.getExe kernelPin}
                    ${lib.getExe fpkgBuilderPin}
                  '';
                }
              );
              meta.description = "Point kernel.json at the kernel the PS5 patch set targets and fpkg-builder.json at the newest PSVIETHOA FPKG Builder release";
            };

          devShells.default = pkgs.lib.mkForce (
            inputs.std.lib.mkDevShell { inherit pkgs config; } {
              packages = [
                pkgs.playstation-tools
                python
                pkgs.liborbispkg-pkgtool
                pkgs.jq
                pkgs.curl
              ];
              shellHook = ''
                export DOTNET_CLI_HOME="$DEVSHELL_STATE/dotnet"
              '';
            }
          );
        };
    };
}
