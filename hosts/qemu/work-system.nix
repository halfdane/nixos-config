{ inputs, ... }:
{
  # All work system-level config lives in the minerva_owl-setup repo, fetched
  # as the `minerva_owl_setup` flake input (see flake.nix).
  imports = [
    inputs.minerva_owl_setup.nixosModules.certificates
  ];
}
