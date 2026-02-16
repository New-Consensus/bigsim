#!/usr/bin/env bash
# setup-hetzner.sh — One-time setup for Hetzner Cloud burst compute
# Installs hcloud CLI, configures API token, creates & uploads SSH key
set -euo pipefail

# ── Colors ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

info()  { echo -e "${BLUE}ℹ${NC}  $*"; }
ok()    { echo -e "${GREEN}✓${NC}  $*"; }
warn()  { echo -e "${YELLOW}⚠${NC}  $*"; }
err()   { echo -e "${RED}✗${NC}  $*" >&2; }
header(){ echo -e "\n${BOLD}${CYAN}── $* ──${NC}\n"; }

SSH_KEY_PATH="$HOME/.ssh/crashlab-cloud"
TOKEN_FILE="$HOME/.config/hcloud/hetzner-token"
HCLOUD_SSH_KEY_NAME="crashlab-cloud"

# ── 1. Install hcloud CLI ──────────────────────────────────────────────────
header "hcloud CLI"

if command -v hcloud &>/dev/null; then
    ok "hcloud already installed: $(hcloud version)"
else
    info "Installing hcloud CLI from GitHub releases..."

    # Fetch latest release tag
    LATEST=$(curl -fsSL https://api.github.com/repos/hetznercloud/cli/releases/latest \
        | grep '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')

    if [[ -z "$LATEST" ]]; then
        err "Could not determine latest hcloud version"
        exit 1
    fi

    info "Latest version: v${LATEST}"

    TMPDIR=$(mktemp -d)
    trap "rm -rf $TMPDIR" EXIT

    ARCH=$(uname -m)
    case "$ARCH" in
        x86_64)  HCLOUD_ARCH="amd64" ;;
        aarch64) HCLOUD_ARCH="arm64" ;;
        *)       err "Unsupported architecture: $ARCH"; exit 1 ;;
    esac

    URL="https://github.com/hetznercloud/cli/releases/download/v${LATEST}/hcloud-linux-${HCLOUD_ARCH}.tar.gz"
    info "Downloading: $URL"
    curl -fsSL "$URL" -o "$TMPDIR/hcloud.tar.gz"
    tar xzf "$TMPDIR/hcloud.tar.gz" -C "$TMPDIR"
    sudo mv "$TMPDIR/hcloud" /usr/local/bin/hcloud
    sudo chmod +x /usr/local/bin/hcloud

    rm -rf "$TMPDIR"
    trap - EXIT

    ok "hcloud installed: $(hcloud version)"
fi

# ── 2. API Token ────────────────────────────────────────────────────────────
header "Hetzner API Token"

if [[ -f "$TOKEN_FILE" ]] && [[ -s "$TOKEN_FILE" ]]; then
    ok "Token file exists: $TOKEN_FILE"
    # Validate token works
    export HCLOUD_TOKEN=$(cat "$TOKEN_FILE")
    if hcloud server list &>/dev/null; then
        ok "Token is valid"
    else
        warn "Token may be invalid. Re-enter?"
        read -rp "Re-enter token? (y/N): " REENTER
        if [[ "$REENTER" =~ ^[Yy] ]]; then
            rm -f "$TOKEN_FILE"
        fi
    fi
fi

if [[ ! -f "$TOKEN_FILE" ]] || [[ ! -s "$TOKEN_FILE" ]]; then
    info "Get your API token from: https://console.hetzner.cloud → Project → Security → API Tokens"
    echo ""
    read -rsp "Paste your Hetzner Cloud API token: " TOKEN
    echo ""

    if [[ -z "$TOKEN" ]]; then
        err "No token provided"
        exit 1
    fi

    mkdir -p "$(dirname "$TOKEN_FILE")"
    echo "$TOKEN" > "$TOKEN_FILE"
    chmod 600 "$TOKEN_FILE"
    ok "Token saved to $TOKEN_FILE (chmod 600)"

    # Validate
    export HCLOUD_TOKEN="$TOKEN"
    if hcloud server list &>/dev/null; then
        ok "Token validated successfully"
    else
        err "Token appears invalid — hcloud server list failed"
        rm -f "$TOKEN_FILE"
        exit 1
    fi
fi

export HCLOUD_TOKEN=$(cat "$TOKEN_FILE")

# ── 3. SSH Key ──────────────────────────────────────────────────────────────
header "SSH Key"

if [[ -f "$SSH_KEY_PATH" ]]; then
    ok "SSH key exists: $SSH_KEY_PATH"
else
    info "Creating SSH key pair: $SSH_KEY_PATH"
    ssh-keygen -t ed25519 -f "$SSH_KEY_PATH" -N "" -C "crashlab-cloud-compute"
    ok "SSH key created"
fi

# Upload to Hetzner
if hcloud ssh-key describe "$HCLOUD_SSH_KEY_NAME" &>/dev/null; then
    ok "SSH key '$HCLOUD_SSH_KEY_NAME' already registered with Hetzner"
else
    info "Uploading SSH key to Hetzner..."
    hcloud ssh-key create \
        --name "$HCLOUD_SSH_KEY_NAME" \
        --public-key-from-file "${SSH_KEY_PATH}.pub"
    ok "SSH key uploaded to Hetzner as '$HCLOUD_SSH_KEY_NAME'"
fi

# ── 4. Deploy Key for GitHub ────────────────────────────────────────────────
header "GitHub Deploy Key"

DEPLOY_KEY_PATH="$HOME/.ssh/crashlab-deploy"

if [[ -f "$DEPLOY_KEY_PATH" ]]; then
    ok "Deploy key exists: $DEPLOY_KEY_PATH"
else
    info "Creating deploy key for GitHub repo access..."
    ssh-keygen -t ed25519 -f "$DEPLOY_KEY_PATH" -N "" -C "crashlab-deploy-key"
    ok "Deploy key created"
fi

echo ""
echo -e "${BOLD}${YELLOW}ACTION REQUIRED:${NC}"
echo -e "Add this deploy key to the GitHub repo ${CYAN}New-Consensus/crashlab-simulator${NC}:"
echo -e "  ${CYAN}https://github.com/New-Consensus/crashlab-simulator/settings/keys${NC}"
echo ""
echo -e "${BOLD}Public key:${NC}"
cat "${DEPLOY_KEY_PATH}.pub"
echo ""
echo -e "(Read-only access is sufficient)"

# ── Done ────────────────────────────────────────────────────────────────────
header "Setup Complete"
ok "hcloud CLI installed and configured"
ok "SSH key: $SSH_KEY_PATH"
ok "Deploy key: $DEPLOY_KEY_PATH"
ok "Token: $TOKEN_FILE"
echo ""
info "Next: ./run-cloud-sim.sh --seeds 10 --households 20000"
