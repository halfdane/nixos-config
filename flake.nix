{
  description = "NixOS configuration for my machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";
    home-manager = {
        url = "github:nix-community/home-manager/master";
        inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    fetching = {
      url = "github:halfdane/fetching";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.fetching-cli.inputs.nixpkgs.follows = "nixpkgs";
    };
    ilias = {
      url = "github:halfdane/ilias";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    prometheus-renderer = {
      url = "github:halfdane/prometheus-renderer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Pulls extensions directly from the VS Code Marketplace / Open VSX, e.g.
    # Pylance, which isn't packaged in nixpkgs (proprietary license). See
    # home/vscode.nix for usage.
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Key remapper with per-application rules (KDE Wayland aware).
    # Used by nixos/macos_keys.nix for macOS-style Meta+C/V/X.
    xremap-flake = {
      url = "github:xremap/nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-aarch64-widevine.url = "github:epetousis/nixos-aarch64-widevine";
    nixarr = {
      url = "github:nix-media-server/nixarr";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Private repo holding the agenix-encrypted secrets and agenix recipient
    # rules. Kept out of this (public) repo. flake = false: it is a plain file
    # tree, consumed via "${inputs.secrets}/<name>.age".
    secrets = {
      url = "git+ssh://git@github.com/halfdane/nixos-secrets.git";
      flake = false;
    };

    minerva_owl_setup = {
      url = "git+ssh://git@github-otto-ec/otto-ec/minerva_owl-setup.git";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    otto_nix = {
      url = "git+ssh://git@github-otto-ec/otto-ec/otto_nix.git";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    otto_mate = {
      url = "git+ssh://git@github-otto-ec/TomVollerthun1337/otto-mate.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Apple Silicon hardware stack (kernel, Mesa, firmware, Stage 2 updater)
    # for curie. Deliberately NOT following our nixpkgs: curie builds on
    # aurora's own nixpkgs pin so the kernel and Mesa come from its binary cache.
    aurora.url = "github:aurora-silicon/nixos-aurora/channel-testing";
  };

  outputs = inputs@{ self, nixpkgs, home-manager, nixos-aarch64-widevine,
                      disko, agenix, plasma-manager, fetching,
                      ilias, nixarr, minerva_owl_setup, ... }:
    let
      nixosModules =
        (import ./nixos)
        ++ [
          "${inputs.secrets}/pubkeys.nix"
          inputs.fetching.nixosModules.default
          agenix.nixosModules.default
          ilias.nixosModules.default
          inputs.prometheus-renderer.nixosModules.default
          nixarr.nixosModules.default
          # Inert unless services.xremap.enable (set via services.macos_keys).
          inputs.xremap-flake.nixosModules.default
        ];
      homeModules = (import ./home);
      mkHost = import ./lib/mkHost.nix {
        inherit nixpkgs nixosModules homeModules disko agenix home-manager inputs;
      };
      hosts = {
        qemu = {
          platform = "aarch64-linux";
          specialArgs = { inherit inputs agenix; };
          extraHomeManagerModules = [ minerva_owl_setup.homeManagerModules.default ];
        };
        curie = {
          platform = "aarch64-linux";
          username = (import "${inputs.secrets}/identities.nix").work.username;
          nixpkgs = inputs.aurora.inputs.nixpkgs;
          specialArgs = { inherit inputs agenix; };
          extraHomeManagerModules = [ minerva_owl_setup.homeManagerModules.default ];
        };
        ada = {
          platform = "x86_64-linux";
          specialArgs = { inherit inputs agenix fetching; };
        };
        leguin = {
          platform = "x86_64-linux";
          specialArgs = { inherit inputs agenix; };
        };
        hamilton = {
          platform = "x86_64-linux";
          specialArgs = { inherit inputs agenix; };
        };
      };
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ (inputs.import-tree ./modules) ];
      systems = [ "x86_64-linux" "aarch64-linux" ];

      flake = {
        packages = {
          x86_64-linux.default = agenix.packages.x86_64-linux.default;
          aarch64-linux.default = agenix.packages.aarch64-linux.default;
        };

        nixosConfigurations = nixpkgs.lib.mapAttrs (name: cfg:
          mkHost {
            hostname = name;
            hostPlatform = cfg.platform;
            nixpkgsInput = cfg.nixpkgs or nixpkgs;
            specialArgs = cfg.specialArgs;
            extraModules = [ ./hosts/${name}/configuration.nix ];
            username = cfg.username or "user";
            homeImports = [ ./hosts/${name}/home.nix inputs.agenix.homeManagerModules.default ];
            extraHomeManagerModules = cfg.extraHomeManagerModules or [];
          }
        ) hosts;
      };
    };
}
