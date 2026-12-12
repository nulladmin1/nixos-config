{
  description = "Main system flake";

  outputs = inputs:
    inputs.snowfall-lib.mkFlake {
      inherit inputs;

      src = ./.;
      overlays =
        (with inputs; [
          niri.overlays.niri
        ])
        ++ [
          (final: prev: {
            brave =
              (import inputs.nixpkgs-brave {
                inherit (prev) system;
                config.allowUnfree = true;
              }).brave;
          })
        ];
      channels-config = {
        allowUnfree = true;
      };
    };

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";

    nixpkgs-stable.url = "nixpkgs/nixos-26.05";

    snowfall-lib = {
      url = "github:snowfallorg/lib";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    #    lanzaboote = {
    #      url = "github:nix-community/lanzaboote/v0.4.1";
    #      inputs.nixpkgs.follows = "nixpkgs";
    #    };

    catppuccin.url = "github:catppuccin/nix";

    stylix.url = "github:danth/stylix";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-gaming.url = "github:fufexan/nix-gaming";

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin-helix = {
      flake = false;
      url = "github:catppuccin/helix";
    };

    caelestia-shell = {
      url = "github:caelestia-dots/shell";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # TODO: fix when libdisplay is merged
    niri = {
      url = "github:sodiboo/niri-flake?rev=6bb99ff875919f03ea6054026619d999061e1170";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wakatime-ls = {
      url = "github:mrnossiom/wakatime-ls";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vicinae = {
      url = "github:vicinaehq/vicinae";
    };

    nixarr = {
      url = "github:nix-media-server/nixarr";
    };

    blip = {
      url = "github:blip-net/nix";
    };

    # TODO
    nixpkgs-brave = {
      url = "github:NixOS/nixpkgs/nixos-unstable-small";
    };

    linuwu-sense-pxdiv = {
      url = "github:PXDiv/Div-Linuwu-Sense";
      flake = false;
    };
  };
}
