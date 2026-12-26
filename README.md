# nixos-config

NixOS flake for five machines.

| Host | Role | Flake target |
|------|------|-------------|
| **ada** | x86_64 netcup VPS — runs all services | `.#ada` |
| **hopper** | aarch64 MacBook (M4 Pro) running Aurora Silicon natively — main workstation, being evaluated as the replacement for curie | `.#hopper` |
| **curie** | aarch64 NixOS VM (UTM) on the same MacBook — previous main workstation, kept as fallback while hopper is evaluated | `.#curie` |
| **leguin** | x86_64 host | `.#leguin` |
| **hamilton** | x86_64 Dell OptiPlex 3050 Micro - HTPC (replaces leguin) | `.#hamilton` |

## Deploy

```bash
task                 # deploy to hopper with local owl-setup/otto-mate checkouts (the default task)
task deploy:ada      # deploy to ada  (WireGuard must be active)
task deploy:hopper   # deploy to hopper
task deploy:curie    # deploy to curie (the VM)
```

## Docs

- [docs/architecture.md](docs/architecture.md) — network topology, services, how to access them
- [docs/disaster-recovery.md](docs/disaster-recovery.md) — ada recovery, agenix secrets recovery
- [docs/agenix-secrets.md](docs/agenix-secrets.md) — day-to-day secret management
- [docs/hopper.md](docs/hopper.md) — Aurora Silicon install on the MacBook, bootstrap steps
- [hosts/ada/DEPLOYMENT.md](hosts/ada/DEPLOYMENT.md) — ada-specific ops
- [hosts/curie/DEPLOYMENT.md](hosts/curie/DEPLOYMENT.md) — curie-specific ops
