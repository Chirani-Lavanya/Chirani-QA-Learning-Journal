
#!/usr/bin/env bash
# Shared GreenChit test environment.
# No passwords or tokens are stored in this file.

set -euo pipefail

API_BASE="${API_BASE:-http://localhost:3000/api}"

require_command() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "ERROR: Required command not found: $1" >&2
    return 1
  }
}

check_dependencies() {
  require_command curl
  require_command jq
  require_command grep
  require_command tr
  require_command cut
}

get_token() {
  local username="$1"
  local password="$2"

  curl -fsS -X POST "$API_BASE/auth/login" \
    -H "Content-Type: application/json" \
    --data "$(jq -n \
      --arg username "$username" \
      --arg password "$password" \
      '{username: $username, password: $password}')" |
    jq -er '.access_token'
}

api_request() {
  # Usage: api_request METHOD URL TOKEN [JSON_BODY]
  local method="$1"
  local url="$2"
  local token="$3"
  local body="${4:-}"
  local headers_file="${TMP_HEADERS:-/tmp/greenchit-headers.$$}"
  local response_file="${TMP_BODY:-/tmp/greenchit-body.$$}"
  local status

  if [[ -n "$body" ]]; then
    status=$(curl -sS -X "$method" "$url" \
      -H "Authorization: Bearer $token" \
      -H "Content-Type: application/json" \
      -D "$headers_file" \
      -o "$response_file" \
      -w '%{http_code}' \
      --data "$body")
  else
    status=$(curl -sS -X "$method" "$url" \
      -H "Authorization: Bearer $token" \
      -D "$headers_file" \
      -o "$response_file" \
      -w '%{http_code}')
  fi

  printf '%s\n' "$status"

  echo "x-request-id: $(grep -i '^x-request-id:' "$headers_file" |
    tail -1 | tr -d '\r' | cut -d' ' -f2-)" >&2

  cat "$response_file" >&2
}
