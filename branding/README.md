# Organization Branding & Appearance Layering

HorneroOS separates **system appearance tooling** from **user-owned preferences**. Organizations can provide tasteful branded defaults—wallpapers, lockscreen imagery, or initial shell appearance—without locking employees out of their preferred theme, layout preset, or compositor.

## How Upstream Handles Appearance

In upstream HorneroOS (`HorneroOS/config`):

- **`hornero-appearance`** (`bin/hornero-appearance`) manages Hornero Signal themes, wallpapers, GTK color schemes, and shell presets via Quickshell IPC or the local shell helpers.
- **`seed-user.sh`** (`scripts/seed-user.sh`) copies defaults only when destination files do **not** already exist (`cp -n`), preserving everything a user has already customized.
- **`appearance.json`** (`~/.config/hornero/appearance.json`) is a first-login seed consumed once by `hornero-appearance`; once applied, a marker is written to `${XDG_STATE_HOME}/hornero/appearance/installer-applied.json` so subsequent logins never overwrite the employee's personal choices.

## Recommended Org Pattern

1. **Drop organization wallpapers into a shared directory**, e.g. `~/Pictures/Wallpapers/<org>/` or `/usr/local/share/backgrounds/<org>/`.
2. **Apply only as an opt-in or initial default**, never on a recurring cron/systemd timer that overwrites user customization:

```bash
# Preview current appearance state
hornero-appearance status --json

# Optional: set an org wallpaper once for a new workstation
hornero-appearance set-wallpaper /path/to/org-wallpaper.png
```

3. **Respect user freedom**:
   - Employees may switch between **Hyprland** and **Niri**, pick any Hornero Signal theme (`Signal Night`, `Signal Day`, `Signal High Contrast`, or regional Hornero Originals), or choose **Hornero Chromatic** without breaking org tooling.
   - Keep `experience` out of enforced `horneroctl profile apply --domains ...` calls (as demonstrated in `profiles/org-base.json` and `scripts/onboard.sh`).
