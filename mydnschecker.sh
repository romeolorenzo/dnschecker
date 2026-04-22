#!/usr/bin/env bash
set -euo pipefail

# mydnschecker.sh
# Query multiple public DNS resolvers and display answers in a compact table.
# This samples a curated set of resolvers and helps compare DNS visibility
# across different resolver networks.

SCRIPT_NAME=$(basename "$0")
TIMEOUT_BIN=""

if command -v gtimeout >/dev/null 2>&1; then
  TIMEOUT_BIN="gtimeout"
elif command -v timeout >/dev/null 2>&1; then
  TIMEOUT_BIN="timeout"
fi

usage() {
  cat <<USAGE
Usage:
  $SCRIPT_NAME <domain> [record_type]
  $SCRIPT_NAME --list
  $SCRIPT_NAME --help

Examples:
  $SCRIPT_NAME example.com
  $SCRIPT_NAME example.com A
  $SCRIPT_NAME example.com AAAA
  $SCRIPT_NAME example.com MX
  $SCRIPT_NAME example.com TXT

Notes:
  - Requires: dig
  - This samples well-known public resolvers, it does not prove full global propagation.
  - On macOS, install coreutils if you want per-query timeout support:
      brew install coreutils
USAGE
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Error: required command not found: $1" >&2
    exit 1
  fi
}

trim() {
  awk '{$1=$1; print}'
}

run_with_timeout() {
  if [[ -n "$TIMEOUT_BIN" ]]; then
    "$TIMEOUT_BIN" 6 "$@"
  else
    "$@"
  fi
}

# label|resolver_ip|region
RESOLVERS=(
  "Google-US-1|8.8.8.8|United States"
  "Google-US-2|8.8.4.4|United States"
  "Cloudflare-1|1.1.1.1|Global Anycast"
  "Cloudflare-2|1.0.0.1|Global Anycast"
  "Quad9-1|9.9.9.9|Global Anycast"
  "Quad9-2|149.112.112.112|Global Anycast"
  "OpenDNS-1|208.67.222.222|United States"
  "OpenDNS-2|208.67.220.220|United States"
  "AdGuard-1|94.140.14.14|Europe/Global"
  "AdGuard-2|94.140.15.15|Europe/Global"
  "CleanBrowsing-1|185.228.168.9|Europe/Global"
  "CleanBrowsing-2|185.228.169.9|Europe/Global"
  "DNS.SB-1|185.222.222.222|Europe/Global"
  "DNS.SB-2|45.11.45.11|Europe/Global"
  "AliDNS|223.5.5.5|China"
  "AliDNS-2|223.6.6.6|China"
)

list_resolvers() {
  printf '%-18s %-16s %s\n' "Resolver" "IP" "Region"
  printf '%-18s %-16s %s\n' "--------" "--" "------"
  for entry in "${RESOLVERS[@]}"; do
    IFS='|' read -r label ip region <<< "$entry"
    printf '%-18s %-16s %s\n' "$label" "$ip" "$region"
  done
}

query_dns() {
  local name=$1
  local rtype=$2
  local resolver=$3

  local output
  if ! output=$(run_with_timeout dig @"$resolver" "$name" "$rtype" +time=3 +tries=1 +short 2>/dev/null | sed '/^$/d' | tr '\n' ';' | sed 's/;$//'); then
    echo "TIMEOUT/ERROR"
    return 0
  fi

  if [[ -z "$output" ]]; then
    echo "NOANSWER"
  else
    echo "$output"
  fi
}

main() {
  if [[ ${1:-} == "--help" || ${1:-} == "-h" ]]; then
    usage
    exit 0
  fi

  if [[ ${1:-} == "--list" ]]; then
    list_resolvers
    exit 0
  fi

  if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage >&2
    exit 1
  fi

  require_cmd dig

  local domain=$1
  local rtype=${2:-A}
  rtype=$(printf '%s' "$rtype" | tr '[:lower:]' '[:upper:]')

  printf '\nQuerying: %s\n' "$domain"
  printf 'Record : %s\n\n' "$rtype"
  printf '%-18s %-16s %-18s %s\n' "Resolver" "IP" "Region" "Answer"
  printf '%-18s %-16s %-18s %s\n' "--------" "--" "------" "------"

  for entry in "${RESOLVERS[@]}"; do
    IFS='|' read -r label ip region <<< "$entry"
    answer=$(query_dns "$domain" "$rtype" "$ip" | trim)
    printf '%-18s %-16s %-18s %s\n' "$label" "$ip" "$region" "$answer"
  done

  cat <<'NOTE'

Interpretation:
  - Matching answers across many resolvers usually means the record is widely visible.
  - Different answers may indicate cached old data, split-horizon DNS, geo-DNS, or active rollout.
  - NOANSWER means the resolver returned no result for that record type.
  - TIMEOUT/ERROR means the resolver could not be reached from your network.
NOTE
}

main "$@"
