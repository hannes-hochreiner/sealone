{
  description = "A flake for SealOne";

  inputs = {
    # SealOne is a closed-source binary that needs gtk2, which nixpkgs is
    # removing (broken on 26.11, gone before 27.05). The package therefore
    # always builds against this pin. The input is deliberately not called
    # "nixpkgs" so that consumers' `inputs.nixpkgs.follows = "nixpkgs"` does
    # not replace it with a nixpkgs that no longer ships a working gtk2.
    nixpkgs-sealone.url = "github:NixOS/nixpkgs/nixos-25.11";
  };

  outputs = { self, nixpkgs-sealone, ... }: let
    system = "x86_64-linux";
    pkgs = nixpkgs-sealone.legacyPackages.${system};

    # See flatpak for comparison
    # https://github.com/flathub/com.seal_one.SealOne/tree/master
    sealoneDrv = { stdenv, fetchurl, autoPatchelfHook, gtk2-x11 }:
      stdenv.mkDerivation {
        pname = "sealone";
        version = "1.1.1";
        src = fetchurl {
          url = "https://seal-one.com/downloads/SOInstLin.sh";
          hash = "sha256-QGRp4kv1I6r3sqHht9aBtU6BTdPjZcM/5bPiX8SR6Cs=";
        };

        unpackPhase = ''
          tail -n +4 "$src" | tar --no-same-owner -xzf -
          sourceRoot="SealOne"
        '';

        nativeBuildInputs = [ autoPatchelfHook ];
        buildInputs = [ gtk2-x11 ];

        installPhase = ''
          mkdir -p $out/bin
          cp -a x64/. $out/bin/
        '';

        meta.platforms = [ "x86_64-linux" ];
      };
  in {
    packages.${system} = rec {
      sealone = pkgs.callPackage sealoneDrv { };
      default = sealone;
    };

    nixosModules.default = { config, lib, pkgs, ... }:
      let
        cfg = config.hochreiner.services.sealone;
        args = lib.concatStringsSep " " (
          lib.optional cfg.rotate "--rotate-display"
          ++ lib.optional cfg.zoom "--toggle-display-zoom"
        );
      in {
        options.hochreiner.services.sealone = {
          enable = lib.mkEnableOption "the SealOne service";
          package = lib.mkOption {
            type = lib.types.package;
            default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
            defaultText = lib.literalExpression "inputs.sealone.packages.<system>.default";
            description = "The SealOne package to use.";
          };
          rotate = lib.mkOption {
            type = lib.types.bool;
            default = false;
            example = true;
            description = "Rotate the display";
          };
          zoom = lib.mkOption {
            type = lib.types.bool;
            default = false;
            example = true;
            description = "Zoom the display";
          };
        };

        config = lib.mkIf cfg.enable {
          systemd.user.services."hochreiner.sealone" = {
            serviceConfig = {
              Type = "exec";
              ExecStart = "${cfg.package}/bin/SealOne --nogui";
            };
            unitConfig = {
              Wants = "hochreiner.sealone_gui.service";
              BindsTo = "dev-sealone.device";
              After = "dev-sealone.device";
            };
          };
          systemd.user.services."hochreiner.sealone_gui" = {
            serviceConfig = {
              Type = "oneshot";
              ExecStartPre = "/run/current-system/sw/bin/sleep 2";
              # Run twice, as before
              ExecStart = [
                "${cfg.package}/bin/SealOne ${args}"
                "${cfg.package}/bin/SealOne ${args}"
              ];
              SuccessExitStatus = "1";
            };
            unitConfig.After = "hochreiner.sealone.service";
          };
          boot.kernelModules = [ "sg" ];
          services.udev.extraRules = ''
            SUBSYSTEMS=="usb", ACTION=="add", ATTRS{idVendor}=="219c", ATTRS{idProduct}=="0010", MODE:="0666", SYMLINK+="sealone", TAG+="systemd", ENV{SYSTEMD_USER_WANTS}+="hochreiner.sealone.service"
          '';
        };
      };

    devShells.${system}.default = pkgs.mkShell {
      packages = with pkgs; [ yazi nushell helix zellij ];
      shellHook = ''
        zellij --layout zellij.kdl
      '';
    };
  };
}
