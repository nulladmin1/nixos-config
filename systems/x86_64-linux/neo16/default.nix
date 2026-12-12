{inputs, ...}: {
  imports =
    [
      inputs.disko.nixosModules.disko
      ./disko.nix

      # Nvidia
      ./nvidia.nix

      # Grub
      ./boot.nix

      # Linuwu-Sense
      ./drivers.nix
    ]
    ++ (with inputs.nixos-hardware.nixosModules; [
      common-cpu-intel-cpu-only
      common-pc-laptop
      common-pc-laptop-ssd
    ]);

  linuwu-sense.enable = true;
  linuwu-sense.user = "shreyd";

  # Custom module imports
  custom = {
    common.enable = true;
    jellyfin.enable = true;
    gaming.enable = true;
  };

  # Network configuration
  networking = {
    dhcpcd.enable = false;
    hostName = "neo16";
    interfaces = {
      enp109s0.useDHCP = true;
      wlp0s20f3.useDHCP = true;
    };
    resolvconf.enable = false;
    networkmanager = {
      insertNameservers = ["1.1.1.1" "1.0.0.1"];
      wifi.powersave = false;
    };
  };

  system.stateVersion = "23.11";
}
