{ aquaris, config, lib, pkgs, ... }:
let
  inherit (lib) getExe join mapAttrs mkAfter mkBefore mkMerge pipe singleton;
  inherit (lib.generators) toINI;
  inherit (config.rice.ssh) proxy;

  my-age = pkgs.age.withPlugins (p: with p; [
    age-plugin-fido2-hmac
  ]);

  password-manager = pkgs.writeShellApplication {
    name = "password-manager";
    text = builtins.readFile ./password-manager.sh;
    runtimeInputs = with pkgs; [
      fuzzel
      my-age
      pstree
      wtype
    ];
  };

  rsync-post = pkgs.writeShellApplication {
    name = "rsync-post";
    runtimeInputs = with pkgs; [ rsync libnotify ];
    text = ''
      rsync "$@"
      status="$?"

      if ((status == 0)); then
        notify-send -u low -t 1000 "rsync" "complete!"
      else
        notify-send -u critical -t 5000 "rsync" "failed!"
      fi

      exit "$status"
    '';
  };

  sync-manager = pkgs.writeShellApplication {
    name = "sync-manager";

    text = aquaris.lib.subsT ./sync-manager.sh {
      config = pkgs.writeText "lsyncd.conf" ''
        sync {
          default.rsync,
          source = "/home/nori/config/",
          target = "bunny:config/",
          delay = 0.25,
          exclude = "keys",
          rsync = {
            binary = "${getExe rsync-post}",
            archive = true,
            compress = true,
            verbose = true,
          },
        }
      '';
    };

    runtimeInputs = with pkgs; [
      lsyncd
    ];
  };
