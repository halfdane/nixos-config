{ config, lib, pkgs, ... }:
let
  cfg = config.programs.backpass;
  acpx = pkgs.callPackage ../pkgs/acpx { };
  backpass = pkgs.callPackage ../pkgs/backpass.nix { inherit acpx; };
  opencodeRole = {
    agent = "opencode";
    model = null;
    effort = "off";
  };
in
{
  options.programs.backpass.enable = lib.mkEnableOption "backpass, which proposes AGENTS.md and skill edits from past agent sessions";

  config = lib.mkIf cfg.enable {
    home.packages = [ backpass acpx ];

    programs.zsh.shellAliases.backpass-apply = "backpass apply --no-ui";

    home.file.".acpx/config.json" = {
      force = true;
      text = builtins.toJSON {
        agents.opencode.argv = [ "opencode" "acp" ];
      };
    };

    xdg.configFile."backpass/config.json" = {
      force = true;
      text = builtins.toJSON {
        analysis = opencodeRole;
        synthesis = opencodeRole;
      };
    };
  };
}
