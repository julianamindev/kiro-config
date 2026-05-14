#!/usr/bin/env bash
set -euo pipefail

KIRO_CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIRO_HOME="${HOME}/.kiro"

# Symlinked directories (settings/ is intentionally excluded — see below).
DIRS=(steering agents skills hooks docs)

mkdir -p "${KIRO_HOME}"

for dir in "${DIRS[@]}"; do
  target="${KIRO_HOME}/${dir}"
  source="${KIRO_CONFIG_DIR}/${dir}"

  if [[ -L "${target}" ]]; then
    # Already a symlink — re-point it
    ln -sfn "${source}" "${target}"
    echo "  relinked: ~/.kiro/${dir} -> ${source}"
  elif [[ -d "${target}" ]]; then
    # Real directory — back it up
    mv "${target}" "${target}.bak"
    echo "  backed up: ~/.kiro/${dir} -> ~/.kiro/${dir}.bak"
    ln -sfn "${source}" "${target}"
    echo "  linked:    ~/.kiro/${dir} -> ${source}"
  else
    ln -sfn "${source}" "${target}"
    echo "  linked: ~/.kiro/${dir} -> ${source}"
  fi
done

# settings/ is NOT symlinked — each teammate's ~/.kiro/settings/ stays local
# (preserves personal MCP servers, auth tokens, etc.). Instead, we merge the
# team's mcp.json into the teammate's existing one (preserving their entries).
echo ""
echo "Syncing team MCP servers into ~/.kiro/settings/mcp.json..."
bash "${KIRO_CONFIG_DIR}/scripts/sync-mcp.sh"

echo ""
echo "Next: run ./scripts/personalize.sh to set your project paths."
