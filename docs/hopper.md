# Hopper (Aurora Silicon on the MacBook)

Hopper is the dual-boot Aurora Silicon NixOS install on the same MacBook that hosts the curie VM.
It reuses curie's home config (`hosts/hopper/home.nix` imports `hosts/curie/home.nix`) and a trimmed copy of curie's system config.

## How it differs from curie

- Builds on Aurora's pinned nixpkgs (`inputs.aurora.inputs.nixpkgs`) so the kernel and Mesa come from Aurora's binary cache.
- Aurora's `installed` module refreshes the m1n1 Stage 2 on every `nixos-rebuild switch` or `boot`.
- Bootloader, kernel, firmware, audio and graphics come from Aurora, not from this repo.
- No disko: the Aurora installer owns the partition layout.
- No UTM share, spice, qemu guest agent, swap file, x86 binfmt or widevine overlay.
- `services.kde` (SDDM) is not enabled: Aurora's KDE profile uses Plasma Login Manager.
- `hosts/hopper/machine.nix` is a placeholder and must be replaced with the installer's `/etc/nixos/machine.nix`.
- The account name is set by `username` in the hopper block of `flake.nix` (default `user`).
  Home modules link to `${config.home.homeDirectory}/nixos-config`, so the checkout must live in that user's home.
- `home-manager.backupFileExtension = "hm-bak"`: files from the Aurora installer that home-manager wants to manage are renamed instead of failing the activation.
- GC keeps 3 days, `min-free`/`max-free` collect garbage when under 5 GiB free, and the journal is capped at 500M.

## One-time bootstrap

1. In `nixos-secrets`: add `hopper` to `pubkeys_attrset.nix`, add it to the `general` and `curie_only` lists in `secrets.nix`, run `agenix -r`, push.
2. Run `nix flake update secrets` in this repo and push.
3. Store the hopper host private key in KeePass as an attachment.
4. Reboot into Aurora and install the key as `/etc/ssh/ssh_host_ed25519_key` (mode 600, root).
5. On Aurora, replace `hosts/hopper/machine.nix` with `/etc/nixos/machine.nix`.
6. Compare `/etc/nixos/flake.nix` with `hosts/hopper/configuration.nix`: the imports must match what the installer generated.
7. Clone `nixos-config`, `nixos-secrets`, `minerva_owl-setup` and `otto-mate` (USB stick, bundles or `gh auth login` over https).
8. First switch with local path overrides, because the private flake inputs cannot be fetched over ssh yet:

```bash
cd ~/nixos-config
task deploy:hopper FLAKE_INPUT_OVERRIDES="--override-input secrets path:$HOME/nixos-secrets --override-input minerva_owl_setup path:$HOME/work/minerva/minerva_owl-setup --override-input otto_mate path:$HOME/work/otto-mate"
```

9. After the first switch agenix decrypts the ssh keys and a plain `task deploy:hopper` works.

## Things to verify on the hardware

- agenix secrets under `/run/agenix`, the `/mnt/synch` mount, git access to github.com and github-otto-ec.
- `services.macos_keys` (xremap) with the physical Apple keyboard.
- Plasma scaling and the plasma-manager layout.
- Firefox has no widevine: aarch64 widevine and Asahi's 16K pages are untested.
- Rollback: press `Esc` in GRUB, or run `sudo nixos-rebuild switch --rollback`.
- Internal keyboard and trackpad after deep sleep (known issue).

## Updating

`aurora.update.flake` points `aurora-update` at this flake, so `sudo aurora-update` bumps the `aurora` input and rebuilds hopper.
Plain `task deploy:hopper` rebuilds without moving the Aurora lock.
