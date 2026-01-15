# Agent Sandbox - Test Suite

Validation tests for the Agent Sandbox setup and configuration.

## Prerequisites

```bash
pip install pytest
```

## Running Tests

```bash
# Run all tests with verbose output
python -m pytest tests/ -v

# Run a specific test file
python -m pytest tests/test_config.py -v

# Run with coverage (optional)
pip install pytest-cov
python -m pytest tests/ --cov=. --cov-report=term-missing
```

## Test Files

| File | Description |
|------|-------------|
| `test_config.py` | Validates `config.json` schema, types, and values |
| `test_devcontainer.py` | Validates `devcontainer.json` structure and security settings |

## What Gets Tested

### Configuration Tests (`test_config.py`)
- Required fields present (`python_version`, `build_type`, `install_latex`, etc.)
- Python version is valid (3.11, 3.12, or 3.13)
- Build type is valid (`barebones`, `basic`, `ai`, or `full`)
- Discovered repos exist on disk and have `.git` directories

### Devcontainer Tests (`test_devcontainer.py`)
- Valid JSON structure
- Build args match config values
- Each discovered repo has a bind mount
- Each repo has a `.git` tmpfs overlay (security)
- Git is disabled in VS Code settings
- Remote user is set to `vscode`

## Notes

- Tests skip gracefully if `config.json` or `devcontainer.json` don't exist
- Run `./setup.sh` or `setup.ps1` first to generate configuration files
