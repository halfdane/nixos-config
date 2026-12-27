# Corporate VPN (GlobalProtect-openconnect)

```sh
vpn-connect      # SAML login in the browser, then connect (stays in foreground)
vpn-disconnect   # or Ctrl+C the vpn-connect process
```

Extra arguments go to `gpclient connect`, e.g. `vpn-connect -v` or `vpn-connect --disable-ipv6`.
The first time the browser reaches the end of the SAML flow, it asks whether to open the `globalprotectcallback:` link with "GlobalProtect OpenConnect SSO callback".
Allow it and tick "always".

## How it works

1. `gpauth` runs as the user, opens the SAML page in the browser and listens on `127.0.0.1:<port>`.
   It writes the port to `$TMPDIR/gpcallback.port`.
2. At the end of the login, the browser opens `globalprotectcallback:<data>`.
   `/etc/xdg/mimeapps.list` maps that scheme to `/etc/gpclient/gpcallback.sh`, which forwards the data to gpauth's port.
3. gpauth prints the auth cookie, and `sudo gpclient connect --cookie-on-stdin` brings up `tun0`.
4. gpclient runs `/etc/gpclient/hipreport.sh` as the invoking user and submits the HIP report.
5. The `vpnc-script` sets routes and registers the tunnel resolvers on `tun0` via systemd-resolved.

## Things worth knowing

- **Package.**
  nixpkgs dropped `globalprotect-openconnect`, so `pkgs/globalprotect-openconnect.nix` builds the CLI from the release tarball.
  The tarball contains the openconnect submodules that the GitHub flake source lacks.
  It is a Rust compile on hopper (aarch64) without a binary cache.
  To bump: change `version` and `hash`, set `cargoHash = ""`, build, paste the reported hash.
- **Two VPN modules.**
  `services.minerva-vpn` from `minerva_owl_setup` provides commands with the same names.
  It stays disabled on hopper.
- **HIP report.**
  `nixos/globalprotect-openconnect/hipreport.sh` reports only facts it can read from the machine: OS, host, interfaces, nftables, LUKS state, and Defender only if `mdatp` exists.
- **No desktop mode.**
  Only the terminal commands exist, and root is obtained via `sudo`.
- **DNS.**
  The tunnel resolvers are registered on `tun0` only if systemd-resolved runs, which `nixos/networking.nix` ensures.
  If corporate names fail with SERVFAIL, try `services.resolved.settings.Resolve.DNSSEC = "false"`.
- **IPv6.**
  It is requested from the gateway.
  If dual-stack hosts hang, connect with `vpn-connect --disable-ipv6`.

## Troubleshooting

- **Login hangs after the browser says it is done:** the callback did not reach gpauth.

  ```sh
  xdg-mime query default x-scheme-handler/globalprotectcallback   # globalprotect-openconnect-callback.desktop
  ls -l "${TMPDIR:-/tmp}/gpcallback.port"                          # must exist and be yours while gpauth waits
  journalctl --user -t gpcallback -e
  ```

  To finish a stuck login by hand, run `/etc/gpclient/gpcallback.sh 'globalprotectcallback:...'` with the link from the browser.

- **Inspect the HIP report** (use your tunnel address from `ip addr show tun0`):

  ```sh
  /etc/gpclient/hipreport.sh --host-id test --client-ip 10.0.0.1 | xmllint --format -
  ```

- **Verify DNS and routes while connected:** `resolvectl status tun0`, `ip route show dev tun0`.
- **A site hangs in the browser but `curl` works:** the browser uses DNS-over-HTTPS, which bypasses systemd-resolved.
