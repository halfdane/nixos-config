{ config, lib, pkgs, ... }:

let
  cfg = config.programs.globalprotect-openconnect;

  hipReportScript = pkgs.writeScript "globalprotect-openconnect-hipreport.sh" (
    lib.replaceStrings
      [ "@PATH@" ]
      [
        (lib.makeBinPath [
          pkgs.coreutils
          pkgs.cryptsetup
          pkgs.gawk
          pkgs.getent
          pkgs.gnugrep
          pkgs.gnused
          pkgs.iproute2
          pkgs.nftables
          pkgs.systemd
          pkgs.util-linux
        ])
      ]
      (builtins.readFile ./globalprotect-openconnect/hipreport.sh)
  );

  hipReportWrapper = pkgs.writeShellScript "globalprotect-openconnect-hipreport" ''
    export GPCLIENT_HIP_USERNAME=${lib.escapeShellArg cfg.hipUserName}
    exec ${pkgs.runtimeShell} ${hipReportScript} "$@"
  '';

  callbackHandler = pkgs.writeShellScript "globalprotect-openconnect-callback" ''
    set -u
    fail() {
      ${pkgs.util-linux}/bin/logger -t gpcallback -p user.err -- "$1" || true
      echo "gpcallback: $1" >&2
      exit 1
    }

    callback_uri="''${1:-}"
    case "$callback_uri" in
      globalprotectcallback:*) ;;
      *) fail "argument is not a globalprotectcallback: URI" ;;
    esac

    port_file="''${TMPDIR:-/tmp}/gpcallback.port"
    [ -f "$port_file" ] && [ ! -L "$port_file" ] && [ -O "$port_file" ] \
      || fail "$port_file missing, not a regular file or not owned by $(id -un); is gpauth waiting?"
    port=""
    IFS= read -r port < "$port_file" || true
    case "$port" in
      ""|*[!0-9]*) fail "invalid port in $port_file" ;;
    esac
    [ "$port" -gt 0 ] && [ "$port" -le 65535 ] || fail "port out of range in $port_file"

    exec 3<>"/dev/tcp/127.0.0.1/$port" \
      || fail "cannot connect to gpauth on 127.0.0.1:$port (stale $port_file? restart vpn-connect)"
    printf '%s' "$callback_uri" >&3 || fail "failed to send auth data to gpauth"
    exec 3>&-
  '';

  callbackDesktopItem = pkgs.makeDesktopItem {
    name = "globalprotect-openconnect-callback";
    desktopName = "GlobalProtect OpenConnect SSO callback";
    exec = "/etc/gpclient/gpcallback.sh %u";
    mimeTypes = [ "x-scheme-handler/globalprotectcallback" ];
    noDisplay = true;
    terminal = false;
  };

  vpn-connect = pkgs.writeShellApplication {
    name = "vpn-connect";
    runtimeInputs = [ cfg.package pkgs.coreutils ];
    text = ''
      sudo -v
      echo "Starting SAML login via browser..."
      gpauth ${lib.escapeShellArg cfg.gateway} --gateway --browser=default \
        | sudo gpclient connect ${lib.escapeShellArg cfg.gateway} \
            --as-gateway --cookie-on-stdin \
            --hip=/etc/gpclient/hipreport.sh "$@"
    '';
  };

  vpn-disconnect = pkgs.writeShellApplication {
    name = "vpn-disconnect";
    runtimeInputs = [ cfg.package ];
    text = ''
      sudo gpclient disconnect "$@"
    '';
  };
in
{
  options.programs.globalprotect-openconnect = {
    enable = lib.mkEnableOption "CLI-only GlobalProtect client using OpenConnect";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../pkgs/globalprotect-openconnect.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ../pkgs/globalprotect-openconnect.nix { }";
      description = "The globalprotect-openconnect package providing gpclient and gpauth.";
    };

    gateway = lib.mkOption {
      type = lib.types.strMatching "[A-Za-z0-9.-]+";
      example = "vpn.example.com";
      description = "GlobalProtect gateway that vpn-connect authenticates and connects to.";
    };

    hipUserName = lib.mkOption {
      type = lib.types.str;
      default = "";
      example = "jane.doe@example.com";
      description = "User name embedded in the generated HIP report.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.hipUserName != "";
        message = "programs.globalprotect-openconnect.hipUserName must be set; the HIP report refuses to run without it.";
      }
      {
        assertion = config.services.resolved.enable;
        message = "programs.globalprotect-openconnect relies on systemd-resolved: the vpnc-script registers the tunnel's resolvers per link via resolvectl.";
      }
    ];

    environment.systemPackages = [
      cfg.package
      callbackDesktopItem
      vpn-connect
      vpn-disconnect
    ];

    environment.etc."gpclient/hipreport.sh" = {
      mode = "0555";
      source = hipReportWrapper;
    };

    environment.etc."gpclient/gpcallback.sh" = {
      mode = "0555";
      source = callbackHandler;
    };

    xdg.mime.defaultApplications."x-scheme-handler/globalprotectcallback" =
      "globalprotect-openconnect-callback.desktop";
  };
}
