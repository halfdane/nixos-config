{ lib, ... }:
{
  flake.modules.homeManager.todo = import ./_module.nix;

  perSystem =
    { pkgs, ... }:
    let
      runTest =
        name: script: files:
        pkgs.runCommand name { nativeBuildInputs = [ pkgs.todo-txt-cli ]; } ''
          mkdir work
          cd work
          ${lib.concatMapStringsSep "\n" (file: "cp ${file} ${baseNameOf file}") files}
          chmod +x ./*.sh
          patchShebangs .
          bash ${script}
          touch $out
        '';
    in
    {
      checks = {
        todo-greeting = runTest "todo-greeting" "greeting.test.sh" [
          ./greeting.sh
          ./greeting.test.sh
        ];
        todo-wrapper = runTest "todo-wrapper" "todo-wrapper.test.sh" [
          ./todo-wrapper.sh
          ./todo-wrapper.test.sh
        ];
      };
    };
}
