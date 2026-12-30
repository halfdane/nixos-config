{ inputs, ... }:
let
  workIdentity = (import "${inputs.secrets}/identities.nix").work;
in
{
  imports = [
    inputs.otto_nix.nixosModules.corporate-certificates
  ];

  otto.features.corporateCertificates.enable = true;

  programs.globalprotect-openconnect = {
    enable = true;
    gateway = "byod.gp.ottogroup.com";
    hipUserName = workIdentity.email;
  };
}
