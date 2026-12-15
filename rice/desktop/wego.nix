{ config, lib, pkgs, ... }:
let
  inherit (lib) mkIf mkOption;
  inherit (lib.types) bool;

  cfg = config.rice.desktop.wego;
in
{
  options.rice.desktop.wego = {
    enable = mkOption {
      type = bool;
      default = false;
    };
  };

  config = mkIf cfg.enable {
    home-manager.sharedModules = [{
      home.packages = with pkgs; [
        wego
        (writeShellApplication {
          name = "w";
          text = ''
            cfg="$HOME/.config/wego/wegorc"
            mkdir -p "$(dirname "$cfg")"
            cat << EOF > "$cfg"
            backend=pirateweather
            pirateweather-api-key-file=/run/secrets/user/$USER/weather
            EOF

            loc="''${1-}"
            if [ -z "$loc" ]; then
              res="$(curl -fsSL https://ipinfo.io)"
              loc="$(jq -r .loc <<< "$res")"
              echo "Found you in $(jq -r .city <<< "$res")!"
            fi

            exec wego "$loc"
          '';
        })
      ];
    }];
  };
}
