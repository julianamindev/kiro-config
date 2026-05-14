#!/usr/bin/env bash
# Merges the team's settings/mcp.json into ~/.kiro/settings/mcp.json.
#
# - Existing servers preserved (user's config wins for same-named keys)
# - Team's servers added if missing
# - Idempotent: safe to run repeatedly
# - Handles legacy symlink installs from older setup.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_MCP="${REPO_DIR}/settings/mcp.json"
USER_SETTINGS="${HOME}/.kiro/settings"
USER_MCP="${USER_SETTINGS}/mcp.json"

# --- Convert legacy symlink to real directory ---
# Older setup.sh symlinked ~/.kiro/settings → repo/settings, which clobbered
# personal MCP config. Convert to a real directory and restore from .bak if
# present.
if [[ -L "${USER_SETTINGS}" ]]; then
  rm "${USER_SETTINGS}"
  mkdir -p "${USER_SETTINGS}"
  if [[ -f "${USER_SETTINGS}.bak/mcp.json" ]]; then
    cp "${USER_SETTINGS}.bak/mcp.json" "${USER_MCP}"
    echo "  restored: ~/.kiro/settings/mcp.json from ~/.kiro/settings.bak"
  fi
  if [[ -f "${USER_SETTINGS}.bak/cli.json" ]]; then
    cp "${USER_SETTINGS}.bak/cli.json" "${USER_SETTINGS}/cli.json"
    echo "  restored: ~/.kiro/settings/cli.json from ~/.kiro/settings.bak"
  fi
  echo "  converted ~/.kiro/settings from symlink to real directory"
fi

mkdir -p "${USER_SETTINGS}"

# --- First-time install: copy team's mcp.json verbatim ---
if [[ ! -f "${USER_MCP}" ]]; then
  cp "${REPO_MCP}" "${USER_MCP}"
  echo "  installed: ~/.kiro/settings/mcp.json with team servers"
  exit 0
fi

# --- Idempotency check: any team servers missing from user's? ---
TEAM_SERVERS="$(jq -r '.mcpServers | keys[]' "${REPO_MCP}" | sort)"
EXISTING_SERVERS="$(jq -r '.mcpServers | keys[]' "${USER_MCP}" | sort)"
ADDED="$(comm -23 <(echo "${TEAM_SERVERS}") <(echo "${EXISTING_SERVERS}"))"

if [[ -z "${ADDED}" ]]; then
  echo "  ~/.kiro/settings/mcp.json — already has all team servers, nothing to add"
  exit 0
fi

# --- Merge: team's servers as base, user's wins for same-named keys ---
# jq's + operator on objects: shallow merge, right side wins. So:
#   ($team + $existing) means "start with team, overlay user's"
#   → Same-named server: user's value preserved
#   → Team-only server: added
#   → User-only server: preserved
tmp="$(mktemp)"
jq -s '.[0].mcpServers as $team | .[1].mcpServers as $existing |
       { mcpServers: ($team + $existing) }' \
  "${REPO_MCP}" "${USER_MCP}" > "${tmp}" && mv "${tmp}" "${USER_MCP}"

echo "  added to ~/.kiro/settings/mcp.json: $(echo "${ADDED}" | tr '\n' ' ')"
