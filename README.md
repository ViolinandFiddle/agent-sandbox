# 🛡️ Agent Sandbox

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Python: 3.11--3.13](https://img.shields.io/badge/Python-3.11--3.13-blue.svg)](https://python.org)
[![Docker](https://img.shields.io/badge/Docker-Ready-blue.svg)](https://www.docker.com/)

> **A secure, isolated development environment for AI coding assistants.**

Agent Sandbox provides a containerized environment where AI agents can safely read and write code **without any risk of accidental Git commits or pushes**. Git operations are physically disabled inside the container, ensuring your remote repositories remain untouched by AI errors.

---

## ⚡ Quick Start

> [!NOTE]
> **Extensions**: You must manually add your desired extensions (the container starts with none; install them from your local environment). **Ensure no Git extensions are added** to maintain the sandbox's integrity.

### 1. Prerequisites
*   **Docker Desktop**: Must be installed and running.
*   **IDE**: [Antigravity](https://antigravity.dev/) (Recommended) or **VS Code** with the *Dev Containers* extension.

### 2. Setup (30 Seconds)
1.  **Project Layout**: Place your repositories next to the `agent-sandbox` folder:
    ```text
    📁 parent-folder/
    ├── 📁 agent-sandbox/      ← This repository
    ├── 📁 my-project-1/       ← Your Git repos (auto-discovered)
    └── 📁 my-project-2/
    ```
2.  **Initialize**:
    *   **Windows**: Right-click `setup.ps1` → *Run with PowerShell*.
    *   **macOS/Linux**: Run `./setup.sh` in your terminal.
    *   *Note: Select your preferred Python version (3.11 Recommended, 3.12, or 3.13) during this step.*
3.  **Launch**:
    *   Open `agent-sandbox` in your IDE.
    *   Click **Reopen in Container** when prompted. Or, click blue button in bottom-left corner and select "Reopen in Container".
    *   Wait for the build to complete (first run may take a few minutes).

---

## 🔒 Security Architecture

```text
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

### Multi-Layer Protection
| Layer | Mechanism |
| :--- | :--- |
| **Binary Block** | The `git` command is replaced by a script that prevents execution. |
| **Shadow Mounts** | Sibling `.git` folders are mounted as `tmpfs` (empty/hidden) in the container. |
| **IDE Shield** | Workspace settings explicitly set `git.enabled: false`. |
| **User Isolation** | Runs as root for simplified permissions. |

---

## 🚀 Operating in the Sandbox

Inside this sandbox, you can empower your AI agent with maximum autonomy without risking your Git history.

### Maximum Velocity Mode (Antigravity)
Because Git is physically blocked, you can safely allow the agent to work autonomously.

1.  **Enable Auto-Pilot**:
    *   Go to **Settings** (`Ctrl+,`).
    *   Search for **Agent Review Policy**.
    *   Set it to `Always Proceed`.
2.  **Enable Auto-Terminal**:
    *   Search for **Terminal Execution Policy**.
    *   Set it to `Always Proceed`.

> [!IMPORTANT]
> **Safety Protocol**: When you finish working in the sandbox and return to a standard project on your Host machine, remember to change these settings back to **Request Review** to maintain manual control over your production repositories.

---

## 📦 Package Tiers

Choose your environment during setup to balance image size and capability:

| Tier | Build Type | Included Stack |
| :--- | :--- | :--- |
| **Barebones** | `barebones` | Clean Python environment only. |
| **PhD Baseline** | `basic` | NumPy, Pandas, SciPy, Matplotlib, Jupyter (Default). |
| **Modern AI** | `ai` | + PyTorch (GPU/CPU), Transformers, JAX, Lightning. |
| **Full Suite** | `full` | + Dask, Polars, Plotly, PyArrow, Bokeh, Numba. |

---

## 🔄 Reconfiguration

To update Python versions, package tiers, or scan for new repositories:
1.  Run the setup script again (`setup.ps1` or `./setup.sh`).
2.  Choose **Yes** to reconfigure.
3.  **Rebuild**: Open Command Palette (`Ctrl+Shift+P`) → *Dev Containers: Rebuild Container*.

---

## ✅ Verifying Installation

Verify the security and integrity of your sandbox by running the verification script **inside the container**:

```bash
./verify_environment.sh
```

This script validates:
*   Git blocking mechanism
*   Package installations (per tier)
*   Jupyter kernel registration
*   Controls environment (IDAES/Pyomo)

---

## ❓ Troubleshooting

### 💡 Low-RAM Laptops (≤16GB)

If you experience slow builds or memory issues, configure WSL2 to limit memory usage:

1. Create/edit `C:\Users\<YourUsername>\.wslconfig`
2. Add the following content:
   ```ini
   [wsl2]
   memory=8GB
   swap=4GB
   ```
3. Restart WSL: Run `wsl --shutdown` then reopen Docker Desktop.

### Docker is not running
Ensure Docker Desktop is active. If errors persist, restart the Docker daemon.

### Container build hangs
1. Use `Ctrl+Shift+P` to open the Command Palette.
2. Select **Developer: Reload Window**.
3. The build should resume; if not, try a **Rebuild Container**.

### Repositories not appearing
Repositories must be **sibling folders** to `agent-sandbox`. They must contain a `.git` directory to be auto-discovered by the setup scripts.

### How do I use Git?
Close the container or IDE, then use your **Host machine's terminal**. This separation is the core security feature of the sandbox.

---

## 📋 Configuration Reference

### config.json (Example)
```json
{
    "python_version": "3.11",
    "build_type": "basic",
    "install_latex": false,
    "discovered_repos": ["my-project-1", "my-project-2"],
    "created_at": "2026-01-15T10:30:00Z"
}
```

---

## 📄 License

Distributed under the MIT License. See `LICENSE` for more information.

---
*Crafted for secure, high-velocity AI-assisted development.*