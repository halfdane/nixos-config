{ inputs, ... }:
{
  imports = [
    inputs.otto_nix.nixosModules.corporate-certificates
  ];

  otto.features.corporateCertificates.enable = true;
}