in
{
  imports = [ ../common ./qbit.nix ./pic.nix ];

  aquaris.users = mkMerge [
    { inherit (aquaris.cfg.users) nori; }
    { nori.admin = true; }
  ];

  programs = {
    renderdoc.enable = true;

    wireshark = {
      enable = true;
      package = pkgs.wireshark;
    };
  };

  users.users.nori.extraGroups = [ "wireshark" ];

  fonts.packages = with pkgs; [
    merriweather # aisle3 font
    overused-grotesk # my bae <3
  ];

  rice = {
    desktop = {
      enable = true;

      wayland = {
        waybar.syncstat = {
          enable = true;
          folder = "cw6hv-bpaei"; # main
        };

        wlsunset = {
          lat = "54.31";
          lon = "13.09";
        };
      };
    };

    ca.enable = true;
    dns.enable = true;
    podman.enable = true;
    syncthing.enable = true;
    tailscale.enable = true;

    nixremote = {
      use = true;
      gha = true;
    };
  };

  home-manager.sharedModules = singleton (hm: {
    aquaris = {
      firefox = {
        sanitize = {
          enable = true;
          exceptions = [
            "https://github.com"
            "https://iu.org"
            "https://proton.me"
            "https://reddit.com"
            "https://youtube.com"

            # personal
            "https://id.eleonora.gay"
            "https://vw.eleonora.gay"
            "https://searx.bunny"

            # banking
            "https://spk-vorpommern.de"
            "https://vbvorpommern.de"
          ];
        };

        preRun = mkBefore ''
          if ((LAUNCHER)) && [ "''${CAPTIVE_PORTAL+x}" = "" ]; then
            foot -a background-wrap -o colors-dark.alpha=0 \
              rsyncy -az --delete "firefox-sync:" "$FIREFOX_PROFILE_DIR"
          fi
        '';

        postRun = mkAfter ''
          if ((LAUNCHER)) && [ "''${CAPTIVE_PORTAL+x}" = "" ]; then
            foot -a background-wrap -o colors-dark.alpha=0 \
              rsyncy -az --delete "$FIREFOX_PROFILE_DIR" "firefox-sync:"
          fi
        '';
      };

      hyprland = {
        workspaces = {
          "1" = {
            icon = "";
          };

          "2" = {
            icon = "󱗼";
          };

          "3" = {
            icon = "";
          };

          "8" = {
            icon = "";
            rules = [
              { class = "concord"; }
              { class = "equibop"; }
            ];
          };

          "9" = {
            icon = "";
            rules = [{ class = "thunderbird"; }];
            autostart = [ "thunderbird" ];
          };
        };

        binds = f: with f; {
          p = exec (getExe password-manager);
          s = exec (getExe sync-manager);

          C-m = execR "feh ~/doc/mel-org/school/timetable.png"
            { fullscreen_state = "1 0"; };

          S-m = function ''
            on = not state("mouse-disabled").tgl()

            hl.device({
              name = mouse,
              enabled = on,
            })

            hl.notification.create({
              text = fmt("Mouse is %s", on and "enabled" or "disabled"),
              time = 2000,
              icon = "info",
            })
          '';
        };

        events = f: with f; {
          "window.title w" = lua ''
            if string.find(w.title, "gomuks web — LibreWolf") and
               w.workspace.name ~= "secondary" then
              hl.dispatch(hl.dsp.window.move({
                window = w,
                workspace = 3,
                follow = false,
              }))
            end
          '';
        };
      };

      persist = {
        ".config/GIMP" = { };
        ".config/steamguard-cli" = { };

        ".local/share/chatterino" = { };
        ".local/share/typst/packages/local" = { };
        ".local/share/umu" = { };

        "IU" = { };
        "dev" = { };
        "doc" = { };
        "img" = { };
      };
    };

    systemd.user.tmpfiles.rules = map
      (x: "L+ %h/.asn/${x} - - - - ${config.aquaris.secret "user/nori/asn/${x}"}")
      [ "cloudflare_token" "ipinfo_token" "iqs_token" ];

    home = {
      packages = with pkgs; [
        asn
        chatterino7
        gimp
        jameica
        lice
        rsyncy
        steamguard-cli
        syncplay
        tokei
        umu-launcher

        my-age
        (pkgs.writeShellApplication {
          name = "aged"; # age decrypt

          text = ''
            exec age                                       \
              -i ${config.aquaris.secret "user/nori/age"}  \
              -d "$@"
          '';
        })
      ];
    };

    xdg.configFile = {
      "jameica.properties".text = ''
        ask=false
        dir=/persist/home/nori/sync/jameica
      '';

      "syncplay.ini".text = toINI { } {
        server_data = {
          host = "exit.bunny.vpn";
          port = 8999;
        };

        client_settings = {
          name = "nori";
          room = "Absolutes Kinori";

          playerpath = getExe hm.config.programs.mpv.finalPackage;
          mediasearchdirectories = pipe [ "qbit" "tmp" ] [
            (map (x: "'${x}'"))
            (join ",")
            (x: "[${x}]")
          ];
        };

        general = {
          checkforupdatesautomatically = false;
        };
      };

      "Syncplay/MoreSettings.conf".text = toINI { } {
        MoreSettings = {
          ShowMoreSettings = true;
        };
      };
    };

    programs = {
      zsh.initContent = ''
        alias rsync=rsyncy
        compdef rsyncy=rsync
      '';

      ssh.settings = (mapAttrs (n: x: x // {
        ControlMaster = "auto";
        ControlPath = "\${HOME}/.ssh/control-${n}";
      })) {
        ##### private machines #####

        bunny = {
          HostName = "exit.bunny.vpn";
          Port = 18213;
          User = "admin";
        };

        bunny-fallback = {
          HostName = "eleonora.gay";
          AddressFamily = "inet";
          Port = 18213;
          User = "admin";
        };

        firefox-sync = {
          HostName = "exit.bunny.vpn";
          Port = 18213;
          User = "admin";

          AddKeysToAgent = "no";
          IdentitiesOnly = "yes";
          IdentityAgent = "/dev/null";
          IdentityFile = config.aquaris.secret "user/nori/firefox-sync";
        };

        forgejo = proxy "git.bunny:22" {
          User = "forgejo";
        };

        laniakea = {
          HostName = "laniakea.bunny.vpn";
          User = "admin";
        };

        ##### people #####

        hannes = {
          HostName = "satinor.bunny.vpn";
          User = "ercanar";
        };

        hapi = {
          HostName = "owo-ercanar-senpai.duckdns.org";
          Port = 12345;
          User = "ercanar";
        };

        xenon = {
          HostName = "xenon.bunny.vpn";
          User = "ercanar";
        };

        ######

        jana = {
          HostName = "primula25.duckdns.org";
          Port = 22000;
          User = "jana";
        };

        #####

        deimos = {
          HostName = "deimos.bunny.vpn";
          User = "melinda";
          ForwardAgent = false;
        };

        phobos = {
          HostName = "phobos.bunny.vpn";
          User = "melinda";
          ForwardAgent = false;
        };

        #####

        logan = {
          HostName = "strontium.bunny.vpn";
          User = "logan";
          ForwardAgent = false;
        };

        strontium = {
          HostName = "strontium.bunny.vpn";
          User = "root";
          ForwardAgent = false;
        };
      };
    };
  });
}
