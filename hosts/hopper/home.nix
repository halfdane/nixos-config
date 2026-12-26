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

  programs.firefox.policies.Preferences."media.use-remote-encoder.video.platform" = {
    Status = "locked";
    Value = true;
  };
}
