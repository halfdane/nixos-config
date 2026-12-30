{ inputs, ... }:
let
  workIdentity = (import "${inputs.secrets}/identities.nix").work;
in
{
  # Work system-level config lives in the minerva_owl_setup flake input (see
  # flake.nix).
  imports = [
    inputs.minerva_owl_setup.nixosModules.certificates
  ];

  programs.globalprotect-openconnect = {
    enable = true;
    gateway = "byod.gp.ottogroup.com";
    hipUserName = workIdentity.email;
  };
}
