{ lib, self, ... }:
let
  inherit (lib) head importJSON mapAttrs match pipe replaceString singleton;
in
{
  nixpkgs.overlays = singleton (_: prev:
    let obscura = self.inputs.obscura.packages.${prev.stdenv.system}; in
    self.inputs.obscura.lib.infuse prev ({
      ########## temporary overrides ##########

      lix.__assign = prev.lixPackageSets.lix_2_96.lix;
      lixPackageSets.latest.__assign = prev.lixPackageSets.lix_2_96;

      hydroxide .__assign = obscura.my-hydroxide; # TODO https://codeberg.org/emersion/hydroxide/pulls/138
      prettypst .__assign = obscura.my-prettypst; # TODO https://github.com/antonWetzel/prettypst/issues/11

      # TODO https://github.com/NixOS/nixpkgs/pull/605328 is only to 3.0
      wego.__output = {
        version.__assign = "3.0.1";

        src.__output = {
          hash.__assign = "sha256-u6Y5yHmaxk0tgrci0S5pKEhtnvvQhhjtJt1E4xa+y7A=";
        };

        vendorHash.__assign = "sha256-5+CmThFRLRWSc6kJEY/eiQ6LwL7LM6BLTvaIBnLXxjY=";
      };

      ########## permanent overrides ##########

      fastfetch  .__assign = obscura.my-fastfetch;
      gomuks-web .__assign = obscura.my-gomuks-web;
      tuigreet   .__assign = obscura.my-tuigreet;

      hyprland.__assign = obscura.my-hypr-plugins.hyprland;
      hyprlandPlugins.__assign = obscura.my-hypr-plugins.entries;

      lice.__output = {
        prePatch.__append = ''
          cp ${./unlicense.txt} lice/template-unlicense.txt
        '';
      };

      # fuck https://github.com/NixOS/nixpkgs/pull/562715 you >:(
      # gomuks-terminal in gomuks-web is not up to feature parity
      gomuks.__assign = prev.stdenv.mkDerivation (drv: {
        pname = "gomuks";
        version = "0.3.1";

        src = prev.fetchurl {
          url = "https://github.com/gomuks/gomuks/releases/download/v${drv.version}/gomuks-linux-amd64";
          hash = "sha256-Bka6gmPIcq3LGmIp2TRdHbFVaqk55bXk0rxJtnx4MWc=";
        };

        dontUnpack = true;

        installPhase = ''
          install -Dm755 $src $out/bin/${drv.pname}
        '';

        meta.mainProgram = drv.pname;
      });

      factorio.__input = {
        makeDesktopItem.__hijack = {
          exec.__prepend = "gamemoderun ";
        };

        versions.__assign = pipe prev.factorio [
          (x: head (match "(.*)/package.nix:.*" x.meta.position))
          (x: importJSON "${x}/versions.json")
          (mapAttrs (_: mapAttrs (_: mapAttrs (_: x: x // {
            needsAuth = false;

            url = replaceString
              "factorio.com/get-download"
              "factorio.laniakea"
              x.url;
          }))))
        ];
      };

      syncplay.__output = {
        # TODO https://github.com/Syncplay/syncplay/pull/754
        patches.__append = [ ./syncplay-speed.patch ];

        postFixup.__append = ''
          rm $out/share/applications/syncplay-server.desktop
          sed -Ei 's|(Exec=syncplay .*)|\1 --no-store|' \
            $out/share/applications/syncplay.desktop
        '';
      };
    } // builtins.mapAttrs (_: x: { __assign = x; }) {
      inherit (obscura)
        avahi-proxy
        chronometer
        datetime
        directorylister
        grimmory
        headscale-sts
        immich-folder-album-creator
        molecule
        pinlist
        pug
        socket-activate
        vencloud
        waybar-weather
        wgslender
        zfullfs
        ;
    })
  );
}
