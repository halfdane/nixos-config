{
  lib,
  fetchurl,
  rustPlatform,
  autoconf,
  automake,
  libtool,
  patch,
  pkg-config,
  libxml2,
  zlib,
  lz4,
  gnutls,
  p11-kit,
  nettle,
  gmp,
  openssl,
  coreutils,
  gawk,
  gnugrep,
  gnused,
  iproute2,
  procps,
  systemd,
}:

# CLI-only build of GlobalProtect-openconnect (gpclient + gpauth), taken from
# the release tarball because it contains the openconnect/libxml2 submodules
# that the github: flake input lacks.
# `--no-default-features` drops the `webview-auth` feature, so neither Tauri
# nor WebKitGTK are built; SAML runs in the external browser instead.
rustPlatform.buildRustPackage rec {
  pname = "globalprotect-openconnect";
  version = "2.6.5";

  src = fetchurl {
    url = "https://github.com/yuezk/GlobalProtect-openconnect/releases/download/v${version}/globalprotect-openconnect-${version}.tar.gz";
    hash = "sha256-VFWbF2BfJ9CtXkjQjkgmBGCZnYgB5ZLctqcqUKuhswg=";
  };

  cargoHash = "sha256-6+x5SRQHIchtkdYZAZl+b28hMCaiQHrp9i3tMsN3DhE=";

  cargoBuildFlags = [
    "-p"
    "gpclient"
    "-p"
    "gpauth"
    "--no-default-features"
  ];
  cargoTestFlags = cargoBuildFlags;

  # crates/openconnect/build.rs runs autoreconf and applies upstream's patches
  # to the bundled openconnect sources.
  nativeBuildInputs = [
    autoconf
    automake
    libtool
    patch
    pkg-config
  ];

  buildInputs = [
    libxml2
    zlib
    lz4
    gnutls
    p11-kit
    nettle
    gmp
    openssl
  ];

  postPatch = ''
    substituteInPlace crates/openconnect/src/vpn_utils.rs \
      --replace-fail /usr/libexec/gpclient/vpnc-script "$out/libexec/gpclient/vpnc-script" \
      --replace-fail /usr/libexec/gpclient/hipreport.sh "$out/libexec/gpclient/hipreport.sh"

    substituteInPlace crates/common/src/constants.rs \
      --replace-fail /usr/bin/gpclient "$out/bin/gpclient" \
      --replace-fail /usr/bin/gpauth "$out/bin/gpauth" \
      --replace-fail /opt/homebrew/ "$out/" \
      --replace-fail /usr/bin/gpservice "$out/bin/gpservice" \
      --replace-fail /usr/bin/gpgui-helper "$out/bin/gpgui-helper" \
      --replace-fail /usr/bin/gpgui "$out/bin/gpgui"
  '';

  postInstall = ''
    install -Dm755 packaging/files/usr/libexec/gpclient/vpnc-script \
      "$out/libexec/gpclient/vpnc-script"
    install -Dm755 packaging/files/usr/libexec/gpclient/hipreport.sh \
      "$out/libexec/gpclient/hipreport.sh"

    # The vpnc-script only takes the systemd-resolved code path (per-link DNS
    # via `resolvectl`) if these absolute paths exist; on NixOS they do not,
    # and it would fall back to rewriting /etc/resolv.conf.
    substituteInPlace "$out/libexec/gpclient/vpnc-script" \
      --replace-fail /usr/bin/resolvectl ${systemd}/bin/resolvectl \
      --replace-fail /usr/bin/busctl ${systemd}/bin/busctl

    # Do not depend on whatever PATH gpclient inherits from sudo: the script
    # needs ip, resolvectl, ps and the usual text tools to set routes and DNS.
    substituteInPlace "$out/libexec/gpclient/vpnc-script" \
      --replace-fail 'PATH=/sbin:/usr/sbin:$PATH' \
        'PATH=${
          lib.makeBinPath [
            coreutils
            gawk
            gnugrep
            gnused
            iproute2
            procps
            systemd
          ]
        }:/sbin:/usr/sbin:$PATH'

    # Upstream's default HIP wrapper (only used when --hip is given without a
    # path) looks for gpclient under /usr/bin.
    substituteInPlace "$out/libexec/gpclient/hipreport.sh" \
      --replace-fail 'LINUX_GPCLIENT_BIN="/usr/bin/gpclient"' "LINUX_GPCLIENT_BIN=\"$out/bin/gpclient\""
  '';

  meta = {
    description = "CLI-only GlobalProtect VPN client using OpenConnect (gpclient, gpauth)";
    homepage = "https://github.com/yuezk/GlobalProtect-openconnect";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "gpclient";
  };
}
