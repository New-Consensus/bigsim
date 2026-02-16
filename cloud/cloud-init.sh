#!/usr/bin/env bash
# cloud-init.sh — Server provisioning script for Hetzner Cloud compute nodes
# Uploaded and executed on the remote server to install Julia, clone repo, etc.
set -euo pipefail

# ── Colors ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

info()  { echo -e "${BLUE}ℹ${NC}  $*"; }
ok()    { echo -e "${GREEN}✓${NC}  $*"; }
warn()  { echo -e "${YELLOW}⚠${NC}  $*"; }
err()   { echo -e "${RED}✗${NC}  $*" >&2; }
phase() { echo -e "\n${BOLD}${CYAN}── $* ──${NC}\n"; }

PHASE_START=$(date +%s)
phase_time() {
    local now=$(date +%s)
    local elapsed=$((now - PHASE_START))
    info "Phase took ${elapsed}s"
    PHASE_START=$now
}

GITHUB_REPO="New-Consensus/crashlab-simulator"
REPO_DIR="/root/beforeit-sim"

# ── 1. System packages ─────────────────────────────────────────────────────
phase "System Packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq git curl wget build-essential > /dev/null 2>&1
ok "System packages installed"
phase_time

# ── 2. Install Julia via juliaup ───────────────────────────────────────────
phase "Julia Installation"

if command -v julia &>/dev/null; then
    ok "Julia already installed: $(julia --version)"
else
    info "Installing juliaup..."
    curl -fsSL https://install.julialang.org | sh -s -- --yes 2>&1
    
    # Source juliaup paths
    export PATH="$HOME/.juliaup/bin:$PATH"
    
    # Install Julia 1.12 specifically
    if command -v juliaup &>/dev/null; then
        info "Installing Julia 1.12..."
        juliaup add 1.12
        juliaup default 1.12
        ok "Julia installed: $(julia --version)"
    else
        err "juliaup not found after installation"
        exit 1
    fi
fi

# Ensure julia is on PATH for the rest of the script
export PATH="$HOME/.juliaup/bin:$PATH"
phase_time

# ── 3. Setup deploy key for GitHub ─────────────────────────────────────────
phase "GitHub Access"

# The deploy key will be SCP'd by run-cloud-sim.sh before this script runs
DEPLOY_KEY="/root/.ssh/crashlab-deploy"

if [[ -f "$DEPLOY_KEY" ]]; then
    chmod 600 "$DEPLOY_KEY"
    
    # Configure SSH to use deploy key for GitHub
    mkdir -p /root/.ssh
    cat > /root/.ssh/config <<EOF
Host github.com
    HostName github.com
    User git
    IdentityFile $DEPLOY_KEY
    StrictHostKeyChecking no
EOF
    chmod 600 /root/.ssh/config
    ok "Deploy key configured"
else
    err "Deploy key not found at $DEPLOY_KEY"
    err "Make sure run-cloud-sim.sh uploaded it before running cloud-init.sh"
    exit 1
fi

phase_time

# ── 4. Clone repository ────────────────────────────────────────────────────
phase "Clone Repository"

if [[ -d "$REPO_DIR" ]]; then
    warn "Repo already exists, pulling latest..."
    cd "$REPO_DIR"
    git pull
else
    info "Cloning git@github.com:${GITHUB_REPO}.git..."
    git clone "git@github.com:${GITHUB_REPO}.git" "$REPO_DIR"
fi

cd "$REPO_DIR"
ok "Repository ready at $REPO_DIR"
ok "HEAD: $(git log --oneline -1)"
phase_time

# ── 5. Install Julia dependencies ──────────────────────────────────────────
phase "Julia Dependencies"

info "Running Pkg.instantiate() — this may take a while on first run..."
julia --project=. -e '
    using Pkg
    Pkg.instantiate()
    Pkg.precompile()
    println("All packages installed and precompiled")
'
ok "Julia dependencies ready"
phase_time

# ── 6. Verify setup ────────────────────────────────────────────────────────
phase "Verification"

NPROCS=$(nproc)
MEM_GB=$(awk '/MemTotal/ {printf "%.0f", $2/1024/1024}' /proc/meminfo)

ok "Julia: $(julia --version)"
ok "CPUs: $NPROCS"
ok "RAM: ${MEM_GB} GB"
ok "Repo: $REPO_DIR"
ok "Server provisioning complete!"
