{ config, lib, pkgs, ... }:
let
  cfg = config.programs.otto_mate.todos;
  action = pkgs.runCommand "todo-action-otto-mate" { } ''
    install -Dm755 ${./otto-mate.sh} $out/otto-mate/otto-mate
    install -Dm644 ${./otto-mate-guide.md} $out/otto-mate/otto-mate-guide.md
    patchShebangs $out/otto-mate/otto-mate
  '';
in
{
  options.programs.otto_mate.todos.enable = lib.mkEnableOption "extraction of todos from Microsoft 365 into todo.txt with otto-mate";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.programs.todo.enable;
        message = "programs.otto_mate.todos.enable requires programs.todo.enable = true.";
      }
      {
        assertion = config.programs.otto_mate.enable;
        message = "programs.otto_mate.todos.enable requires programs.otto_mate.enable = true.";
      }
    ];

    programs.todo = {
      actions = [ action ];
      hints = [ "For agents extracting todos from Microsoft 365: todo otto-mate help" ];
    };

    programs.zsh.shellAliases.otto-todos = "opencode mini --agent otto-mate --model github-copilot/claude-sonnet-5.5 --prompt \"$(cat ~/.config/opencode/otto-todos.md)\"";

    xdg.configFile."opencode/otto-todos.md".source = ./otto-todos.md;
  };
}
