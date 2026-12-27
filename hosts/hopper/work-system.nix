{ inputs, ... }:
let
  workIdentity = (import "${inputs.secrets}/identities.nix").work;
in
{
  # Work system-level config lives in the minerva_owl_setup flake input (see
  # flake.nix). Its VPN module stays disabled: it ships the same vpn-connect
  # and vpn-disconnect commands as programs.globalprotect-openconnect below.
  imports = [
    inputs.minerva_owl_setup.nixosModules.certificates
    inputs.minerva_owl_setup.nixosModules.vpn
  ];

  services.minerva-vpn.enable = false;

  programs.globalprotect-openconnect = {
    enable = true;
    gateway = "byod.gp.ottogroup.com";
    hipUserName = workIdentity.email;
  };
}
