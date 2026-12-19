from __future__ import annotations

import json
import os
import re
import shutil
import stat
import subprocess
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parent.parent
MANIFESTS_DIR = REPO_ROOT / "manifests"
POLICY_FILE = REPO_ROOT / "policy" / "hornero-apps-policy.json"
PROFILE_FILE = REPO_ROOT / "profiles" / "org-base.json"
PLUGIN_DIR = REPO_ROOT / "extensions" / "org-links"
ONBOARD_SCRIPT = REPO_ROOT / "scripts" / "onboard.sh"

ALLOWED_BACKENDS = {
    "arch_native",
    "flatpak",
    "appimage",
    "webapp",
    "vendor_repo",
    "aur",
    "guided",
}
ALLOWED_AUR_POLICIES = {"disabled", "opt-in", "allowed"}
ALLOWED_PROP_POLICIES = {"block", "opt-in", "allow"}
APP_ID_RE = re.compile(r"^[a-z0-9][a-z0-9.-]{0,63}$")
SEMVER_RE = re.compile(
    r"^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$"
)


def _optional_upstream_catalog_ids() -> set[str] | None:
    """Load HorneroOS/hornero catalog IDs when available locally (non-CI or checkout)."""
    env_path = os.environ.get("HORNERO_APP_CATALOG", "").strip()
    candidates = [
        Path(env_path) if env_path else None,
        REPO_ROOT.parent / "hornero" / "catalog" / "apps.v1.json",
    ]
    for candidate in candidates:
        if candidate and candidate.is_file():
            doc = json.loads(candidate.read_text(encoding="utf-8"))
            return {app["id"] for app in doc.get("apps", [])}
    return None


def test_policy_schema() -> None:
    data = json.loads(POLICY_FILE.read_text(encoding="utf-8"))
    assert data["apiVersion"] == "hornero.os/v1"
    assert data["kind"] == "SoftwarePolicy"
    assert isinstance(data["allowedSources"], list) and data["allowedSources"]
    assert set(data["allowedSources"]) <= ALLOWED_BACKENDS
    assert data["aurPolicy"] in ALLOWED_AUR_POLICIES
    assert data["proprietaryPolicy"] in ALLOWED_PROP_POLICIES
    assert data["flatpakDefaultScope"] in {"user", "system"}
    assert isinstance(data["verifiedOnly"], bool)
    assert isinstance(data["openSourceOnly"], bool)


@pytest.mark.parametrize(
    "filename",
    [
        "base-workstation.json",
        "engineering-ai.json",
        "creative-studio.json",
        "data-research.json",
    ],
)
def test_manifests_schema_and_catalog(filename: str) -> None:
    path = MANIFESTS_DIR / filename
    assert path.is_file(), f"Missing manifest: {path}"
    data = json.loads(path.read_text(encoding="utf-8"))
    assert data["apiVersion"] == "hornero.os/v1"
    assert data["kind"] == "ApplicationManifest"
    assert data["schemaVersion"] == 1
    pol = data["policy"]
    assert set(pol["allowedSources"]) <= ALLOWED_BACKENDS
    assert pol["aurPolicy"] in ALLOWED_AUR_POLICIES
    assert pol["proprietaryPolicy"] in ALLOWED_PROP_POLICIES
    assert isinstance(pol["verifiedOnly"], bool)
    assert isinstance(pol["openSourceOnly"], bool)

    apps = data["apps"]
    assert isinstance(apps, list) and len(apps) >= 5
    assert len(apps) == len(set(apps)), f"{filename} contains duplicate app IDs"
    for app_id in apps:
        assert APP_ID_RE.fullmatch(app_id), f"Invalid app id {app_id!r} in {filename}"

    catalog_ids = _optional_upstream_catalog_ids()
    if catalog_ids is not None:
        unknown = [app_id for app_id in apps if app_id not in catalog_ids]
        assert not unknown, f"{filename} references unknown catalog app IDs: {unknown}"


