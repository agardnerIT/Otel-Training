#!/usr/bin/env bash
# wire-opencode-path.sh — put the opencode⇄git helper scripts on PATH for every
# interactive shell (ISI-8029 / A1).
#
# The docs (docs-site/setup.md §3, docs-site/module-1.md M1 one-time setup) tell
# the attendee the Gitea helpers — gitea-token.sh, clone-casino.sh, gitea-pr.sh,
# verify-opencode-git.sh, all under gitops/opencode/ — are "already on your
# PATH" and to run them bare. Make that TRUE.
#
# Why its own script instead of the ISI-7711 block in postStart.sh: that block
# only appends the `export PATH=...` line AFTER `create-cluster.sh ||
# { exit 0; }`, and only when a Gitea token already exists. On a fresh localhost
# devcontainer whose cluster bring-up hiccups — or before a token is minted —
# postStart exits early and the helpers never land on PATH, exactly the gap
# Adam hit (GH #177). This block is standalone, runs EARLY at create AND start,
# and is decoupled from both cluster health and the token mint, so the helpers
# are callable the moment the first terminal opens.
#
# Idempotent (marker-guarded) and non-fatal. Safe to run repeatedly.
#
# Usage: wire-opencode-path.sh [REPO_ROOT]
#   REPO_ROOT defaults to two levels up from this script.
set -euo pipefail

_script_dir="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
_repo_root="${1:-$(cd "$_script_dir/../.." && pwd)}"
_opencode_dir="$_repo_root/gitops/opencode"
_bashrc="${HOME:-/home/vscode}/.bashrc"
_marker="# >>> otel-training opencode helpers on PATH (ISI-8029) >>>"

log() { echo "==> $*"; }

if [ ! -d "$_opencode_dir" ]; then
  log "WARN: $_opencode_dir not found — skipping PATH wiring (non-fatal)."
  exit 0
fi

# Append the dedicated marker block once. Guarded so repeated bootstraps (and
# the postStart re-run on every resume) never duplicate it.
if [ -w "$(dirname "$_bashrc")" ] && ! grep -qF "$_marker" "$_bashrc" 2>/dev/null; then
  log "adding gitops/opencode helpers to PATH in $_bashrc"
  {
    echo ""
    echo "$_marker"
    echo "# Make the opencode⇄git helper scripts callable bare, as the docs state."
    echo "case \":\$PATH:\" in"
    echo "  *\":$_opencode_dir:\"*) ;;"
    echo "  *) export PATH=\"$_opencode_dir:\$PATH\" ;;"
    echo "esac"
    echo "# <<< otel-training opencode helpers on PATH (ISI-8029) <<<"
  } >> "$_bashrc" || log "WARN: could not write $_bashrc (non-fatal)."
fi
