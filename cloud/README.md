# CrashLab Cloud Compute

Burst compute infrastructure for running CrashLab economic simulations on Hetzner Cloud. Spin up a beefy server, run N parallel simulation seeds, pull results back, destroy the server.

## Quick Start

```bash
# 1. One-time setup (installs hcloud CLI, configures API token & SSH keys)
cd ~/repos/beforeit-sim/cloud
./setup-hetzner.sh

# 2. Run simulations
./run-cloud-sim.sh --seeds 10 --households 20000
```

## How It Works

```
┌─────────────┐    create     ┌──────────────────┐
│   Linode     │ ──────────── │  Hetzner Cloud    │
│  (home base) │              │  ccx63: 48 cores  │
│              │   provision  │  192GB RAM        │
│  run-cloud-  │ ──────────── │                   │
│  sim.sh      │              │  Julia 1.12       │
│              │  run N seeds │  beforeit-sim     │
│              │ ──────────── │                   │
│              │              │  seed_1 ─┐        │
│              │   results    │  seed_2  │parallel│
│  results/    │ ◄─────────── │  seed_3  │        │
│  YYYYMMDD-*/ │              │  ...     │        │
│              │   destroy    │  seed_N ─┘        │
│              │ ──────────── │                   │
└─────────────┘              └──────────────────┘
```

## Files

| File | Purpose |
|------|---------|
| `setup-hetzner.sh` | One-time setup: install hcloud CLI, API token, SSH keys |
| `run-cloud-sim.sh` | Main orchestration script |
| `cloud-init.sh` | Server provisioning (runs on the Hetzner server) |
| `../src/cloud_runner.jl` | Julia simulation runner (placeholder — customize this) |
| `results/` | Downloaded results from cloud runs |

## Setup Details

### Prerequisites

- Hetzner Cloud account with API token ([console.hetzner.cloud](https://console.hetzner.cloud))
- The `setup-hetzner.sh` script handles everything else

### What `setup-hetzner.sh` does:

1. **Installs hcloud CLI** — downloads latest binary from GitHub releases
2. **Configures API token** — prompts for token, stores in `~/.config/hcloud/hetzner-token` (chmod 600)
3. **Creates SSH key** — `~/.ssh/crashlab-cloud` (ed25519) for server access
4. **Uploads SSH key** to Hetzner Cloud
5. **Creates deploy key** — `~/.ssh/crashlab-deploy` for GitHub repo access

⚠️ **After running setup**, you must add the deploy key to the GitHub repo:
- Go to: https://github.com/New-Consensus/crashlab-simulator/settings/keys
- Add the public key printed by the script (read-only is fine)

## Usage

### Basic

```bash
# 10 seeds, 20k households, default server (ccx63)
./run-cloud-sim.sh --seeds 10 --households 20000
```

### Custom server type

```bash
# Smaller server for quick tests
./run-cloud-sim.sh --seeds 4 --households 5000 --server-type ccx33

# Full power
./run-cloud-sim.sh --seeds 48 --households 50000 --server-type ccx63
```

### Available server types

| Type | Cores | RAM | Hourly Rate | Best For |
|------|-------|-----|-------------|----------|
| ccx13 | 2 | 8 GB | ~€0.07/hr | Quick tests |
| ccx23 | 4 | 16 GB | ~€0.14/hr | Small runs |
| ccx33 | 8 | 32 GB | ~€0.25/hr | Medium runs |
| ccx43 | 16 | 64 GB | ~€0.29/hr | Intermediate |
| ccx53 | 32 | 128 GB | ~€0.41/hr | Large runs |
| ccx63 | 48 | 192 GB | ~€0.46/hr | Full parallel (default) |

### Available locations

| Code | Location |
|------|----------|
| `fsn1` | Falkenstein, Germany (default, cheapest) |
| `nbg1` | Nuremberg, Germany |
| `hel1` | Helsinki, Finland |
| `ash` | Ashburn, USA |
| `hil` | Hillsboro, USA |

## What Happens During a Run

1. **Create Server** — Spins up a Hetzner Cloud instance (~30s)
2. **Wait for SSH** — Waits until the server accepts connections (~15-30s)
3. **Provision** — Installs Julia, clones repo, installs dependencies (~5-10min first time)
4. **Run Simulations** — Launches N Julia processes in parallel, one per seed
5. **Collect Results** — SCPs result files back to `cloud/results/<timestamp>/`
6. **Destroy Server** — Always destroys the server, even on failure (trap)
7. **Print Summary** — Wall time and estimated cost

## Results

Results are saved to:
```
cloud/results/
└── 20260208-193300/
    ├── results/
    │   ├── seed_1.json
    │   ├── seed_2.json
    │   └── ...
    └── logs/
        ├── seed_1.log
        ├── seed_2.log
        └── ...
```

## Customizing the Simulation

Edit `src/cloud_runner.jl` to hook into the actual simulation:

```julia
# Replace the placeholder with:
using EconSim
model = EconSim.init(; n_households=households, seed=seed)
results = EconSim.run!(model)
```

## Safety

- **Server is ALWAYS destroyed** on exit (success or failure) via bash `trap`
- Scripts use `set -euo pipefail` for strict error handling
- Every phase is timed for debugging
- Cost estimate printed at the end
- Idempotent: safe to run multiple times (checks for existing servers/keys)

## Cost Estimates

| Scenario | Server | Seeds | Est. Time | Est. Cost |
|----------|--------|-------|-----------|-----------|
| Quick test | ccx33 | 4 | ~15min | ~€0.06 |
| Medium run | ccx53 | 16 | ~30min | ~€0.20 |
| Full run | ccx63 | 48 | ~45min | ~€0.35 |

*Times depend heavily on simulation complexity and household count. Provisioning adds ~10min overhead.*

## Troubleshooting

### Server wasn't destroyed
```bash
# List servers
hcloud server list

# Manually destroy
hcloud server delete <name>

# Destroy all crashlab servers
hcloud server list -l project=crashlab -o noheader -o columns=name | xargs -I{} hcloud server delete {}
```

### Provisioning fails
Check the cloud-init output in the run log. Common issues:
- GitHub deploy key not configured
- Julia installation timeout (retry usually works)

### SSH connection refused
The server may still be booting. The script waits up to 120s. If it times out, the server might be unhealthy — destroy and retry.

## Future: AWS for 130M+ Households

This setup handles intermediate scale (up to ~50M households on ccx63 with 192GB RAM). For 130M+ households, we'll need AWS instances with 384GB-768GB RAM. The architecture (spin up → run → collect → destroy) transfers directly.
