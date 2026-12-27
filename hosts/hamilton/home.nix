{ config, pkgs, inputs, lib, username, ... }:
{
  age = {
    identityPaths = [ "/run/agenix/user-ssh-key" ];
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    setSessionVariables = false;
  };

  programs.firefox.enable = true;

  programs.plasma_hacking.enable = true;
  programs.plasma_hacking.unattended = true;
  programs.plasma_hacking.pinnedLaunchers = [
    "preferred://browser"
    "applications:org.jellyfin.JellyfinDesktop.desktop"
  ];
  programs.plasma.enable = true;

  home.packages = with pkgs; [
    home-manager
    kdePackages.kdeconnect-kde
    keepassxc
    libsecret
    vlc
  ];

}