def _check_manifest_policy(path: Path, org: dict, base_apps: set[str]) -> None:
    manifest = json.loads(path.read_text(encoding="utf-8"))
    policy = manifest["policy"]
    extra = set(policy["allowedSources"]) - set(org["allowedSources"])
    assert not extra, f"{path.name}: disallowed sources {sorted(extra)}"
    if org["aurPolicy"] == "disabled":
        assert "aur" not in policy["allowedSources"], f"{path.name}: AUR is disabled"

    # A role can be stricter than the organization, but cannot relax its rules.
    for key, levels in (
        ("aurPolicy", ("disabled", "opt-in", "allowed")),
        ("proprietaryPolicy", ("block", "opt-in", "allow")),
    ):
        assert levels.index(policy[key]) <= levels.index(org[key]), f"{path.name}: weaker {key}"
    for key in ("verifiedOnly", "openSourceOnly"):
        assert not org[key] or policy[key], f"{path.name}: weaker {key}"

    overlap = base_apps.intersection(manifest["apps"])
    assert not overlap, f"{path.name}: apps already in base {sorted(overlap)}"


def test_manifests_respect_org_policy_and_extend_base() -> None:
    org = json.loads(POLICY_FILE.read_text(encoding="utf-8"))
    base = MANIFESTS_DIR / "base-workstation.json"
    _check_manifest_policy(base, org, set())
    base_apps = set(json.loads(base.read_text(encoding="utf-8"))["apps"])
    for path in sorted(MANIFESTS_DIR.glob("*.json")):
        if path != base:
            _check_manifest_policy(path, org, base_apps)


@pytest.mark.parametrize(
    ("field", "value", "problem"),
    [
        ("allowedSources", ["aur"], "disallowed sources"),
        ("aurPolicy", "allowed", "weaker aurPolicy"),
        ("proprietaryPolicy", "allow", "weaker proprietaryPolicy"),
        ("verifiedOnly", False, "weaker verifiedOnly"),
        ("openSourceOnly", False, "weaker openSourceOnly"),
    ],
)
def test_manifest_cannot_weaken_policy(tmp_path: Path, field, value, problem) -> None:
    org = json.loads(POLICY_FILE.read_text(encoding="utf-8"))
    org["openSourceOnly"] = True
    role = tmp_path / "role.json"
    role.write_text(json.dumps({"policy": {**org, field: value}, "apps": []}), encoding="utf-8")
    with pytest.raises(AssertionError, match=problem):
        _check_manifest_policy(role, org, set())


def test_role_cannot_repeat_base_app(tmp_path: Path) -> None:
    org = json.loads(POLICY_FILE.read_text(encoding="utf-8"))
    role = tmp_path / "role.json"
    role.write_text(json.dumps({"policy": org, "apps": ["firefox"]}), encoding="utf-8")
    with pytest.raises(AssertionError, match="apps already in base.*firefox"):
        _check_manifest_policy(role, org, {"firefox"})


def test_profile_bundle_schema() -> None:
    bundle = json.loads(PROFILE_FILE.read_text(encoding="utf-8"))
    assert bundle["api_version"] == "hornero.os/v1"
    assert bundle["kind"] == "WorkspaceProfileBundle"
    assert bundle["portable"] is True
    assert isinstance(bundle["pipewire_dropin_files"], dict)
    assert isinstance(bundle["jack_dropin_files"], dict)

    prof = bundle["profile"]
    assert prof["api_version"] == "hornero.os/v1"
    assert prof["kind"] == "WorkspaceProfile"
    assert re.fullmatch(r"^[a-z0-9][a-z0-9_-]{0,63}$", prof["id"])
    assert prof["id"] not in {"baseline", "previous"}
    # Keep employee freedom over compositor, layout preset, and Signal theme.
    assert "experience" not in prof["domains"]
    assert set(prof["domains"]) <= {"experience", "audio", "power", "extensions", "apps"}
    assert "org-links" in prof["extensions"]["enabled"]


