# Architecture

## Network

WireGuard hub-and-spoke.
Ada is the hub, all other devices are peers (see `hosts/ada/configuration.nix`).
Home machines without their own tunnel reach ada through the Fritzbox peer.

- **Split tunnel**: only the VPN subnet is routed through the tunnel, the public internet goes direct.
- **DNS**: ada runs dnsmasq for `*.micasaestu.casa`. Clients get that domain as a routing domain, so only those queries go through the tunnel.
- **SSH on ada is not public.** It is reachable only from inside the VPN.

Adding a peer: run `wg-add-peer <name>` on ada, copy the printed stanza into ada's `wireguard.peers`, deploy ada, and show the QR code to the device.
The peer's private key is printed once and never stored.

## Services

All services run on ada behind nginx, with a Let's Encrypt wildcard certificate for `*.micasaestu.casa` obtained via DNS-01, so no inbound port 80 is needed.

Services are VPN-only: nginx is reachable because the WireGuard interface is trusted.
The only publicly open port is WireGuard's UDP port.

## Secrets

Managed by [agenix](https://github.com/ryantm/agenix), see [agenix-secrets.md](agenix-secrets.md) for operations.

The encrypted secrets live in a separate private repository, consumed here as the `secrets` flake input.
Secrets are encrypted to the host keys, my user keys and a break-glass key stored in KeePass.
Any one of them can decrypt.
