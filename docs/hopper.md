# Hopper (Aurora Silicon on the MacBook)

Hopper is NixOS running natively on the MacBook (M4 Pro), dual-booting next to macOS.
It is the main workstation and the candidate to replace curie, the UTM VM on the same machine.

## Status and exit criteria

Curie stays untouched as the fallback until hopper has proven itself as a daily driver.
The things that decide it are the ones a VM hid: suspend and resume, battery life, external displays, Thunderbolt, the physical keyboard (xremap), and Plasma scaling.
Known gaps: no widevine on aarch64 with 16K pages (untested), internal keyboard and trackpad can fail after deep sleep.

Hopper imports nothing from `hosts/curie/`.
Its home config, `work-system.nix` and `opencode-wrapper.nix` are deliberate copies, so the two hosts can diverge freely.
Hopper still borrows curie's WireGuard identity: the secret `ada_vpn_curie` and the peer `10.100.0.5`.

Before deleting curie:

1. Give hopper its own WireGuard peer: run `wg-add-peer hopper` on ada, add `ada_vpn_hopper.age` to `nixos-secrets`, add the peer in `hosts/ada/configuration.nix`, and switch the secret in `hosts/hopper/configuration.nix`.
2. Decide what to carry over from curie: x86_64 emulation (`boot.binfmt.emulatedSystems`), the `compose:caps` keyboard option, and any files in `~/utm`, `~/work/*` and `~/.local/share/opencode` on the VM.

Deleting curie:

1. Remove `hosts/curie/`, the `curie` host and the `nixos-aarch64-widevine` input from `flake.nix`, the `curie` entry in `home/ssh-hosts.nix`, the `deploy:curie-local-owl` and `force_display_*` tasks, and the curie mentions in the README and docs.
2. Remove the `curie` peer from ada and deploy ada.
3. In `nixos-secrets`, drop `root@curie`, `tvollert@nixos` and `ada_vpn_curie`, then run `task rekey_secrets`.
   Check first that hopper's host key or user key is a recipient, otherwise the rekey cannot decrypt.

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
- The username is read from the private `nixos-secrets` repo (`identities.nix`).
  The account created during the Aurora install must have exactly that name: the first attempt failed because it did not, and Aurora's setup creates the owner account imperatively, so a mismatch yields a second, unconfigured user.
  The flake also cannot be evaluated without access to that repo, which matters for the first switch.
- Home modules link to `~/nixos-config`, so the checkout must live in the owner's home directory.
- The installer creates files that home-manager also wants to manage.
  The backup extension on hopper moves them aside instead of failing the activation.

## Updating

There are two independent ways to move forward.
`sudo aurora-update` bumps the `aurora` flake input, which also moves the kernel and nixpkgs, and then rebuilds.
`task deploy:hopper` rebuilds from the current lock and never moves Aurora.

## Disk layout and growing the root partition

The internal disk holds the macOS partitions and the Aurora ones side by side.
Aurora's root is a LUKS-encrypted btrfs partition of about 40 GB, which also holds `/home`, so it fills up quickly.
It sits between the boot partitions and a small APFS partition, with the large macOS data partition far before it.
Free space gained on the macOS side is therefore not adjacent to the root partition, and the root cannot simply be grown in place.

Realistic options, in order of how much I would trust them:

1. Free the space on the macOS side first, then reinstall Aurora with the larger size.
   This is the clean path, and the rebuild below is designed to be repeatable.
2. Add a second partition in the freed space and attach it to the btrfs filesystem as another device (needs its own LUKS container).
   Works online, but is more moving parts to keep alive across Aurora upgrades.
3. Move the trailing APFS partition and grow in place.
   Untested and the riskiest on a machine that also boots macOS.

None of these has been tried yet, so treat the above as the plan to verify, not as a recipe.
macOS cannot be removed completely: Aurora reads firmware and calibration from the installed Mac, and the Apple boot partitions must stay.
Only the macOS data can shrink.
Do the partitioning from macOS before running the Aurora Installer.

## Before wiping Aurora

Everything below lives only on the Aurora partition (the root partition is wiped by a reinstall).
Check each item, because the repos are fully reproducible but local state is not:

- Uncommitted or unpushed work in `~/nixos-config`, `~/work/*` and any other checkout.
- `~/.local/share/opencode` (sessions, and tokens in `auth.json` and `mcp-auth.json`).
- Browser state that is not synced, and anything else in `/home`.
- Data that is safe because it lives elsewhere: secrets (agenix, in `nixos-secrets`), the KeePass database (WebDAV mount), Maestral content (re-syncs).

Also keep the hopper host private key.
It is stored in KeePass as an attachment and is the only thing that lets a fresh install decrypt the agenix secrets.
Its public half is already registered in `nixos-secrets`, so it does not change on a reinstall.

