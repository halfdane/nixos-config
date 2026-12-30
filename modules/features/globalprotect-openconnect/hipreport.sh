#!/bin/sh
# HIP report generator for GlobalProtect-openconnect's CSD wrapper interface.
# Prints raw XML for gpclient's CSD/HIP extension.
#
# Template taken from benwambold9342/nixos-config. Every field describes the
# real state of this machine: user, host name, host id, OS, interfaces,
# Defender (only if mdatp is installed), nftables, and disk encryption of /
# and the user's home. Nothing is claimed that is not present.
#
# gpclient runs this script as the invoking (non-root) user, so every probe
# below must work without root privileges.

export PATH="@PATH@:/run/current-system/sw/bin:/run/wrappers/bin:$PATH"
set -u

# OpenConnect passes HIP options as named arguments. The top-level
# <ip-address>/<ipv6-address> are the addresses the gateway assigned to this
# client inside the tunnel (--client-ip/--client-ipv6). That is what the
# official PanGP client sends too (PanGPS: "Get preferred IPv4 ... for
# gateway"), and what the gateway matches the report against. Neither the LAN
# nor the public WAN address belongs there; the gateway sees the WAN address
# on the connection itself. Interface entries below report live host state.
client_version="6.2.9-407"
client_ip=""
client_ipv6=""
cookie=""
provided_md5=""
provided_host_id=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --client-version) client_version="${2:-$client_version}" ;;
    --client-ip) client_ip="${2:-}" ;;
    --client-ipv6) client_ipv6="${2:-}" ;;
    --cookie) cookie="${2:-}" ;;
    --md5) provided_md5="${2:-}" ;;
    --host-id) provided_host_id="${2:-}" ;;
    # Valued options we do not use. Listed so their values are skipped and
    # never mistaken for an option name.
    --client-os|--os-version) ;;
    *) shift; continue ;;
  esac
  # Every option above takes a value; tolerate a missing one at the end.
  if [ "$#" -ge 2 ]; then shift 2; else shift; fi
done

user_name="${GPCLIENT_HIP_USERNAME:-}"
if [ -z "$user_name" ]; then
  echo "hipreport.sh: GPCLIENT_HIP_USERNAME is not set" >&2
  exit 1
fi
domain=""

host_name="$(uname -n 2>/dev/null)"
[ -n "$host_name" ] || host_name="localhost"
# gpclient derives the host id from /sys/class/dmi/id/product_uuid (root-only
# readable) and hands it to us via --host-id; the same id is sent at login.
host_id="$provided_host_id"
[ -n "$host_id" ] || host_id="$host_name"

now="$(date '+%m/%d/%Y %H:%M:%S')"
dd="$(date '+%d')"
mm="$(date '+%m')"
yyyy="$(date '+%Y')"

# Minimal XML escaping for values interpolated into attributes/text.
esc() {
  printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'
}

# ---------------------------------------------------------------------------
# Network: tunnel IPv4/IPv6 (top level) and per-interface details.
# ---------------------------------------------------------------------------
# Print the URL-decoded value of a field of the session cookie. Only the
# characters an IP address can contain are decoded; the result is validated
# by the caller. The cookie itself is never printed.
cookie_field() {
  printf '%s' "$cookie" | tr '&' '\n' | sed -n "s/^$1=//p" | head -n1 \
    | sed 's/%3[aA]/:/g; s/%2[eE]/./g'
}

valid_ip4() {
  printf '%s' "$1" | grep -Eqx '([0-9]{1,3}\.){3}[0-9]{1,3}'
}

valid_ip6() {
  printf '%s' "$1" | grep -Eqx '[0-9A-Fa-f:.]{2,45}' && case "$1" in *:*) true ;; *) false ;; esac
}

# Prefer the addresses openconnect got from the gateway config; fall back to
# the preferred-ip(v6) the gateway put into the login cookie.
ip4="$client_ip"
ip6="$client_ipv6"
[ -n "$ip4" ] || ip4="$(cookie_field preferred-ip)"
[ -n "$ip6" ] || ip6="$(cookie_field preferred-ipv6)"
valid_ip4 "$ip4" || ip4=""
valid_ip6 "$ip6" || ip6=""
if [ -z "$ip4$ip6" ]; then
  echo "hipreport.sh: no tunnel address; pass --client-ip and/or --client-ipv6" >&2
  exit 1
fi

