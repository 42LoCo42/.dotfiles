{ config, pkgs, ... }: {
  virtualisation.pnoc.factorio = {
    path = with pkgs; [ python3 ];
    script = "exec python ${./factorio.py}";

    environmentFiles = [ (config.aquaris.secret "@machine/factorio") ];
  };
}
