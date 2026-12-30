{ config, lib, pkgs, ... }:
let
  cfg = config.programs.todo;
  configFile = "${config.xdg.configHome}/todo/config";
  todoCommand = pkgs.runCommand "todo-command" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    install -Dm755 ${./todo-wrapper.sh} $out/bin/todo
    patchShebangs $out/bin/todo
    wrapProgram $out/bin/todo \
      --set TODOTXT_CFG_FILE ${configFile} \
      --set TODO_HINTS ${lib.escapeShellArg (lib.concatStringsSep "\n" cfg.hints)} \
      --prefix PATH : ${pkgs.todo-txt-cli}/bin
  '';
  todoActions = pkgs.symlinkJoin {
    name = "todo-actions";
    paths = cfg.actions;
  };
  greeting = pkgs.runCommand "todo-greeting" { } ''
    install -Dm755 ${./greeting.sh} $out/bin/todo-greeting
    patchShebangs $out/bin/todo-greeting
  '';
in
{
  options.programs.todo = {
    enable = lib.mkEnableOption "todo.txt command line with a greeting in interactive shells";
    directory = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/todo";
      description = "Directory that holds todo.txt and done.txt.";
    };
    actions = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Packages that provide todo.sh actions as <name>/<name>; they are merged into TODO_ACTIONS_DIR.";
    };
    hints = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Lines that a bare `todo` prints above the list, before the pointer to `todo -h`.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.todo-txt-cli todoCommand ];

    xdg.configFile."todo/config".text = ''
      export TODO_DIR=${cfg.directory}
      export TODO_ACTIONS_DIR=${todoActions}
      export TODOTXT_DATE_ON_ADD=1
    '';

    programs.zsh.initContent = ''
      autoload -U +X bashcompinit && bashcompinit
      source ${pkgs.todo-txt-cli}/share/bash-completion/completions/todo
      complete -F _todo todo
      ${greeting}/bin/todo-greeting ${lib.escapeShellArg cfg.directory}
    '';
  };
}
