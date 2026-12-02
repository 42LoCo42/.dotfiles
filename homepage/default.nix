pkgs:
let
  font = pkgs.stdenv.mkDerivation {
    name = "homepage-font";
    src = ./.;

    nativeBuildInputs = with pkgs; [
      (python3.withPackages (p: with p; [
        fonttools
      ]))
      woff2
    ];

    env.FONT = pkgs.lib.join "/" [
      pkgs.nerd-fonts.iosevka
      "share/fonts/truetype/NerdFonts"
      "Iosevka/IosevkaNerdFont-Regular.ttf"
    ];

    installPhase = ''
      mkdir -p $out
      python subset.py $FONT $out/iosevka.ttf
      woff2_compress $out/iosevka.ttf
    '';
  };

  homepage = pkgs.stdenv.mkDerivation {
    name = "homepage";
    src = ./.;

    nativeBuildInputs = with pkgs; [
      glibcLocales
      pug
      tree
    ];

    buildPhase = ''
      substituteInPlace index.pug \
        --replace-fail @hash@ $out

      cp -r static $out
      for i in ${font}/*; do ln -s $i $out; done
      bash processStuff.sh

      for i in index notfound; do pug3 -o $out $i.pug; done
    '';
  };
in
homepage
