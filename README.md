# nixos-config

NixOS flake for my machines, built on Home Manager, disko and agenix.

- **ada**: VPS that runs all services, and the WireGuard hub.
- **hopper**: MacBook (Apple Silicon) running Aurora Silicon natively, the main workstation.
- **curie**: the same workstation setup as a UTM/QEMU VM, kept as an example for virtualized use.
- **leguin**, **hamilton**: home machines.

Each host lives in `hosts/<name>`, shared modules in `nixos/` and `home/`.

## Usage

`task --list` shows everything.
`task` deploys hopper, `task deploy:<host>` deploys any host in the flake.

## Docs

- [docs/architecture.md](docs/architecture.md): network, services, secrets
- [docs/agenix-secrets.md](docs/agenix-secrets.md): day-to-day secret management
- [docs/hopper.md](docs/hopper.md): Aurora Silicon on the MacBook
- [docs/vpn.md](docs/vpn.md): work VPN