def test_plugin_structure_and_manifest() -> None:
    manifest_path = PLUGIN_DIR / "manifest.json"
    assert manifest_path.is_file()
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    assert manifest["schemaVersion"] == 3
    assert manifest["pluginKit"] == 4
    assert re.fullmatch(r"^[a-z0-9][a-z0-9-]{0,47}$", manifest["id"])
    assert SEMVER_RE.fullmatch(manifest["version"])
    assert manifest["placement"] in {"background", "bar", "dashboard", "desktop"}

    files = manifest["files"]
    assert manifest["entrypoint"] in files
    assert {"README.md", "LICENSE"} <= set(files)
    for surface in manifest.get("surfaces", {}).values():
        assert surface["entrypoint"] in files

    actual_files = set()
    for p in PLUGIN_DIR.rglob("*"):
        assert not p.is_symlink(), f"Symlink forbidden in plugin: {p}"
        if p.is_dir():
            assert p.name != ".git"
            continue
        mode = p.stat().st_mode
        assert not (mode & (stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH | stat.S_IWOTH)), (
            f"Plugin file must not be executable or world-writable: {p}"
        )
        rel = p.relative_to(PLUGIN_DIR).as_posix()
        if rel != "manifest.json":
            actual_files.add(rel)
    assert actual_files == set(files)

    # If upstream HorneroOS/shell validator is present locally, run it too.
    validator = REPO_ROOT.parent / "shell" / "scripts" / "validate_plugin.py"
    if validator.is_file():
        res = subprocess.run(
            ["python3", str(validator), str(PLUGIN_DIR)],
            capture_output=True,
            text=True,
            check=False,
        )
        assert res.returncode == 0, res.stdout + res.stderr


def test_onboard_help_and_dry_run_with_mock_horneroctl(tmp_path: Path) -> None:
    help_res = subprocess.run(
        ["bash", str(ONBOARD_SCRIPT), "--help"],
        capture_output=True,
        text=True,
        check=False,
    )
    assert help_res.returncode == 0
    assert "--team" in help_res.stdout
    assert "--dry-run" in help_res.stdout

    log_file = tmp_path / "horneroctl.log"
    mock_bin = tmp_path / "horneroctl"
    mock_bin.write_text(
        f"""#!/usr/bin/env bash
printf '%s\\n' "$*" >> "{log_file}"
exit 0
""",
        encoding="utf-8",
    )
    mock_bin.chmod(0o755)

    env = os.environ.copy()
    env["HORNEROCTL_BIN"] = str(mock_bin)
    env["XDG_DATA_HOME"] = str(tmp_path / "data")
    env["XDG_CONFIG_HOME"] = str(tmp_path / "config")

    for team in ("base", "engineering", "studio", "research"):
        log_file.write_text("", encoding="utf-8")
        res = subprocess.run(
            ["bash", str(ONBOARD_SCRIPT), "--team", team, "--dry-run"],
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )
        assert res.returncode == 0, res.stdout + res.stderr
        calls = log_file.read_text(encoding="utf-8")
        assert "doctor" in calls
        assert "store doctor" in calls
        assert "store policy set" in calls
        assert "base-workstation.json --dry-run" in calls
        assert "plugin validate" in calls
        assert "plugin install-local" in calls
        assert "profile import" in calls
        assert "--yes" not in calls

        trust_idx = res.stdout.find("plugin trust org-links --yes")
        enable_idx = res.stdout.find("plugin enable org-links --yes")
        assert trust_idx != -1, res.stdout
        assert enable_idx != -1, res.stdout
        assert trust_idx < enable_idx, res.stdout

    if shutil.which("shellcheck"):
        sc = subprocess.run(
            ["shellcheck", str(ONBOARD_SCRIPT)],
            capture_output=True,
            text=True,
            check=False,
        )
        assert sc.returncode == 0, sc.stdout + sc.stderr


def test_onboard_invalid_policy_json_exits_nonzero(tmp_path: Path) -> None:
    repo_copy = tmp_path / "org-template"
    shutil.copytree(REPO_ROOT, repo_copy, ignore=shutil.ignore_patterns(".git", ".pytest_cache", "__pycache__"))
    (repo_copy / "policy" / "hornero-apps-policy.json").write_text("{invalid json", encoding="utf-8")

    mock_bin = tmp_path / "horneroctl"
    mock_bin.write_text("#!/usr/bin/env bash\nexit 0\n", encoding="utf-8")
    mock_bin.chmod(0o755)

    env = os.environ.copy()
    env["HORNEROCTL_BIN"] = str(mock_bin)
    env["XDG_DATA_HOME"] = str(tmp_path / "data")
    env["XDG_CONFIG_HOME"] = str(tmp_path / "config")

    res = subprocess.run(
        ["bash", str(repo_copy / "scripts" / "onboard.sh"), "--dry-run"],
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode != 0
    assert "JSONDecodeError" in res.stderr or "Expecting" in res.stderr
