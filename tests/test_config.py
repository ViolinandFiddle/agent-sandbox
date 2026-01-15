"""
Agent Sandbox - Configuration Validation Tests

Tests to validate config.json schema and values after setup.
"""

import json
from pathlib import Path

import pytest

# Find the root directory (agent-sandbox)
ROOT_DIR = Path(__file__).parent.parent
CONFIG_FILE = ROOT_DIR / "config.json"


class TestConfigJson:
    """Tests for config.json validation."""

    @pytest.fixture
    def config(self):
        """Load config.json if it exists."""
        if not CONFIG_FILE.exists():
            pytest.skip("config.json not found - run setup first")
        with open(CONFIG_FILE) as f:
            return json.load(f)

    def test_config_exists(self):
        """Verify config.json exists after setup."""
        assert CONFIG_FILE.exists(), (
            "config.json not found. Run setup.ps1 or setup.sh first."
        )

    def test_required_fields(self, config):
        """Verify all required fields are present."""
        required_fields = [
            "python_version",
            "build_type",
            "install_latex",
            "discovered_repos",
            "created_at",
        ]
        for field in required_fields:
            assert field in config, f"Missing required field: {field}"

    def test_python_version_valid(self, config):
        """Verify Python version is a valid option."""
        valid_versions = ["3.11", "3.12", "3.13"]
        assert config["python_version"] in valid_versions, (
            f"Invalid python_version: {config['python_version']}"
        )

    def test_build_type_valid(self, config):
        """Verify build type is a valid option."""
        valid_types = ["basic", "ai", "full", "barebones"]
        assert config["build_type"] in valid_types, (
            f"Invalid build_type: {config['build_type']}"
        )

    def test_install_latex_is_boolean(self, config):
        """Verify install_latex is a boolean."""
        assert isinstance(config["install_latex"], bool), (
            "install_latex should be a boolean"
        )

    def test_discovered_repos_is_list(self, config):
        """Verify discovered_repos is a list."""
        assert isinstance(config["discovered_repos"], list), (
            "discovered_repos should be a list"
        )

    def test_discovered_repos_contains_strings(self, config):
        """Verify all items in discovered_repos are strings."""
        for repo in config["discovered_repos"]:
            assert isinstance(repo, str), (
                f"Repo name should be string, got: {type(repo)}"
            )

    def test_created_at_is_iso_format(self, config):
        """Verify created_at is a valid ISO timestamp."""
        from datetime import datetime

        try:
            # Try parsing as ISO format
            datetime.fromisoformat(config["created_at"].replace("Z", "+00:00"))
        except ValueError:
            pytest.fail(f"Invalid ISO timestamp: {config['created_at']}")


class TestConfigValues:
    """Tests for config value sanity checks."""

    @pytest.fixture
    def config(self):
        """Load config.json if it exists."""
        if not CONFIG_FILE.exists():
            pytest.skip("config.json not found - run setup first")
        with open(CONFIG_FILE) as f:
            return json.load(f)

    def test_repos_exist_on_disk(self, config):
        """Verify discovered repos actually exist as sibling directories."""
        parent_dir = ROOT_DIR.parent
        for repo in config["discovered_repos"]:
            repo_path = parent_dir / repo
            assert repo_path.exists(), (
                f"Discovered repo not found: {repo_path}"
            )

    def test_repos_are_git_repos(self, config):
        """Verify discovered repos have .git directories."""
        parent_dir = ROOT_DIR.parent
        for repo in config["discovered_repos"]:
            git_path = parent_dir / repo / ".git"
            assert git_path.exists(), (
                f"Repo missing .git directory: {repo}"
            )
