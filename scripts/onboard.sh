#!/usr/bin/env bash
# shellcheck shell=bash
# onboard.sh — Idempotent, dry-run-first employee onboarding for HorneroOS.
#
# Layers an organization's store policy, team app manifest, local PluginKit
# extension, and non-intrusive workspace baseline on top of shared upstream
# HorneroOS without forking the OS or overwriting personal layout/theme choices.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
HORNEROCTL_BIN="${HORNEROCTL_BIN:-horneroctl}"

TEAM="base"
MODE="dry-run"
WITH_AGENT_TOOLKIT=0
SKIP_PROFILE=0
SKIP_PLUGIN=0

usage() {
  cat <<'EOF'
Usage: scripts/onboard.sh [options]

Options:
  --team <base|engineering|studio|research>
                        Team manifest overlay to layer after base-workstation.json
                        (default: base)
  --dry-run             Preview all horneroctl actions without mutating state (default)
  --yes                 Apply policy, manifests, local extension, and baseline profile
  --with-agent-toolkit  Also check/setup Hornero Assistant and Agent Toolkit CLI
  --skip-profile        Skip importing/applying profiles/org-base.json
  --skip-plugin         Skip installing/enabling extensions/org-links
  -h, --help            Show this help text

Examples:
  ./scripts/onboard.sh --team engineering --dry-run
  ./scripts/onboard.sh --team studio --yes
EOF
}

die() {
  printf 'onboard: error: %s\n' "$*" >&2
  exit 1
}

log() {
  printf '[onboard] %s\n' "$*"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --team)
      [[ -n ${2:-} ]] || die "--team requires a value (base|engineering|studio|research)"
      TEAM="$2"
      shift 2
      ;;
    --dry-run)
      MODE="dry-run"
      shift
      ;;
    --yes)
      MODE="yes"
      shift
      ;;
    --with-agent-toolkit)
      WITH_AGENT_TOOLKIT=1
      shift
      ;;
    --skip-profile)
      SKIP_PROFILE=1
      shift
      ;;
    --skip-plugin)
      SKIP_PLUGIN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown option: $1 (run with --help)"
      ;;
  esac
done

case "$TEAM" in
  base) TEAM_MANIFEST="" ;;
  engineering) TEAM_MANIFEST="$REPO_ROOT/manifests/engineering-ai.json" ;;
  studio) TEAM_MANIFEST="$REPO_ROOT/manifests/creative-studio.json" ;;
  research) TEAM_MANIFEST="$REPO_ROOT/manifests/data-research.json" ;;
  *) die "invalid --team '$TEAM' (expected: base, engineering, studio, research)" ;;
esac

if ! command -v "$HORNEROCTL_BIN" >/dev/null 2>&1; then
  die "'$HORNEROCTL_BIN' not found on PATH. Run this script on a HorneroOS workstation (or set HORNEROCTL_BIN)."
fi

if ! command -v python3 >/dev/null 2>&1; then
  die "python3 is required to parse policy/hornero-apps-policy.json"
fi

MODE_FLAG="--dry-run"
if [[ $MODE == "yes" ]]; then
  MODE_FLAG="--yes"
fi

log "Starting HorneroOS organization onboarding (team=$TEAM, mode=$MODE)"

# 1. Host & store health diagnostics (non-fatal for headless/TTY sessions).
log "Step 1/5: Checking system and store health (horneroctl doctor / store doctor)"
if ! "$HORNEROCTL_BIN" doctor; then
  log "Warning: horneroctl doctor reported non-passing checks (expected in headless/SSH sessions); continuing."
fi
"$HORNEROCTL_BIN" store doctor

# 2. Apply organization Hornero Apps source policy.
POLICY_FILE="$REPO_ROOT/policy/hornero-apps-policy.json"
[[ -f $POLICY_FILE ]] || die "missing policy file: $POLICY_FILE"

POLICY_RAW="$(python3 - "$POLICY_FILE" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as fh:
    doc = json.load(fh)

print("true" if doc.get("verifiedOnly", False) else "false")
print("true" if doc.get("openSourceOnly", False) else "false")
print(str(doc.get("aurPolicy", "opt-in")))
print(str(doc.get("proprietaryPolicy", "opt-in")))
print(",".join(doc.get("allowedSources", [])))
PY
)"
mapfile -t POLICY_ARGS <<< "$POLICY_RAW"

VERIFIED_ONLY="${POLICY_ARGS[0]}"
OSS_ONLY="${POLICY_ARGS[1]}"
AUR_POLICY="${POLICY_ARGS[2]}"
PROP_POLICY="${POLICY_ARGS[3]}"
ALLOWED_SRCS="${POLICY_ARGS[4]:-}"