## Preparing the USB stick

Aurora has no ssh keys right after the install, so the private flake inputs cannot be fetched.
Put these on the stick (FAT, so no unix permissions: never keep keys in a repo on it):

- The KeePass database with the host key attached.
- A `git bundle create <name>.bundle --all` of `nixos-secrets`, `minerva_owl-setup` and `otto-mate`.

## Installing

1. Run the [Aurora Installer](https://github.com/aurora-silicon/aurora-installer) from macOS.
   Choose KDE, and give the owner account the name stored in `nixos-secrets/identities.nix`.
2. The installer writes `/etc/nixos/{flake,machine,owner}.nix`.
   This factory configuration is never modified by this repo, so it stays available as the oldest generation to roll back to.

## First boot: taking over the system

Do the steps in order and stop at the first failure.
The Wi-Fi connection most probably was already taken by the installer from MacOS.
If not, connect to Wi-Fi first, because `nixos-config` is cloned over https from GitHub.

1. Check that `id -un` equals the name in `nixos-secrets/identities.nix`.
   If not, the install has to be redone, because the flake would configure a different user.
2. Keep a copy of the factory config, and note anything custom in `owner.nix` (packages, services, `aurora.*` options), since it is not part of hopper yet:
   ```bash
   sudo cp -a /etc/nixos ~/etc-nixos-factory
   ```
3. Install the host key.
   Extract the attachment from KeePass to `~/hopper_host`, then:
   ```bash
   sudo install -m 600 -o root -g root ~/hopper_host /etc/ssh/ssh_host_ed25519_key
   sudo ssh-keygen -y -f /etc/ssh/ssh_host_ed25519_key | sudo tee /etc/ssh/ssh_host_ed25519_key.pub
   rm ~/hopper_host
   ```
   The printed public key must equal the hopper entry in `nixos-secrets/pubkeys_attrset.nix` (ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOv03U4nvZWch0TL3HpHkTSWufVJc0BIDh4ebD9AhUPj...)
   Otherwise stop: agenix would silently decrypt nothing.
4. Clone the repos: `nixos-config` over https, the other three from the bundles on the stick (`nixos-secrets` to `~/nixos-secrets`, `minerva_owl-setup` to `~/work/minerva/minerva_owl-setup`, `otto-mate` to `~/work/otto-mate`).
5. The disk identities changed with the new install, so take over the real hardware config:
   copy `/etc/nixos/machine.nix` to `hosts/hopper/machine.nix`.
   Also check that the Aurora imports in `hosts/hopper/configuration.nix` still match the factory `/etc/nixos/flake.nix`.
6. Build first, activate later.
   The first build needs overrides because the private inputs cannot be fetched yet:
   ```bash
   OVERRIDES="--no-write-lock-file \
     --override-input secrets path:$HOME/nixos-secrets \
     --override-input minerva_owl_setup path:$HOME/work/minerva/minerva_owl-setup \
     --override-input otto_mate path:$HOME/work/otto-mate"
   nixos-rebuild build --flake .#hopper $OVERRIDES
   ```
   Expect several GiB of downloads, so check `df -h /` before.
7. Activate without touching the bootloader, and verify:
   ```bash
   nixos-rebuild test --flake .#hopper --sudo $OVERRIDES
   ```
   A reboot returns to the factory generation, because `test` changes neither GRUB nor Stage 2.
   `/run/agenix` must list the secrets, the home-manager service must be active, and `ssh -T git@github.com` must greet you.
   An empty `/run/agenix` means the host key from step 3 is wrong.
8. Make it permanent and reboot:
   ```bash
   nixos-rebuild switch --flake .#hopper --sudo $OVERRIDES
   ```
   `switch` installs the GRUB entry and arms a Stage 2 trial boot.
   After the reboot, check that the trial was committed: `journalctl -u aurora-stage2-commit -u aurora-stage2-guard`.
9. From now on the ssh keys exist, so a plain `task deploy:hopper` works without overrides.
   Commit and push `hosts/hopper/machine.nix`, and switch the git remote of the checkout to ssh.

## Restoring personal state

Restore `~/.local/share/opencode` from the stick with the logs excluded, then `chmod -R go-rwx` it, because FAT lost the permissions of the token files.
Wipe the copy on the stick afterwards.
Delete `~/etc-nixos-factory` once hopper has run fine for a few days.

## Rollback

- At boot, press `Esc` in GRUB and pick an earlier generation (the factory one is the oldest), or run `sudo nixos-rebuild switch --rollback`.
- The factory config can be re-applied with `sudo nixos-rebuild switch --flake /etc/nixos#aurora`.
- If a Stage 2 trial does not boot, Stage 1 falls back to the previous Stage 2 automatically.
  If that also fails, see `docs/updates.md` in the nixos-aurora repo (manual ESP recovery from macOS).
