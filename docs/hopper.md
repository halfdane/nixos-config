# Hopper (Aurora Silicon on the MacBook)

Hopper is NixOS running natively on the MacBook (M4 Pro), dual-booting next to macOS.
It is the main workstation and the candidate to replace curie, the UTM VM on the same machine.

## Status and exit criteria

Curie stays untouched as the fallback until hopper has proven itself as a daily driver.
The things that decide it are the ones a VM hid: suspend and resume, battery life, external displays, Thunderbolt, the physical keyboard (xremap), and Plasma scaling.
Known gaps: no widevine on aarch64 with 16K pages (untested), internal keyboard and trackpad can fail after deep sleep.

Hopper currently reuses curie's home config, `work-system.nix` and `opencode-wrapper.nix`, so it is not yet independent.
When hopper is accepted:

1. Move the shared home and system config out of `hosts/curie/` into hopper or a neutral shared module.
2. Rename the WireGuard peer and secret `ada_vpn_curie` (`10.100.0.5`) to hopper, including the peer on ada and in `nixos-secrets`.
3. Replace the `curie` entry in `home/ssh-hosts.nix` and the `deploy:curie*` tasks.
4. Delete the curie host from `flake.nix`, the README, `docs/architecture.md` and `hosts/curie/`.

## Who owns what

Aurora owns everything that makes the hardware work: bootloader, kernel, firmware, GPU, audio, first-boot and login flow, and a set of desktop defaults.
This repo owns the user layer on top: secrets, home-manager, work tooling, and personal preferences.

The boundary is not always visible in the code, because Aurora sets many options with `mkDefault` and a few without.
A value in this repo can therefore be shadowed, ignored or contradicted by Aurora without any error.
Two examples that cost time:

- Aurora enables a system-wide Firefox whose `/etc/firefox/policies` file takes precedence over the policies of the home-manager Firefox, so extensions and password settings silently did nothing.
  Hopper disables Aurora's Firefox for that reason.
- Aurora enables the OpenSSH server but keeps it from starting at boot and keeps the firewall closed, so enabling sshd here does not behave as expected.

When a setting does not take effect, find who defines it:

```bash
nix eval .#nixosConfigurations.hopper.options.<option.path>.definitionsWithLocations
```

Prefer deleting a redundant setting over repeating Aurora's default.
Before adding one, check that Aurora does not already provide it, and set an Aurora option instead of fighting its module where one exists.

## What is different from the other hosts

- Hopper builds on Aurora's pinned nixpkgs, not this flake's `nixpkgs`, so the kernel and Mesa come from Aurora's binary cache.
  Package versions can differ from the other hosts.
- `hosts/hopper/machine.nix` belongs to the Aurora installer, including `aurora.imageLayout`, which preserves the partition identities.
  Do not edit it by hand.
- The username is read from the private `nixos-secrets` repo.
  The flake therefore cannot be evaluated without access to that repo, which matters for the first switch.
- Home modules link to `~/nixos-config`, so the checkout must live in the owner's home directory.
- The installer creates files that home-manager also wants to manage.
  The backup extension on hopper moves them aside instead of failing the activation.

## Updating

There are two independent ways to move forward.
`sudo aurora-update` bumps the `aurora` flake input, which also moves the kernel and nixpkgs, and then rebuilds.
`task deploy:hopper` rebuilds from the current lock and never moves Aurora.

## Rebuilding from scratch

1. In `nixos-secrets`: add `hopper` to `pubkeys_attrset.nix` and to the relevant lists in `secrets.nix`, run `agenix -r`, push, then `nix flake update secrets` here.
2. Keep the hopper host private key in KeePass and install it as `/etc/ssh/ssh_host_ed25519_key` (mode 600, root), because agenix decrypts with it.
3. Replace `hosts/hopper/machine.nix` with the installer's `/etc/nixos/machine.nix`, and check that the imports in `hosts/hopper/configuration.nix` match the installer's `/etc/nixos/flake.nix`.
4. Clone `nixos-config`, `nixos-secrets`, `minerva_owl-setup` and `otto-mate`.
5. The private flake inputs cannot be fetched before the ssh keys are decrypted, so the first switch uses local overrides:

```bash
task deploy:hopper FLAKE_INPUT_OVERRIDES="--override-input secrets path:$HOME/nixos-secrets --override-input minerva_owl_setup path:$HOME/work/minerva/minerva_owl-setup --override-input otto_mate path:$HOME/work/otto-mate"
```

After that switch a plain `task deploy:hopper` works.
Rollback: press `Esc` in GRUB, or run `sudo nixos-rebuild switch --rollback`.
