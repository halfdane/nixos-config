# nixos-config

NixOS flake for my machines, built on Home Manager, disko and agenix.

- **ada**: VPS that runs all services, and the WireGuard hub.
- **curie**: MacBook (Apple Silicon) running Aurora Silicon natively, the main workstation.
- **qemu**: the same workstation setup as a UTM/QEMU VM, kept as an example for virtualized use.
- **leguin**, **hamilton**: home machines.

Each host lives in `hosts/<name>`, shared modules in `nixos/` and `home/`.

## Usage

`task --list` shows everything.
`task` deploys curie, `task deploy:<host>` deploys a specific host (tab-completes).

## Docs

- [docs/architecture.md](docs/architecture.md): network, services, secrets
- [docs/agenix-secrets.md](docs/agenix-secrets.md): day-to-day secret management
- [docs/curie.md](docs/curie.md): Aurora Silicon on the MacBook
- [docs/vpn.md](docs/vpn.md): work VPN
