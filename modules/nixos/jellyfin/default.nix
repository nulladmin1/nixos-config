{
  lib,
  config,
  pkgs,
  inputs,
  ...
}: let
  moduleName = "jellyfin";
in {
  imports = [
    inputs.nixarr.nixosModules.default
  ];

  options.custom.${moduleName} = {
    enable = lib.options.mkEnableOption moduleName;
  };

  config = lib.mkIf config.custom.${moduleName}.enable {
    # Enable Nixarr
    nixarr = {
      enable = true;
      mediaDir = "/data/media";
      mediaUsers = ["shreyd"];

      jellyfin = {
        enable = true;
        openFirewall = true;
      };
      radarr.enable = true;
      sonarr.enable = true;
      prowlarr.enable = true;
      bazarr.enable = true;

      transmission.enable = true;
    };

    services.flaresolverr = {
      enable = true;
    };

    # Disable Jellyfin on boot
    systemd.services.jellyfin.wantedBy = lib.mkForce [];
  };
}
