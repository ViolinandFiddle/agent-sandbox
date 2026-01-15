"""
Agent Sandbox - Devcontainer Validation Tests

Tests to validate devcontainer.json structure after generation.
"""

import json
from pathlib import Path

import pytest

# Find the root directory (agent-sandbox)
ROOT_DIR = Path(__file__).parent.parent
DEVCONTAINER_FILE = ROOT_DIR / ".devcontainer" / "devcontainer.json"
CONFIG_FILE = ROOT_DIR / "config.json"


class TestDevcontainerJson:
    """Tests for devcontainer.json validation."""

    @pytest.fixture
    def devcontainer(self):
        """Load devcontainer.json if it exists."""
        if not DEVCONTAINER_FILE.exists():
            pytest.skip("devcontainer.json not found - run setup first")
        with open(DEVCONTAINER_FILE) as f:
            return json.load(f)

    @pytest.fixture
    def config(self):
        """Load config.json if it exists."""
        if not CONFIG_FILE.exists():
            pytest.skip("config.json not found - run setup first")
        with open(CONFIG_FILE) as f:
            return json.load(f)

    def test_devcontainer_exists(self):
        """Verify devcontainer.json exists after setup."""
        assert DEVCONTAINER_FILE.exists(), (
            "devcontainer.json not found. Run setup.ps1 or setup.sh first."
        )

    def test_devcontainer_is_valid_json(self):
        """Verify devcontainer.json is valid JSON (not JSONC with comments)."""
        if not DEVCONTAINER_FILE.exists():
            pytest.skip("devcontainer.json not found")
        try:
            with open(DEVCONTAINER_FILE) as f:
                json.load(f)
        except json.JSONDecodeError as e:
            pytest.fail(f"Invalid JSON in devcontainer.json: {e}")

    def test_required_fields(self, devcontainer):
        """Verify all required fields are present."""
        required_fields = [
            "name",
            "build",
            "mounts",
            "workspaceFolder",
            "remoteUser",
        ]
        for field in required_fields:
            assert field in devcontainer, f"Missing required field: {field}"

    def test_build_configuration(self, devcontainer):
        """Verify build configuration is correct."""
        build = devcontainer.get("build", {})
        assert "dockerfile" in build, "Missing dockerfile in build config"
        assert "args" in build, "Missing args in build config"

    def test_build_args_from_config(self, devcontainer, config):
        """Verify build args match config.json values."""
        args = devcontainer.get("build", {}).get("args", {})
        assert args.get("PYTHON_VERSION") == config["python_version"], (
            "PYTHON_VERSION mismatch"
        )
        assert args.get("BUILD_TYPE") == config["build_type"], (
            "BUILD_TYPE mismatch"
        )

    def test_mounts_is_list(self, devcontainer):
        """Verify mounts is a list."""
        assert isinstance(devcontainer.get("mounts"), list), (
            "mounts should be a list"
        )

    def test_discovered_repos_have_mounts(self, devcontainer, config):
        """Verify each discovered repo has a bind mount and git tmpfs overlay."""
        mounts = devcontainer.get("mounts", [])
        for repo in config.get("discovered_repos", []):
            # Check for bind mount
            bind_mount = any(
                f"target=/workspaces/{repo}" in mount and "type=bind" in mount
                for mount in mounts
            )
            assert bind_mount, f"Missing bind mount for repo: {repo}"
            # Check for git tmpfs overlay
            git_overlay = any(
                f"target=/workspaces/{repo}/.git" in mount and "type=tmpfs" in mount
                for mount in mounts
            )
            assert git_overlay, f"Missing .git tmpfs overlay for repo: {repo}"

    def test_git_disabled_in_settings(self, devcontainer):
        """Verify git is disabled in VS Code settings."""
        settings = (
            devcontainer.get("customizations", {})
            .get("vscode", {})
            .get("settings", {})
        )
        assert settings.get("git.enabled") is False, (
            "git.enabled should be false"
        )
        assert settings.get("git.autoRepositoryDetection") is False, (
            "git.autoRepositoryDetection should be false"
        )

    def test_remote_user_is_vscode(self, devcontainer):
        """Verify remoteUser is set to vscode."""
        assert devcontainer.get("remoteUser") == "vscode", (
            "remoteUser should be 'vscode'"
        )


class TestMountEscaping:
    """Tests for mount path escaping."""

    @pytest.fixture
    def devcontainer(self):
        """Load devcontainer.json if it exists."""
        if not DEVCONTAINER_FILE.exists():
            pytest.skip("devcontainer.json not found - run setup first")
        with open(DEVCONTAINER_FILE) as f:
            return json.load(f)

    def test_localworkspacefolder_preserved(self, devcontainer):
        """Verify ${localWorkspaceFolder} is preserved in mounts."""
        mounts = devcontainer.get("mounts", [])
        for mount in mounts:
            if "source=" in mount:
                # Check that variable syntax is preserved
                assert "${localWorkspaceFolder}" in mount or "localWorkspaceFolder" not in mount, (
                    f"Mount variable incorrectly escaped: {mount}"
                )

    def test_no_empty_source_paths(self, devcontainer):
        """Verify no mount has an empty source path."""
        mounts = devcontainer.get("mounts", [])
        for mount in mounts:
            if "source=" in mount:
                # Extract source value
                parts = mount.split(",")
                source_part = next((p for p in parts if p.startswith("source=")), None)
                if source_part:
                    source_value = source_part.replace("source=", "")
                    assert source_value != "", f"Empty source in mount: {mount}"
                    assert source_value != "${}", f"Empty variable in mount: {mount}"
