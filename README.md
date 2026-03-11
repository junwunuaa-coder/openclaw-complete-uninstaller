# OpenClaw Complete Uninstaller

A practical **"remove OpenClaw completely"** toolkit for macOS, Linux, and Windows.

It combines:

1. Official uninstaller (`openclaw uninstall --all --yes --non-interactive`)
2. Manual service cleanup (launchd/systemd/schtasks)
3. State/profile directory cleanup
4. CLI package uninstall (`npm` / `pnpm` / `bun`)

> Based on OpenClaw official uninstall docs (`docs/install/uninstall.md`).

---

## What this removes

- Gateway service registrations
  - macOS: `ai.openclaw.gateway` + legacy `com.openclaw.*`
  - Linux: `openclaw-gateway.service` (+ profile variants)
  - Windows: `OpenClaw Gateway` scheduled task
- OpenClaw state folders
  - `~/.openclaw`
  - optional profile dirs: `~/.openclaw-*`
- Global OpenClaw CLI installs
  - `npm rm -g openclaw`
  - `pnpm remove -g openclaw`
  - `bun remove -g openclaw`
- Optional:
  - workspace (`~/.openclaw/workspace`)
  - macOS app bundle (`/Applications/OpenClaw.app`)

---

## Repository layout

- `scripts/uninstall-openclaw.sh` — macOS/Linux script
- `scripts/uninstall-openclaw.ps1` — Windows PowerShell script

---

## Quick start

### macOS / Linux

```bash
chmod +x scripts/uninstall-openclaw.sh
./scripts/uninstall-openclaw.sh --yes
```

### Windows (PowerShell)

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\uninstall-openclaw.ps1 -Yes
```

---

## Safety first (recommended flow)

1. Run dry-run to preview actions:

```bash
./scripts/uninstall-openclaw.sh --dry-run --yes
```

2. Real uninstall:

```bash
./scripts/uninstall-openclaw.sh --yes
```

3. Optional deeper cleanup:

```bash
./scripts/uninstall-openclaw.sh --yes --remove-workspace
```

---

## Options (macOS/Linux)

- `--yes` : non-interactive
- `--dry-run` : preview only
- `--remove-workspace` : delete `~/.openclaw/workspace`
- `--keep-app` : keep `/Applications/OpenClaw.app`
- `--no-all-profiles` : do not remove `~/.openclaw-*` profile dirs

---

## Verification checklist

After running uninstall, verify:

### 1) CLI

```bash
which openclaw
openclaw --version
```

Expected: command not found (or no active install).

### 2) Services

macOS:

```bash
launchctl print gui/$UID/ai.openclaw.gateway
```

Linux:

```bash
systemctl --user status openclaw-gateway.service
```

Windows:

```powershell
schtasks /Query /TN "OpenClaw Gateway"
```

Expected: service/task missing or inactive.

### 3) State directories

```bash
ls -la ~/.openclaw
ls -la ~ | grep .openclaw-
```

Expected: removed (unless you intentionally kept them).

---

## Notes

- If you run OpenClaw in **remote mode**, uninstall on the **gateway host** as well.
- If you used custom `OPENCLAW_CONFIG_PATH`, remove that file manually.
- If you installed OpenClaw from source checkout, delete that repo after service uninstall.

---

## Disclaimer

This script performs destructive operations (`rm -rf` / task removal).
Always run `--dry-run` first and review before executing on production machines.
