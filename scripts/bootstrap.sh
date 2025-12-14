#!/usr/bin/env bash
# Bootstraps a new macOS machine with Homebrew, chezmoi-managed dotfiles, and zinit plugins.
# Usage (with defaults overridden via env or flags):
#   REPO_URL="https://github.com/<user>/<repo>.git" ./bootstrap.sh
#   ./bootstrap.sh --repo https://github.com/<user>/<repo>.git --branch main --force-apply

set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/<user>/<repo>.git}"
BRANCH="${BRANCH:-main}"
NO_BUNDLE=0
NO_ZINIT=0
FORCE_APPLY=0
DRY_RUN=0
USE_SSH=0

log() { printf '[+] %s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }
die() { printf '[x] %s\n' "$*" >&2; exit 1; }

run() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[dry-run] %s\n' "$*"
  else
    eval "$@"
  fi
}

usage() {
  cat <<'EOF'
Bootstrap a fresh macOS machine with Homebrew, chezmoi dotfiles, and zinit.

Flags:
  --repo <url>      Git URL for the chezmoi source repo (default: $REPO_URL)
  --branch <name>   Branch to pull (default: main)
  --ssh             Use SSH protocol for chezmoi init (requires SSH access)
  --no-bundle       Skip Homebrew bundle/install step
  --no-zinit        Skip zinit plugin fetch
  --force-apply     Pass --force to chezmoi apply
  --dry-run         Show commands without executing
  -h, --help        Show this help
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --repo) REPO_URL="$2"; shift 2 ;;
      --branch) BRANCH="$2"; shift 2 ;;
      --ssh) USE_SSH=1; shift ;;
      --no-bundle) NO_BUNDLE=1; shift ;;
      --no-zinit) NO_ZINIT=1; shift ;;
      --force-apply) FORCE_APPLY=1; shift ;;
      --dry-run) DRY_RUN=1; shift ;;
      -h|--help) usage; exit 0 ;;
      *) die "Unknown flag: $1" ;;
    esac
  done
  [[ "$REPO_URL" == https://github.com/<user>/<repo>.git ]] && \
    warn "REPO_URL still placeholder; set REPO_URL or --repo to your dotfiles repo."
}

detect_brew_prefix() {
  if [[ -d "/opt/homebrew" ]]; then
    HOMEBREW_PREFIX="/opt/homebrew"
  else
    HOMEBREW_PREFIX="/usr/local"
  fi
}

ensure_homebrew() {
  if command -v brew >/dev/null 2>&1; then
    log "Homebrew already installed."
    return
  fi
  log "Installing Homebrew..."
  run '/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
}

init_brew_env() {
  detect_brew_prefix
  if [[ -x "$HOMEBREW_PREFIX/bin/brew" ]]; then
    eval "$("$HOMEBREW_PREFIX/bin/brew" shellenv)"
  else
    die "brew binary not found at expected prefix ($HOMEBREW_PREFIX)."
  fi
}

install_base_packages() {
  log "Installing base packages (chezmoi, git)..."
  run "brew update"
  run "brew install git chezmoi"
}

run_brew_bundle() {
  [[ "$NO_BUNDLE" -eq 1 ]] && { log "Skipping brew bundle per flag."; return; }

  local source_path brewfile
  source_path="$(chezmoi source-path 2>/dev/null || true)"

  if [[ -f "$HOME/Brewfile" ]]; then
    brewfile="$HOME/Brewfile"
  elif [[ -n "$source_path" && -f "$source_path/Brewfile" ]]; then
    brewfile="$source_path/Brewfile"
  else
    warn "No Brewfile found; skipping brew bundle."
    return
  fi

  log "Running brew bundle using $brewfile..."
  run "brew bundle --file=\"$brewfile\""
}

apply_chezmoi() {
  [[ -z "$REPO_URL" ]] && die "REPO_URL is empty; provide --repo <url>."

  local protocol_flag=""
  [[ "$USE_SSH" -eq 1 ]] && protocol_flag="--ssh"

  log "Initializing chezmoi from $REPO_URL (branch: $BRANCH)..."
  run "chezmoi init $protocol_flag --branch \"$BRANCH\" \"$REPO_URL\""

  local apply_flags=""
  [[ "$FORCE_APPLY" -eq 1 ]] && apply_flags="--force"

  log "Applying chezmoi state..."
  run "chezmoi apply $apply_flags"
}

setup_zinit() {
  [[ "$NO_ZINIT" -eq 1 ]] && { log "Skipping zinit per flag."; return; }

  local zinit_home="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
  if [[ ! -d "$zinit_home/.git" ]]; then
    log "Cloning zinit to $zinit_home..."
    local zinit_parent
    zinit_parent="$(dirname "$zinit_home")"
    run "mkdir -p \"$zinit_parent\""
    run "git clone https://github.com/zdharma-continuum/zinit.git \"$zinit_home\""
  else
    log "zinit already present."
  fi

  log "Updating zinit plugins..."
  run "zsh -lc 'source \"$zinit_home/zinit.zsh\" && zinit self-update && zinit update --all'"
}

main() {
  parse_args "$@"
  detect_brew_prefix
  ensure_homebrew
  init_brew_env
  install_base_packages
  apply_chezmoi
  run_brew_bundle
  setup_zinit
  log "Bootstrap complete. Open a new shell or run: exec zsh"
}

main "$@"
