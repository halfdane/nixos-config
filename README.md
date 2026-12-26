# nixos-config

NixOS flake for five machines.

| Host | Role | Flake target |
|------|------|-------------|
| **ada** | x86_64 netcup VPS — runs all services | `.#ada` |
| **curie** | aarch64 laptop — main workstation | `.#curie` |
| **leguin** | x86_64 host | `.#leguin` |
| **hamilton** | x86_64 Dell OptiPlex 3050 Micro - HTPC (replaces leguin) | `.#hamilton` |
| **hopper** | aarch64 MacBook running Aurora Silicon (dual boot next to the curie VM) | `.#hopper` |

## Deploy

```bash
task                 # deploy to curie (the default task)
task deploy:ada      # deploy to ada  (WireGuard must be active)
task deploy:curie    # deploy to curie
```

## Docs

- [docs/architecture.md](docs/architecture.md) — network topology, services, how to access them
- [docs/disaster-recovery.md](docs/disaster-recovery.md) — ada recovery, agenix secrets recovery
- [docs/agenix-secrets.md](docs/agenix-secrets.md) — day-to-day secret management
- [docs/hopper.md](docs/hopper.md) — Aurora Silicon install on the MacBook, bootstrap steps
- [hosts/ada/DEPLOYMENT.md](hosts/ada/DEPLOYMENT.md) — ada-specific ops
- [hosts/curie/DEPLOYMENT.md](hosts/curie/DEPLOYMENT.md) — curie-specific ops