log "Step 2/5: Applying Hornero Apps source policy ($MODE_FLAG)"
"$HORNEROCTL_BIN" store policy set \
  --verified-only "$VERIFIED_ONLY" \
  --open-source-only "$OSS_ONLY" \
  --aur-policy "$AUR_POLICY" \
  --proprietary-policy "$PROP_POLICY" \
  --allowed-sources "$ALLOWED_SRCS" \
  "$MODE_FLAG"

# 3. Apply base + optional team application manifests.
BASE_MANIFEST="$REPO_ROOT/manifests/base-workstation.json"
[[ -f $BASE_MANIFEST ]] || die "missing base manifest: $BASE_MANIFEST"

log "Step 3/5: Applying base workstation manifest ($MODE_FLAG)"
"$HORNEROCTL_BIN" store manifest import "$BASE_MANIFEST"
"$HORNEROCTL_BIN" store manifest apply "$BASE_MANIFEST" "$MODE_FLAG"

if [[ -n $TEAM_MANIFEST ]]; then
  [[ -f $TEAM_MANIFEST ]] || die "missing team manifest: $TEAM_MANIFEST"
  log "Step 3b/5: Applying '$TEAM' team manifest ($MODE_FLAG)"
  "$HORNEROCTL_BIN" store manifest import "$TEAM_MANIFEST"
  "$HORNEROCTL_BIN" store manifest apply "$TEAM_MANIFEST" "$MODE_FLAG"
fi

# 4. Install, trust & enable local organization PluginKit extension.
PLUGIN_DIR="$REPO_ROOT/extensions/org-links"
PLUGIN_DEST="${XDG_DATA_HOME:-$HOME/.local/share}/hornero/plugins/org-links"
if [[ $SKIP_PLUGIN -eq 0 ]]; then
  log "Step 4/5: Validating, staging, trusting, and enabling local extension 'org-links' ($MODE_FLAG)"
  "$HORNEROCTL_BIN" plugin validate "$PLUGIN_DIR"
  if [[ -d $PLUGIN_DEST ]]; then
    if [[ $MODE == "yes" ]]; then
      log "Updating existing extension 'org-links' at $PLUGIN_DEST"
      rm -rf "$PLUGIN_DEST"
      "$HORNEROCTL_BIN" plugin install-local "$PLUGIN_DIR" "$MODE_FLAG"
    else
      log "Dry run: would refresh existing extension 'org-links' at $PLUGIN_DEST"
    fi
  else
    "$HORNEROCTL_BIN" plugin install-local "$PLUGIN_DIR" "$MODE_FLAG"
  fi
  if [[ $MODE == "yes" ]]; then
    "$HORNEROCTL_BIN" plugin trust org-links --yes
    "$HORNEROCTL_BIN" plugin enable org-links --yes
  else
    log "Dry run: would run: $HORNEROCTL_BIN plugin trust org-links --yes"
    log "Dry run: would run: $HORNEROCTL_BIN plugin enable org-links --yes"
  fi
else
  log "Step 4/5: Skipped local extension (--skip-plugin)"
fi

# 5. Import and apply baseline profile (power + extensions only; preserves theme/layout/compositor).
PROFILE_FILE="$REPO_ROOT/profiles/org-base.json"
PROFILES_DIR="${HORNERO_PROFILES_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/hornero/profiles}"
if [[ $SKIP_PROFILE -eq 0 ]]; then
  log "Step 5/5: Importing baseline workspace profile 'org-base' ($MODE_FLAG)"
  "$HORNEROCTL_BIN" profile import "$PROFILE_FILE" "$MODE_FLAG"
  if [[ $MODE == "yes" || -f "$PROFILES_DIR/org-base/profile.json" ]]; then
    "$HORNEROCTL_BIN" profile apply org-base --domains power,extensions "$MODE_FLAG"
  else
    log "Dry run: would run: $HORNEROCTL_BIN profile apply org-base --domains power,extensions --yes"
  fi
else
  log "Step 5/5: Skipped workspace profile (--skip-profile)"
fi

# Optional: Hornero Assistant / Agent Toolkit check.
if [[ $WITH_AGENT_TOOLKIT -eq 1 ]]; then
  log "Optional: Checking Hornero Assistant and Agent Toolkit CLI"
  "$HORNEROCTL_BIN" assistant status || true
  "$HORNEROCTL_BIN" assistant setup "$MODE_FLAG" || true
  if command -v agent-toolkit >/dev/null 2>&1; then
    agent-toolkit doctor || true
  else
    log "Note: agent-toolkit CLI is not on PATH yet; see manifests/engineering-ai.json ('agent-toolkit')."
  fi
fi

if [[ $MODE == "dry-run" ]]; then
  log "Dry run complete. Re-run with --yes to apply changes."
else
  log "Onboarding complete for team '$TEAM'."
fi