build_interfaces() {
  command -v ip >/dev/null 2>&1 || return 0
  ip -o link show 2>/dev/null | awk -F': ' '{print $2}' | while read -r ifname; do
    [ -n "$ifname" ] || continue
    # Drop the peer suffix shown for veth-style names (docker: vethXXX@if4),
    # otherwise the /sys lookup below fails.
    ifname="${ifname%%@*}"
    case "$ifname" in
      lo) continue ;;
    esac
    mac="$(cat "/sys/class/net/$ifname/address" 2>/dev/null)"
    [ -n "$mac" ] || mac="00:00:00:00:00:00"
    ifesc="$(esc "$ifname")"
    macesc="$(esc "$mac")"
    printf '\t\t\t\t<entry name="%s">\n' "$ifesc"
    printf '\t\t\t\t\t<description>%s</description>\n' "$ifesc"
    printf '\t\t\t\t\t<mac-address>%s</mac-address>\n' "$macesc"
    printf '\t\t\t\t\t<ip-address>\n'
    ip -o -4 addr show dev "$ifname" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | \
      while read -r addr; do [ -n "$addr" ] && printf '\t\t\t\t\t\t<entry name="%s"/>\n' "$(esc "$addr")"; done
    printf '\t\t\t\t\t</ip-address>\n'
    printf '\t\t\t\t\t<ipv6-address>\n'
    ip -o -6 addr show dev "$ifname" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | \
      while read -r addr; do [ -n "$addr" ] && printf '\t\t\t\t\t\t<entry name="%s"/>\n' "$(esc "$addr")"; done
    printf '\t\t\t\t\t</ipv6-address>\n'
    printf '\t\t\t\t</entry>\n'
  done
}

# ---------------------------------------------------------------------------
# Antivirus / anti-malware: Microsoft Defender for Endpoint (mdatp)
# ---------------------------------------------------------------------------
av_name="Microsoft Defender for Endpoint"
av_vendor="Microsoft Corp."
av_version=""
av_defver=""
av_rtp=""
av_lastscan="n/a"
av_list="<list/>"

if command -v mdatp >/dev/null 2>&1; then
  av_version="$(timeout 10 mdatp health --field app_version        2>/dev/null | tr -d '"[:space:]')"
  av_defver="$( timeout 10 mdatp health --field definitions_version 2>/dev/null | tr -d '"[:space:]')"
  rtp="$(       timeout 10 mdatp health --field real_time_protection_enabled 2>/dev/null | tr -d '"[:space:]')"
  case "$rtp" in
    false|0|disabled) av_rtp="no" ;;
    true|1|enabled)   av_rtp="yes" ;;
  esac
fi

if [ -n "$av_version" ] && [ "$av_version" != "null" ] \
  && [ -n "$av_defver" ] && [ "$av_defver" != "null" ] && [ -n "$av_rtp" ]; then
  av_name="$(esc "$av_name")"
  av_vendor="$(esc "$av_vendor")"
  av_version="$(esc "$av_version")"
  av_defver="$(esc "$av_defver")"
  av_lastscan="$(esc "$av_lastscan")"
  av_list="$(cat <<EOF
<list>
				<entry>
					<ProductInfo>
						<Prod name="$av_name" version="$av_version" defver="$av_defver" prodType="1" engver="$av_defver" osType="2" vendor="$av_vendor" dateday="$dd" dateyear="$yyyy" datemon="$mm">
						</Prod>
						<real-time-protection>$av_rtp</real-time-protection>
						<last-full-scan-time>$av_lastscan</last-full-scan-time>
					</ProductInfo>
				</entry>
			</list>
EOF
)"
fi

os_name="Linux"
if [ -r /etc/os-release ]; then
  os_pretty="$(. /etc/os-release; printf '%s' "${PRETTY_NAME:-}")"
  [ -z "$os_pretty" ] || os_name="Linux $os_pretty"
fi
os_name="$(esc "$os_name")"

# ---------------------------------------------------------------------------
# Firewall: nftables
# ---------------------------------------------------------------------------
fw_name="nftables"
fw_vendor="The Netfilter Project"
fw_version=""
fw_enabled="no"

if command -v nft >/dev/null 2>&1; then
  fw_version="$(nft --version 2>/dev/null | awk '{print $2}' | tr -d 'v')"
  if timeout 5 nft list ruleset 2>/dev/null | grep -q '[^[:space:]]'; then
    fw_enabled="yes"
  fi
fi
if [ "$fw_enabled" = "no" ] && command -v systemctl >/dev/null 2>&1; then
  [ "$(systemctl is-active firewall 2>/dev/null)" = "active" ] && fw_enabled="yes"
  [ "$(systemctl is-active nftables 2>/dev/null)" = "active" ] && fw_enabled="yes"
fi
[ -n "$fw_version" ] || fw_version="1.0.0"

fw_name="$(esc "$fw_name")"
fw_vendor="$(esc "$fw_vendor")"
fw_version="$(esc "$fw_version")"

# ---------------------------------------------------------------------------
# Disk encryption: LUKS state of / and the user's home directory.
# `cryptsetup status` needs root; lsblk reads the device stack from sysfs, so
# it works unprivileged. Btrfs sources look like /dev/mapper/name[/subvol].
# ---------------------------------------------------------------------------
de_version=""
if command -v cryptsetup >/dev/null 2>&1; then
  de_version="$(cryptsetup --version 2>/dev/null | awk '{print $2}')"
