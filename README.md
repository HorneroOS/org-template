# HorneroOS Organization Overlay Template

**Adopt shared upstream [HorneroOS](https://horneroos.com/) across your organization without maintaining a private OS fork.**

Organizations—from software engineering and AI-native teams to creative studios, audiovisual/music production houses, research labs, and general corporate workstations—can standardize software trust policies, role-based application sets, internal shell widgets, and baseline workstation profiles as a lightweight Git overlay on top of standard upstream HorneroOS releases.

Start with the [five-minute quickstart](docs/ADOPTION-GUIDE.md#five-minute-quickstart)
for two example policies, local checks and a role preview.

## Why Shared Upstream + Overlay (Not a Private OS Fork)

| Approach | Maintenance burden | Security & updates | Employee workstation freedom |
| --- | --- | --- | --- |
| **Private OS fork / custom ISO** | High: rebuild ISOs, rebase packages, debug custom patches | Delayed: upstream fixes wait on internal merges | Often locked down |
| **Shared upstream HorneroOS + Org Overlay** | Low: plain JSON manifests, a baseline profile, and `onboard.sh` | Immediate: upstream HorneroOS & Arch updates flow directly | Full freedom over compositor (`Hyprland` / `Niri`), Signal theme, layout preset, and personal apps |

## What This Template Includes

- [`policy/hornero-apps-policy.json`](policy/hornero-apps-policy.json) — `hornero.os/v1` `SoftwarePolicy` controlling trusted backends (`arch_native`, `flatpak`, `appimage`, `webapp`, `vendor_repo`, `guided`), `verifiedOnly`, `aurPolicy`, and `proprietaryPolicy`.
- [`manifests/`](manifests/) — Verified `hornero.os/v1` `ApplicationManifest` bundles for `horneroctl store manifest apply`:
  - [`base-workstation.json`](manifests/base-workstation.json) — General corporate & everyday foundation (browser, office, email, password manager, VPN, backup).
  - [`engineering-ai.json`](manifests/engineering-ai.json) — Software engineering, containers, and AI/agentic tools (`zed`, `vscodium`, `neovim`, `podman-desktop`, `opencode`, `agent-toolkit`, `ollama`, `jan`, `gemini-cli`).
  - [`creative-studio.json`](manifests/creative-studio.json) — Design, 3D, video, streaming, and PipeWire/JACK music production (`blender`, `krita`, `gimp`, `inkscape`, `kdenlive`, `obs-studio`, `ardour`, `carla`, `guitarix`, `musescore-studio`).
  - [`data-research.json`](manifests/data-research.json) — Data science, GIS, scientific computing, and research (`jupyterlab`, `r`, `gnu-octave`, `qgis`, `zotero`, `calibre`, `kiwix`, `ollama`).
- [`profiles/org-base.json`](profiles/org-base.json) — Portable `WorkspaceProfileBundle` setting baseline `power` and `extensions` domains while leaving `experience` (`mode`, `theme`, `layout_preset`) untouched so employees keep full desktop freedom.
- [`extensions/org-links/`](extensions/org-links/) — Minimal, validated PluginKit 4 extension surfacing organization links in the Hornero Shell bar and dashboard without modifying upstream Hornero Shell.
- [`branding/README.md`](branding/README.md) — Guidance on layering org wallpapers/appearance cleanly via `hornero-appearance` and `seed-user.sh`.
- [`scripts/onboard.sh`](scripts/onboard.sh) — Idempotent, `--dry-run`-first onboarding script (`--team base|engineering|studio|research`) built purely on `horneroctl`—no proprietary MDM required. When applying (`--yes`), it validates, installs, explicitly trusts (`horneroctl plugin trust org-links --yes`), and enables (`horneroctl plugin enable org-links --yes`) the local extension before applying the baseline profile.
- [`docs/ADOPTION-GUIDE.md`](docs/ADOPTION-GUIDE.md) & [`docs/GOVERNANCE.md`](docs/GOVERNANCE.md) — Rollout stages, drift checks, and upstream contribution boundaries.

## Multi-Team Use Cases

- **General Corporate Workstations**: Start from HorneroOS Desktop + `manifests/base-workstation.json` + `policy/hornero-apps-policy.json`.
- **Software Engineering & AI-Native Teams**: Layer `manifests/engineering-ai.json` and pass `--with-agent-toolkit` to check/configure Hornero Assistant and Agent Toolkit CLI.
- **Creative Studios, Design, Audiovisual & Music Teams**: Use HorneroOS Studio + `manifests/creative-studio.json` (with opt-in proprietary tools like `reaper` via `--accept-proprietary` when licensed by the team).
- **Data & Research Teams**: Layer `manifests/data-research.json` on top of `base-workstation.json`.

## Preserving Employee Desktop Freedom

Standardization lives in **policy, verified apps, and optional org extensions**—never by locking down the employee's workflow:

- Employees choose **Hyprland** or **Niri**.
- Employees choose any **Hornero Signal** theme (`Signal Night`, `Signal Day`, `Signal High Contrast`, Hornero Originals) or **Hornero Chromatic**.
- Employees choose any **shell layout preset** (`cockpit`, `hornero-left`, `hornero-right`, etc.).
- `scripts/onboard.sh` imports `profiles/org-base.json` and applies only `--domains power,extensions`, leaving `experience` untouched.

## Use This Template (Step by Step)

1. Click **Use this template** on [`HorneroOS/org-template`](https://github.com/HorneroOS/org-template) to create your organization's overlay repository.
2. Customize `policy/hornero-apps-policy.json`, `manifests/*.json`, and `extensions/org-links/manifest.json` for your environment.
3. On a HorneroOS workstation, preview onboarding safely first:

```bash
./scripts/onboard.sh --team engineering --dry-run
```

4. Apply when ready:

```bash
./scripts/onboard.sh --team engineering --yes
```

5. Validate locally before opening PRs in your overlay repo:

```bash
shellcheck scripts/onboard.sh
pytest
```

## Direct Maintainer Collaboration & Sponsorship

HorneroOS is open source and free to use—sponsorship is completely voluntary and never required to use, deploy, or customize HorneroOS.

If your organization benefits from HorneroOS and wants to support upstream development directly, you can sponsor the principal maintainer via [GitHub Sponsors](https://github.com/sponsors/ulises-jeremias). For broader organization guidance, see [HorneroOS for Organizations](https://www.horneroos.com/organizations/).

## License

MIT — see [`LICENSE`](LICENSE).
