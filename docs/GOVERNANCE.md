# Governance & Upstream Contribution Flow

## Ownership Boundaries

| Layer | Owned by | Examples |
| --- | --- | --- |
| **Upstream OS, Shell, CLI, Catalog** | [HorneroOS](https://github.com/HorneroOS) | `horneroctl`, Hornero Shell, Signal themes, `catalog/apps.v1.json`, `editions/catalogue.yaml` |
| **Organization Overlay (this template)** | Your organization | `policy/`, `manifests/`, `profiles/`, `extensions/`, `branding/`, `scripts/onboard.sh` |
| **Personal Workstation Preferences** | Each employee | Compositor (`Hyprland` vs `Niri`), Signal theme, layout preset, personal apps |

## Update Cadence

1. **OS updates** flow directly from upstream HorneroOS / Arch packages (`horneroctl store update --all --yes` or standard system updates). Your organization never has to rebase an OS fork.
2. **Overlay updates** happen via normal pull requests in your organization's overlay repository (`manifests/*.json`, `policy/hornero-apps-policy.json`, `extensions/*`).
3. **Upstream catalog additions**: If your team needs an application not yet present in `HorneroOS/hornero/catalog/apps.v1.json`, open a PR or issue in [`HorneroOS/hornero`](https://github.com/HorneroOS/hornero/issues/new/choose) rather than patching `horneroctl` locally.

## Security & Trust Principles

- **No silent privilege escalation**: `onboard.sh` defaults to `--dry-run` and delegates package actions to `horneroctl` (which uses `pkexec` only where system package managers require it, and user-scope Flatpak where configured).
- **No blind `curl | sh`**: Never distribute unverified install scripts; keep package provenance explicit in `policy/hornero-apps-policy.json`.
- **Inert extension validation**: Validate every custom QML extension with `horneroctl plugin validate` (and `HorneroOS/shell/scripts/validate_plugin.py`) before deploying to workstations.
- **No invented guarantees**: Upstream HorneroOS is open source and community-maintained. Voluntary sponsorship is available at [github.com/sponsors/ulises-jeremias](https://github.com/sponsors/ulises-jeremias) and is never required to use HorneroOS.
