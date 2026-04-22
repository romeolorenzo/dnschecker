#!/usr/bin/env bash
set -euo pipefail

SCRIPT_NAME=$(basename "$0")
TIMEOUT_BIN=""

if command -v gtimeout >/dev/null 2>&1; then
  TIMEOUT_BIN="gtimeout"
elif command -v timeout >/dev/null 2>&1; then
  TIMEOUT_BIN="timeout"
fi

usage() {
  echo "Usage: $SCRIPT_NAME <domain> [record_type]"
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Missing required command: $1"
    exit 1
  }
}

run_with_timeout() {
  if [[ -n "$TIMEOUT_BIN" ]]; then
    "$TIMEOUT_BIN" 6 "$@"
  else
    "$@"
  fi
}

RESOLVERS=(
  # Google
  "Google-US-1|8.8.8.8|United States"
  "Google-US-2|8.8.4.4|United States"

  # Cloudflare
  "Cloudflare-1|1.1.1.1|Global Anycast"
  "Cloudflare-2|1.0.0.1|Global Anycast"

  # Quad9
  "Quad9-1|9.9.9.9|Global Anycast"
  "Quad9-2|149.112.112.112|Global Anycast"

  # OpenDNS (Cisco)
  "OpenDNS-1|208.67.222.222|United States"
  "OpenDNS-2|208.67.220.220|United States"

  # AdGuard
  "AdGuard-1|94.140.14.14|Europe/Global"
  "AdGuard-2|94.140.15.15|Europe/Global"

  # CleanBrowsing
  "CleanBrowsing-1|185.228.168.9|Europe/Global"
  "CleanBrowsing-2|185.228.169.9|Europe/Global"

  # DNS.SB
  "DNS.SB-1|185.222.222.222|Europe"
  "DNS.SB-2|45.11.45.11|Europe"

  # AliDNS (China)
  "AliDNS-1|223.5.5.5|China"
  "AliDNS-2|223.6.6.6|China"

  # Yandex (Russia)
  "Yandex-1|77.88.8.8|Russia"
  "Yandex-2|77.88.8.1|Russia"

  # Neustar / UltraDNS
  "Neustar-1|64.6.64.6|United States"
  "Neustar-2|64.6.65.6|United States"

  # Level3 / CenturyLink
  "Level3-1|4.2.2.1|United States"
  "Level3-2|4.2.2.2|United States"

  # Comodo Secure DNS
  "Comodo-1|8.26.56.26|United States"
  "Comodo-2|8.20.247.20|United States"

  # Alternate DNS
  "AlternateDNS-1|76.76.19.19|United States"
  "AlternateDNS-2|76.223.122.150|United States"
)

query_dns() {
  local name=$1
  local rtype=$2
  local resolver=$3

  local output
  if ! output=$(run_with_timeout dig @"$resolver" "$name" "$rtype" +time=3 +tries=1 +short 2>/dev/null | sed '/^$/d' | tr '\n' ';' | sed 's/;$//'); then
    echo "TIMEOUT/ERROR"
    return 0
  fi

  [[ -z "$output" ]] && echo "NOANSWER" || echo "$output"
}

main() {
  [[ $# -lt 1 || $# -gt 2 ]] && usage && exit 1

  require_cmd dig

  local domain=$1
  local rtype=${2:-A}
  rtype=$(echo "$rtype" | tr '[:lower:]' '[:upper:]')

  echo
  echo "Querying: $domain"
  echo "Record : $rtype"
  echo

  printf '%-18s %-16s %-18s %-6s %s\n' "Resolver" "IP" "Region" "Type" "Answer"
  printf '%-18s %-16s %-18s %-6s %s\n' "--------" "--" "------" "----" "------"

  for entry in "${RESOLVERS[@]}"; do
    IFS='|' read -r label ip region <<< "$entry"

    answer=$(query_dns "$domain" "$rtype" "$ip")

    printf '%-18s %-16s %-18s %-6s %s\n' "$label" "$ip" "$region" "$rtype" "$answer"
  done
}

main "$@"
