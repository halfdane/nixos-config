{ lib, ... }:
{
  flake.modules.homeManager = {
    otto-mate = import ./_module.nix;
    otto-mate-todos = import ./_todos.nix;
  };

  perSystem =
    { pkgs, ... }:
    {
      checks.otto-mate-todos =
        let
          files = [
            ./otto-mate.sh
            ./otto-mate-guide.md
            ./otto-mate.test.sh
          ];
        in
        pkgs.runCommand "otto-mate-todos" { nativeBuildInputs = [ pkgs.todo-txt-cli ]; } ''
          mkdir work
          cd work
          ${lib.concatMapStringsSep "\n" (file: "cp ${file} ${baseNameOf file}") files}
          chmod +x ./*.sh
          patchShebangs .
          bash otto-mate.test.sh
          touch $out
        '';
    };
}
