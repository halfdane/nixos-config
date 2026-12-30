# Repository conventions for agents

This file documents repo-specific patterns. opencode and GitHub Copilot CLI read
it automatically when working inside this repo. Follow these conventions before
inventing your own.

## Home Manager modules (`home/`)

`home/default.nix` is a plain list of module paths that every host imports. Each
module in `home/` defines a **custom option** and gates its config behind an
`enable` flag — it does **not** unconditionally apply config. Hosts opt in from
`hosts/<host>/home.nix` with `programs.<name>.enable = true;`.

This keeps every host importing the same module set while only activating what it
needs. Do **not** add per-host `imports = [ ../../home/foo.nix ];` blocks — wire
features through the enable flag instead.

Pattern: a module defines `options.programs.<name>.enable` (via
`lib.mkEnableOption`) and wraps its real config in `lib.mkIf cfg.enable { ... }`.
Copy an existing one — see `home/agents.nix` or `home/plasma_hacking.nix`.

Steps to add a new home feature:

1. Create `home/<name>.nix` using the pattern above.
2. Add `./<name>.nix` to the list in `home/default.nix`.
3. Enable it on the relevant host(s) with `programs.<name>.enable = true;` next to
   the other `programs.*.enable` lines in `hosts/<host>/home.nix`.

## Dendritic modules (`modules/`)

Features that are migrated to the dendritic pattern live in `modules/` and are not listed in `nixos/default.nix` or `home/default.nix`.
`flake.nix` discovers every `.nix` file under `modules/` with import-tree and treats it as a flake-parts module.
Files and directories starting with `_` are skipped; use them for plain modules, packages, and helpers.
A feature directory holds everything about the feature: the flake-parts wrapper, the plain module, the package, and scripts.
The wrapper publishes the module as `flake.modules.nixos.<name>` or `flake.modules.homeManager.<name>`, available as `inputs.self.nixosModules.<name>` and `inputs.self.homeModules.<name>`.
Hosts import only the features they use, from their own `hosts/<host>/*.nix` (Home Manager features from `home.nix`), and still enable them with the feature's `enable` option.
Do not add migrated features to the legacy lists.
A feature that extends another feature does so through an option of the other feature, for example `programs.todo.actions`, and asserts that the other feature is enabled.
Tests of a feature are `perSystem.checks` in its wrapper, run with `task test` or `nix flake check`.
Scripts under test are copied into the sandbox and need `chmod +x` and `patchShebangs` there.

Steps to migrate or add a feature:

1. Create `modules/features/<name>/<name>.nix` containing `{ flake.modules.nixos.<name> = import ./_module.nix; }`.
2. Put the plain module in `_module.nix` and keep its option names stable.
3. Import `inputs.self.nixosModules.<name>` in the hosts that need it.
4. Compare `nix eval` of `config.system.build.toplevel.drvPath` for every host before and after.
   Hosts that do not use the feature must be identical; for the others, only the module order may change.

## Editable-via-repo files (`mkOutOfStoreSymlink`)

For config that the user edits frequently and wants to take effect **without a
rebuild**, point `home.file."<dest>".source` at
`config.lib.file.mkOutOfStoreSymlink "/home/user/nixos-config/<path>"` instead of
copying into the Nix store. See `home/agents.nix` or `home/vscode.nix`. Trade-off:
the absolute repo path makes it machine/host-specific.

## Temporary workarounds (`nixos/workarounds.nix`)

Put every temporary workaround in `nixos/workarounds.nix`, and nowhere else.
This includes package overlays, version pins, and relaxed dependency checks.
Do **not** add them to host files or other modules.

## Documentation

Docs explain overarching concepts and what cannot be read from the code (why, ownership, intent, procedures).
Do not restate option values or file lists that the code already shows.

## Deploy

Deploy with `task` (default task = `deploy:curie-local-owl`, i.e. curie using
the local `minerva_owl-setup` and `otto-mate` checkouts). The "Git tree is dirty"
warning during deploy is benign. See `Taskfile.yml`.
