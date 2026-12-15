{ pkgs, ... }:
let
  app = "${pkgs.directorylister}:${dir}:ro";
  dir = "/srv/directory-lister";
in
{
  rice.caddy = {
    volumes = [ app ];

    cfg."mel" = ''
      root ${dir}

      file_server /app/assets/*

      php_fastcgi mel-fileshare:8080 {
        capture_stderr
        env FILES_PATH /media
        env TIMEZONE Europe/Berlin
      }
    '';
  };

  virtualisation.pnoc.mel-fileshare = {
    path = with pkgs; [ php ];
    script = "exec php-fpm -F -y ${./php-fpm.conf}";

    extraOptions = [
      "--tmpfs=${dir}/app/cache"
    ];

    volumes = [
      app
      "/home/mel/fileshare:/media:ro"
    ];
  };
}
