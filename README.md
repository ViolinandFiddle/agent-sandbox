# 🛡️ Agent Sandbox

> A secure, isolated development environment for AI coding assistants.

Agent Sandbox provides a containerized Python environment where AI agents can safely read and write your code **without any risk of accidental Git commits or pushes**. Git operations are completely disabled inside the container.

---

## ⚡ Quick Start

### Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (must be running)
- [VS Code](https://code.visualstudio.com/) or [Antigravity](https://antigravity.dev/) with the Dev Containers extension

### Setup (30 seconds)

1. **Place your repositories** next to the `agent-sandbox` folder:
   ```
   📁 parent-folder/
   ├── 📁 agent-sandbox/      ← This repository
   ├── 📁 my-project-1/       ← Your Git repos (auto-discovered)
   └── 📁 my-project-2/
   ```

2. **Run the setup script**:
   - **Windows**: Right-click `setup.ps1` → "Run with PowerShell"
   - **Mac/Linux**: Open terminal and run `./setup.sh`

3. **Open in container**:
   - Open the `agent-sandbox` folder in VS Code/Antigravity
   - Click "Reopen in Container" when prompted
   - Wait for the build (first time takes a few minutes)

4. **Start coding**: Open `workspace.code-workspace` to access all your repos

---

## 🔒 How It Works

```
┌─────────────────────────────────────────────────────────────────┐
│                         HOST MACHINE                            │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐  │
│  │ my-project/ │  │ other-repo/ │  │     agent-sandbox/      │  │
│  │   .git/  ✓  │  │   .git/  ✓  │  │  setup.sh, Dockerfile   │  │
│  └──────┬──────┘  └──────┬──────┘  └────────────┬────────────┘  │
│         │                │                      │               │
│         │   Git works    │                      │               │
│         │   normally     │                      │               │
└─────────┼────────────────┼──────────────────────┼───────────────┘
          │                │                      │
          ▼                ▼                      ▼
┌─────────────────────────────────────────────────────────────────┐
│                     CONTAINER (Sandbox)                         │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐  │
│  │ my-project/ │  │ other-repo/ │  │     agent-sandbox/      │  │
│  │  .git/ 🚫   │  │  .git/ 🚫   │  │    (workspace root)     │  │
│  │ (empty)     │  │ (empty)     │  │                         │  │
│  └─────────────┘  └─────────────┘  └─────────────────────────┘  │
│                                                                 │
│  🔒 git command → "Git is disabled in this sandbox"            │
│  📁 Files are editable, changes persist to host                │
└─────────────────────────────────────────────────────────────────┘
```

**Security layers:**
| Layer | Mechanism |
|-------|-----------|
| **Git Binary Blocked** | `git` command replaced with error script |
| **`.git` Folders Hidden** | Mounted as empty tmpfs (invisible to container) |
| **VS Code Git Disabled** | `git.enabled: false` in workspace settings |
| **Non-Root User** | Container runs as `vscode` user |

---

## 📦 Package Tiers

Choose your Python environment during setup:

| Tier | Build Type | Includes |
|------|------------|----------|
| **Barebones** | `barebones` | Python only |
| **PhD Baseline** | `basic` | NumPy, Pandas, SciPy, Matplotlib, Jupyter |
| **Modern AI** | `ai` | + PyTorch, Transformers, JAX, Lightning |
| **Full Suite** | `full` | + Dask, Polars, Plotly, Arrow |

---

## 📂 Project Structure

```
agent-sandbox/
├── .devcontainer/
│   ├── Dockerfile            # Container image definition
│   └── devcontainer.json     # Generated container settings
├── tests/                    # Validation test suite
│   ├── test_config.py        # Config schema tests
│   └── test_devcontainer.py  # Container config tests
├── setup.ps1                 # Windows setup script
├── setup.sh                  # Mac/Linux setup script
├── config.json               # Your saved preferences (generated)
├── workspace.code-workspace  # Multi-folder workspace (generated)
└── README.md
```

---

## 🔄 Reconfiguring

To change Python version, package tier, or re-scan for repositories:

1. Run the setup script again (`setup.ps1` or `./setup.sh`)
2. Choose "Yes" when asked to reconfigure
3. Rebuild the container: **Command Palette** → "Dev Containers: Rebuild Container"

---

## 🧪 Running Tests

Validate your setup configuration:

```bash
# Install pytest (if needed)
pip install pytest

# Run all tests
python -m pytest tests/ -v
```

---

## ❓ Troubleshooting

### "Docker is not running"
Start Docker Desktop and wait for it to fully load before running setup.

### Container build fails
1. Delete any existing container in Docker Desktop
2. Run the setup script again
3. Try **Command Palette** → "Dev Containers: Rebuild Container"

### Files not appearing
Your repositories must be **sibling folders** to `agent-sandbox`, not inside it. They must also contain a `.git` directory to be auto-discovered.

### Want to use Git?
Close VS Code, then use Git from your **host machine's terminal**. This is by design for security.

### Tests failing?
Run `./setup.sh` or `setup.ps1` first to generate the configuration files.

---

## 📋 Configuration Reference

### config.json
```json
{
    "python_version": "3.13",
    "build_type": "basic",
    "install_latex": false,
    "discovered_repos": ["my-project-1", "my-project-2"],
    "created_at": "2026-01-15T10:30:00Z"
}
```

### Build Type Values
| Value | Description |
|-------|-------------|
| `barebones` | Python only, no additional packages |
| `basic` | PhD Baseline - scientific computing stack |
| `ai` | Modern AI - adds machine learning frameworks |
| `full` | Full Suite - adds big data and visualization tools |

---

## 📄 License

MIT License - see [LICENSE](LICENSE) for details.

---

**Made with ❤️ for safe AI-assisted development**