{ inputs, config, ... }:
{
  imports = [ inputs.flake-parts.flakeModules.modules ];

  flake = {
    nixosModules = config.flake.modules.nixos;
    homeModules = config.flake.modules.homeManager;
  };
}
