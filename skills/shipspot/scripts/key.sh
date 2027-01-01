#!/usr/bin/env bash
# key.sh set|has|forget <host>
# key.sh call <METHOD> <https-url> [<body-file>] [<content-type>] [<header-name>]
# Keys live in the macOS Keychain or the Linux secret service (secret-tool).
# shortcut: keeps keys out of chat and files, not away from other programs running as you.
set -euo pipefail

die() { echo "$*" >&2; exit 1; }

check_host() {
  [[ $1 =~ ^([a-z0-9-]+\.)+[a-z0-9-]+$ ]] || die "Not a plain host name: $1"
}

store() {
  if command -v security >/dev/null; then echo mac
  elif command -v secret-tool >/dev/null; then echo linux
  else die "No system keychain found (macOS Keychain or secret-tool). Not saving keys unencrypted."
  fi
}

lookup() {
  local kind
  kind=$(store)
  if [ "$kind" = mac ]; then security find-generic-password -s shipspot -a "$1" -w 2>/dev/null
  else secret-tool lookup service shipspot host "$1"
  fi
}

action=${1:-}
case $action in
  set | has | forget)
    host=$(printf '%s' "${2:-}" | tr '[:upper:]' '[:lower:]')
    check_host "$host"
    kind=$(store)
    case $action-$kind in
      # -w last makes macOS ask for the key, so it never appears on a command line.
      set-mac) security add-generic-password -U -s shipspot -a "$host" -w ;;
      set-linux) secret-tool store --label="Shipspot key for $host" service shipspot host "$host" ;;
      has-*) if lookup "$host" >/dev/null; then echo saved; else echo missing; exit 1; fi ;;
      forget-mac) security delete-generic-password -s shipspot -a "$host" >/dev/null ;;
      forget-linux) secret-tool clear service shipspot host "$host" ;;
    esac
    ;;
  call)
    method=${2:?method} url=${3:?url} body=${4:-} type=${5:-application/json} header=${6:-Authorization}
    # The host must be followed by /, ? or the end, so "https://good.com@evil.com" is refused.
    pattern='^https://([A-Za-z0-9.-]+)(:443)?([/?][^[:space:]]*)?$'
    [[ $url =~ $pattern ]] || die "Only plain https:// URLs are allowed."
    host=$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]')
    check_host "$host"
    [[ $header =~ ^[A-Za-z0-9-]+$ ]] || die "Bad header name."
    key=$(lookup "$host") || die "No key saved for $host."
    [ -n "$key" ] || die "No key saved for $host."
    if [ "$header" = Authorization ]; then key="Bearer $key"; fi
    args=(-q -sS -g --proto =https -X "$method" -H @- -w '\nHTTP %{http_code}\n')
    if [ -n "$body" ]; then args+=(--data-binary "@$body" -H "Content-Type: $type"); fi
    # printf is built into bash, so the key never shows in the process list.
    printf '%s: %s\n' "$header" "$key" | curl "${args[@]}" "$url"
    ;;
  *) die "usage: key.sh set|has|forget <host>  |  key.sh call <METHOD> <url> [file] [type] [header]" ;;
esac
