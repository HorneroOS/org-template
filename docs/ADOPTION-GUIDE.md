# Organization Adoption Guide

This guide explains how an IT or platform engineering team adopts **shared upstream HorneroOS** using this repository as an overlay—without building custom OS ISOs or maintaining a private Linux distribution fork.

## 1. Prerequisites

- Workstations running upstream **HorneroOS** (Desktop, Studio, or Gaming; installed via the official signed ISO, QCOW2 VM image, or Arch/AUR packages).
- `horneroctl` available on `PATH` (shipped by `HorneroOS/hornero`).
- Git access to your organization's fork/clone of this template repository.

## 2. Rollout Stages

### Stage A — Pilot (1–3 workstations)

1. Click **Use this template** on `HorneroOS/org-template` to create a private or internal repository for your organization (for example, `your-org/workstation-overlay`).
2. Review and adjust:
   - `policy/hornero-apps-policy.json` (source trust rules, AUR policy, proprietary consent policy)
   - `manifests/*.json` (role-specific app lists from `HorneroOS/hornero/catalog/apps.v1.json`)
   - `extensions/org-links/manifest.json` (`orgName`, `portalHost`, `docsHost`, `helpdeskHost`)
3. Run the onboarding script in preview mode on a pilot machine:

```bash
./scripts/onboard.sh --team engineering --dry-run
```

4. Apply on the pilot machine:

```bash
./scripts/onboard.sh --team engineering --yes
```

### Stage B — Team Rollout

- Share one onboarding command per role:
  - General corporate / operations: `./scripts/onboard.sh --team base --yes`
  - Software & AI engineering: `./scripts/onboard.sh --team engineering --yes --with-agent-toolkit`
  - Design, audiovisual & audio studio: `./scripts/onboard.sh --team studio --yes`
  - Data & research: `./scripts/onboard.sh --team research --yes`
- Because `onboard.sh` uses `horneroctl store manifest apply` (which skips already-installed apps) and checks existing plugin directories, re-running it after updates is safe and idempotent.

### Stage C — Ongoing Drift Reduction

- Pull updates from your internal overlay repo and re-run `./scripts/onboard.sh --team <role> --dry-run` to inspect drift before applying.
- Keep `horneroctl profile apply org-base --domains power,extensions` scoped to `power,extensions` so employees keep full autonomy over their compositor (`Hyprland` / `Niri`), Signal theme, and layout preset.

## 3. Verifying Changes in CI

Every pull request to your organization's overlay repository should run `.github/workflows/ci.yml`:

- JSON schema and catalog ID checks (`tests/test_org_template.py`)
- `shellcheck` on `scripts/onboard.sh`
- Dry-run smoke execution of `scripts/onboard.sh`
- Static validation of `extensions/org-links/` (and `validate_plugin.py` / `horneroctl plugin validate` on HorneroOS hosts)
