{ pkgs, ... }: {
  imports = [ ../../profiles/nori ];

  aquaris = {
    machine = {
      id = "c426b77d7a1940ba98f0cdcf669cd11c";
      secureboot = false;
    };

    filesystems = { fs, ... }: {
      disks."/dev/disk/by-id/wwn-0x5002538f415750ea".partitions = [
        fs.defaultBoot
        { content = fs.zpool (p: p.rpool); }
        { content = fs.zpool (p: p.rpool); }
      ];
    };
  };

  rice = {
    unfreeNames = [
      "factorio-space-age"
      "steam"
      "steam-unwrapped"
    ];

    desktop = {
      gpu = {
        amd.enable = true;
        intel.enable = true;
      };

      udev.cpuTemperatureSelector = ''KERNELS=="coretemp.0"'';

      wayland = {
        fuzzel.fontSize = 20;
      };
    };
  };

  hardware.graphics.extraPackages = with pkgs; [
    mesa.opencl
  ];

  programs.steam.enable = true;

  services.udev.extraHwdb = ''
    evdev:name:Lenovo Lenovo Calliope USB Keyboard Consumer Control*
     KEYBOARD_KEY_90011=micmute
  '';

  home-manager.sharedModules = [{
    aquaris = {
      persist = {
        ".cache/JetBrains" = { };
        ".config/JetBrains" = { };
        ".factorio" = { };
        ".local/share/JetBrains" = { };
        ".local/share/Steam" = { };
      };

      hyprland = {
        monitors = {
          primary = {
            output = "DVI-D-1";
          };

          secondary = {
            output = "DP-3";
            position = "auto-right";
          };
        };

        precfg = ''
          mouse = "genps/2-genius-mouse"
        '';

        settings.device = {
          name = "genps/2-genius-mouse";
          accel_profile = "custom 0.1372465604 0.000 0.344 0.687 1.204 1.721 2.238 2.801 3.586 4.372 5.157 5.943 6.728 7.514 8.299 9.084 9.870 10.655 11.441 12.226 13.849";
        };
      };
    };

    home.packages = with pkgs; [
      factorio-space-age
    ];
  }];

  system.extraDependencies = with pkgs; [
    factorio-space-age.src
  ];
}
