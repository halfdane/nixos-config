{ config, lib, pkgs, ... }:

let
  cfg = config.services.kde;
in {
  options.services.kde = {
    enable = lib.mkEnableOption "KDE Plasma6 desktop with SDDM";
    autoLogin = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Username for auto-login (empty = disabled)";
      example = "halfdane";
    };
  };

  config = lib.mkIf cfg.enable {
    services.displayManager.sddm.enable = true;
    services.displayManager.autoLogin = lib.mkIf (cfg.autoLogin != "") {
      enable = true;
      user = cfg.autoLogin;
    };

    security.pam.services.sddm.kwallet.enable = true;

    services.desktopManager.plasma6.enable = true;
    environment.plasma6.excludePackages = [ pkgs.kdePackages.baloo ];
    programs.kde-pim.enable = false;
  };
}
