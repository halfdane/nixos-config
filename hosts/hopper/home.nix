{ ... }:
{
  imports = [ ../curie/home.nix ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "text/html" = "firefox.desktop";
    };
  };

  programs.plasma.configFile.kdeglobals.General.BrowserApplication = "firefox.desktop";
}