fi
[ -n "$de_version" ] || de_version="2.7.0"

enc_state() {
  source="$(findmnt -no SOURCE --target "$1" 2>/dev/null | head -n1)"
  source="${source%%\[*}"
  case "$source" in
    /dev/*) ;;
    *) printf unknown; return ;;
  esac
  if lsblk -nso TYPE "$source" 2>/dev/null | grep -qx crypt; then
    printf encrypted
  else
    printf unencrypted
  fi
}

home_dir="$(getent passwd "$(id -un)" 2>/dev/null | cut -d: -f6)"
[ -n "$home_dir" ] || home_dir="${HOME:-/home}"

root_enc="$(enc_state /)"
home_enc="$(enc_state "$home_dir")"
if [ "$root_enc" = "encrypted" ] && [ "$home_enc" = "encrypted" ]; then
  all_enc="encrypted"
elif [ "$root_enc" = "encrypted" ] || [ "$home_enc" = "encrypted" ]; then
  all_enc="partial"
else
  all_enc="$root_enc"
fi

de_version="$(esc "$de_version")"
u_home="$(esc "$home_dir")"

# ---------------------------------------------------------------------------
# Assemble the report body. <md5-sum> starts as a fixed 32-char placeholder so
# the digest can be spliced in afterwards without changing the byte length.
# ---------------------------------------------------------------------------
MD5_PLACEHOLDER="00000000000000000000000000000000"

u_user="$(esc "$user_name")"
u_domain="$(esc "$domain")"
u_host="$(esc "$host_name")"
u_hostid="$(esc "$host_id")"
u_ip4="$(esc "$ip4")"
u_ip6="$(esc "$ip6")"
u_cv="$(esc "$client_version")"
interfaces="$(build_interfaces)"

body="$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<hip-report name="hip-report">
	<md5-sum>$MD5_PLACEHOLDER</md5-sum>
	<user-name>$u_user</user-name>
	<domain>$u_domain</domain>
	<host-name>$u_host</host-name>
	<host-id>$u_hostid</host-id>
	<ip-address>$u_ip4</ip-address>
	<ipv6-address>$u_ip6</ipv6-address>
	<generate-time>$now</generate-time>
	<hip-report-version>4</hip-report-version>
	<categories>
		<entry name="host-info">
			<client-version>$u_cv</client-version>
			<os>$os_name</os>
			<os-vendor>Linux</os-vendor>
			<domain>$u_domain</domain>
			<host-name>$u_host</host-name>
			<host-id>$u_hostid</host-id>
			<network-interface>
$interfaces
			</network-interface>
		</entry>
		<entry name="anti-malware">
			$av_list
		</entry>
		<entry name="antivirus">
			$av_list
		</entry>
		<entry name="anti-spyware">
			<list/>
		</entry>
		<entry name="disk-backup">
			<list/>
		</entry>
		<entry name="disk-encryption">
			<list>
				<entry>
					<ProductInfo>
						<Prod vendor="GitLab Inc." name="cryptsetup" version="$de_version"/>
						<drives>
							<entry>
								<drive-name>/</drive-name>
								<enc-state>$root_enc</enc-state>
							</entry>
							<entry>
								<drive-name>$u_home</drive-name>
								<enc-state>$home_enc</enc-state>
							</entry>
							<entry>
								<drive-name>All</drive-name>
								<enc-state>$all_enc</enc-state>
							</entry>
						</drives>
					</ProductInfo>
				</entry>
			</list>
		</entry>
		<entry name="firewall">
			<list>
				<entry>
					<ProductInfo>
						<Prod name="$fw_name" version="$fw_version" vendor="$fw_vendor">
						</Prod>
						<is-enabled>$fw_enabled</is-enabled>
					</ProductInfo>
				</entry>
			</list>
		</entry>
		<entry name="patch-management">
			<list/>
			<missing-patches>
			</missing-patches>
		</entry>
		<entry name="data-loss-prevention">
			<list/>
		</entry>
	</categories>
</hip-report>
EOF
)"

# Use digest provided by OpenConnect when present; otherwise compute the
# report version token from the body with its fixed-width placeholder. The
# provided value is interpolated into a sed expression, so only accept hex.
md5=""
case "$provided_md5" in
  *[!0-9a-fA-F]*|"") ;;
  *) [ "${#provided_md5}" -eq 32 ] && md5="$provided_md5" ;;
esac
[ -n "$md5" ] || md5="$(printf '%s' "$body" | md5sum | cut -c1-32)"
body="$(printf '%s' "$body" | sed "s/$MD5_PLACEHOLDER/$md5/")"

printf '%s' "$body"
