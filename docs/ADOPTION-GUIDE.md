# Organization Adoption Guide

This guide explains how an IT or platform engineering team adopts **shared upstream HorneroOS** using this repository as an overlay—without building custom OS ISOs or maintaining a private Linux distribution fork.

## 1. Prerequisites

- Workstations running upstream **HorneroOS** (Desktop, Studio, or Gaming; installed via the official signed ISO, QCOW2 VM image, or Arch/AUR packages).
- `horneroctl` available on `PATH` (shipped by `HorneroOS/hornero`).
- Git access to your organization's fork/clone of this template repository.

### Five-minute quickstart

Use **Use this template** to create a repository for your organization.
Clone **that copy** and work from its root. Start with a pilot workstation
and the prerequisites above; local checks also need Python 3, pytest and
ShellCheck.

**1. Pick one source policy.** Replace the contents of
`policy/hornero-apps-policy.json` with **one** of these complete examples.
Check the `policy` block and app list in the base and selected role
manifests against your choices. A valid JSON schema alone doesn't tell
you that every requested app is available under the policy.

**Verified open source only.** Limit sources to native packages and
Flatpak, block proprietary apps and keep the AUR disabled.

```json
{
  "apiVersion": "hornero.os/v1",
  "kind": "SoftwarePolicy",
  "allowedSources": [
    "arch_native",
    "flatpak"
  ],
  "aurPolicy": "disabled",
  "proprietaryPolicy": "block",
  "flatpakDefaultScope": "user",
  "verifiedOnly": true,
  "openSourceOnly": true
}
```

**Engineering with opt-in proprietary apps.** Allow vendor repositories
and AppImages as well. Keep verification on and require opt-in instead of
blanket approval for proprietary software. This sets the workstation
policy, not an exception tied automatically to the engineering role.

```json
{
  "apiVersion": "hornero.os/v1",
  "kind": "SoftwarePolicy",
  "allowedSources": [
    "arch_native",
    "flatpak",
    "vendor_repo",
    "appimage"
  ],
  "aurPolicy": "disabled",
  "proprietaryPolicy": "opt-in",
  "flatpakDefaultScope": "user",
  "verifiedOnly": true,
  "openSourceOnly": false
}
```

**2. Point the links at your organization.** In
`extensions/org-links/manifest.json`, edit the `default` fields under
`capabilities.settings`. For example, set `orgName.default` to
`Example Labs`, `portalHost.default` to `portal.example.org`,
`docsHost.default` to `docs.example.org` and `helpdeskHost.default` to
`help.example.org`. Use hostnames without a scheme or path. Leave the
setting definitions and plugin metadata in place.

**3. Check the overlay locally.** These tests use a mock `horneroctl`
for the onboarding flow.

```bash
shellcheck scripts/onboard.sh
pytest -v
```

**4. Preview one role** on the pilot workstation with `horneroctl` on
your path. Choose `engineering`, `studio`, `research` or `base` (base
manifest only).

```bash
./scripts/onboard.sh --team engineering --dry-run
```

Review the policy, base manifest and role manifest before applying
anything. The script passes `--dry-run` to the apply steps, but also
runs health checks and calls `store manifest import` without that flag.
Use the mocked tests above if you only want to exercise the flow.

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
