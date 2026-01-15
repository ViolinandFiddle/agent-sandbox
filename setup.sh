#!/bin/bash
# ==============================================================================
# AGENT SANDBOX - Mac/Linux Setup Script
# ==============================================================================
# PURPOSE: Configures the Agent Sandbox for your Mac or Linux machine.
#
# WHAT IT DOES:
#   1. Prompts you for Python version and package tier preferences
#   2. Discovers sibling Git repositories to mount
#   3. Generates config.json (your preferences)
#   4. Generates .devcontainer/devcontainer.json (container settings)
#   5. Generates workspace.code-workspace (multi-folder workspace)
#
# USAGE: ./setup.sh
# ==============================================================================

set -e

VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/config.json"
WORKSPACE_FILE="${SCRIPT_DIR}/workspace.code-workspace"
DEVCONTAINER_FILE="${SCRIPT_DIR}/.devcontainer/devcontainer.json"
PARENT_DIR="$(dirname "$SCRIPT_DIR")"

# ------------------------------------------------------------------------------
# HELP & VERSION
# ------------------------------------------------------------------------------

show_help() {
    echo "Agent Sandbox Setup Script"
    echo ""
    echo "Usage: ./setup.sh [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -h, --help      Show this help message"
    echo "  -v, --version   Show version information"
    echo ""
    echo "This script configures the Agent Sandbox development container."
    echo "Run it from outside the container on your host machine."
    exit 0
}

show_version() {
    echo "Agent Sandbox v${VERSION}"
    exit 0
}

# Parse arguments
case "${1:-}" in
    -h|--help) show_help ;;
    -v|--version) show_version ;;
esac

# ------------------------------------------------------------------------------
# PRE-FLIGHT CHECKS
# ------------------------------------------------------------------------------

# Check if running inside container
if [ -f "/.dockerenv" ] || [ "$SANDBOX_ACTIVE" = "true" ]; then
    echo "Already inside container, skipping setup."
    exit 0
fi

# Check Docker is running
if ! docker info > /dev/null 2>&1; then
    echo ""
    echo "ERROR: Docker is not running."
    echo "Please start Docker Desktop and try again."
    echo "Download: https://www.docker.com/products/docker-desktop/"
    exit 1
fi

# ------------------------------------------------------------------------------
# CHECK EXISTING CONFIG
# ------------------------------------------------------------------------------

if [ -f "$CONFIG_FILE" ]; then
    echo ""
    echo "An existing configuration was found."
    read -p "Would you like to reconfigure? (y/N): " RECONFIGURE
    if [ "$RECONFIGURE" != "y" ] && [ "$RECONFIGURE" != "Y" ]; then
        echo "Using existing configuration."
        exit 0
    fi
fi

# ------------------------------------------------------------------------------
# SETUP WIZARD
# ------------------------------------------------------------------------------

clear
echo "================================================================"
echo "  AGENT SANDBOX - Setup Wizard"
echo "================================================================"
echo ""

# Step 1: Python Version
echo "Step 1: Python Version"
echo "[1] Python 3.11"
echo "[2] Python 3.12"
echo "[3] Python 3.13 (Default)"
read -p "Enter choice [3]: " PYTHON_CHOICE
case $PYTHON_CHOICE in
    1) PYTHON_VERSION="3.11" ;;
    2) PYTHON_VERSION="3.12" ;;
    *) PYTHON_VERSION="3.13" ;;
esac

# Step 2: Package Tier
echo ""
echo "Step 2: Package Tier"
echo "[1] PhD Baseline - NumPy, Pandas, Matplotlib, Jupyter (Default)"
echo "[2] Modern AI    - Adds PyTorch, Transformers, JAX"
echo "[3] Full Suite   - Adds Dask, Polars, Plotly"
echo "[4] Barebones    - Python only, no packages"
read -p "Enter choice [1]: " BUILD_CHOICE
case $BUILD_CHOICE in
    2) BUILD_TYPE="ai" ;;
    3) BUILD_TYPE="full" ;;
    4) BUILD_TYPE="barebones" ;;
    *) BUILD_TYPE="basic" ;;
esac

# Step 3: LaTeX
echo ""
echo "Step 3: LaTeX Support (adds ~2GB to image)"
read -p "Install LaTeX? (y/N) [N]: " LATEX_CHOICE
if [ "$LATEX_CHOICE" = "y" ] || [ "$LATEX_CHOICE" = "Y" ]; then
    INSTALL_LATEX="true"
else
    INSTALL_LATEX="false"
fi

# Resource Check
echo ""
echo "Checking Resources..."
DOCKER_MEM=$(docker info --format '{{.MemTotal}}' 2>/dev/null || echo "0")
if [ "$DOCKER_MEM" -lt 7516192768 ] && { [ "$BUILD_TYPE" = "ai" ] || [ "$BUILD_TYPE" = "full" ]; }; then
    MEM_GB=$(awk "BEGIN {printf \"%.1f\", $DOCKER_MEM / 1073741824}" 2>/dev/null || echo "N/A")
    echo "⚠️  WARNING: Low Docker Memory detected ($MEM_GB GB)"
    echo "   The AI and Full suites require at least 8GB of RAM for a reliable build."
    echo "   Please increase memory in Docker Desktop: Settings -> Resources -> Memory."
    read -p "   Continue anyway? (y/N) [N]: " CONTINUE
    if [ "$CONTINUE" != "y" ] && [ "$CONTINUE" != "Y" ]; then
        exit 1
    fi
elif [ "$DOCKER_MEM" -ne 0 ]; then
    MEM_GB=$(awk "BEGIN {printf \"%.1f\", $DOCKER_MEM / 1073741824}" 2>/dev/null || echo "N/A")
    echo "  Docker Memory: $MEM_GB GB - OK"
else
    echo "  Could not determine Docker memory limits. Ensure Docker is running."
fi

# ------------------------------------------------------------------------------
# DISCOVER SIBLING REPOSITORIES
# ------------------------------------------------------------------------------

echo ""
echo "Discovering Repositories..."
REPOS=()
for dir in "$PARENT_DIR"/*/; do
    dir_name=$(basename "$dir")
    if [ "$dir_name" = "agent-sandbox" ]; then continue; fi
    if [ -d "$dir/.git" ]; then
        REPOS+=("$dir_name")
        echo "  Found: $dir_name"
    fi
done

if [ ${#REPOS[@]} -eq 0 ]; then
    echo "  No sibling repositories found."
    echo "  Place your Git repos next to agent-sandbox folder."
fi

# ------------------------------------------------------------------------------
# SAVE CONFIG.JSON
# ------------------------------------------------------------------------------

REPOS_JSON=$(printf '"%s",' "${REPOS[@]}" | sed 's/,$//')
cat > "$CONFIG_FILE" << EOF
{
    "python_version": "$PYTHON_VERSION",
    "build_type": "$BUILD_TYPE",
    "install_latex": $INSTALL_LATEX,
    "discovered_repos": [$REPOS_JSON],
    "created_at": "$(date -Iseconds)"
}
EOF
echo ""
echo "Saved: config.json"

# ------------------------------------------------------------------------------
# GENERATE DEVCONTAINER.JSON
# ------------------------------------------------------------------------------

# Build mounts array
MOUNTS_JSON=""
for repo in "${REPOS[@]}"; do
    if [ -n "$MOUNTS_JSON" ]; then
        MOUNTS_JSON+=","$'\n'
    fi
    escaped_repo=$(echo "$repo" | sed 's/\\/\\\\/g; s/"/\\"/g')
    MOUNTS_JSON+="        \"source=\${localWorkspaceFolder}/../${escaped_repo},target=/workspaces/${escaped_repo},type=bind\","
    MOUNTS_JSON+=$'\n'
    MOUNTS_JSON+="        \"target=/workspaces/${escaped_repo}/.git,type=tmpfs\""
done

cat > "$DEVCONTAINER_FILE" << DEVCONTAINER_EOF
{
    "name": "Agent Sandbox",
    "build": {
        "context": "..",
        "dockerfile": "Dockerfile",
        "args": {
            "PYTHON_VERSION": "${PYTHON_VERSION}",
            "BUILD_TYPE": "${BUILD_TYPE}",
            "INSTALL_LATEX": "${INSTALL_LATEX}"
        }
    },
    "mounts": [
${MOUNTS_JSON}
    ],
    "workspaceFolder": "/workspaces/agent-sandbox",
    "customizations": {
        "vscode": {
            "extensions": [
                "ms-python.python",
                "ms-python.vscode-pylance",
                "ms-toolsai.jupyter"
            ],
            "settings": {
                "git.enabled": false,
                "git.autoRepositoryDetection": false,
                "python.defaultInterpreterPath": "/opt/conda/envs/sandbox/bin/python"
            }
        }
    },
    "containerEnv": {
        "SANDBOX_ACTIVE": "true",
        "GIT_AUTHOR_EMAIL": "sandbox@localhost",
        "GIT_COMMITTER_EMAIL": "sandbox@localhost"
    },
    "remoteUser": "vscode"
}
DEVCONTAINER_EOF
echo "Saved: .devcontainer/devcontainer.json"

# ------------------------------------------------------------------------------
# GENERATE WORKSPACE.CODE-WORKSPACE
# ------------------------------------------------------------------------------

# Build folders array
FOLDERS_JSON='{ "name": "Agent Sandbox", "path": "." }'
for repo in "${REPOS[@]}"; do
    escaped_repo=$(echo "$repo" | sed 's/\\/\\\\/g; s/"/\\"/g')
    FOLDERS_JSON+=","$'\n'"        { \"name\": \"$escaped_repo\", \"path\": \"/workspaces/$escaped_repo\" }"
done

cat > "$WORKSPACE_FILE" << WORKSPACE_EOF
{
    "folders": [
        $FOLDERS_JSON
    ],
    "settings": {
        "git.enabled": false,
        "git.autoRepositoryDetection": false,
        "python.defaultInterpreterPath": "/opt/conda/envs/sandbox/bin/python",
        "files.autoSave": "afterDelay"
    }
}
WORKSPACE_EOF
echo "Saved: workspace.code-workspace"

# ------------------------------------------------------------------------------
# DONE
# ------------------------------------------------------------------------------

echo ""
echo "================================================================"
echo "  Setup Complete!"
echo "================================================================"
echo ""
echo "Next Steps:"
echo "  1. Open this folder in VS Code or Antigravity"
echo "  2. Click 'Reopen in Container' when prompted"
echo "  3. Wait for the container to build (first time takes a few minutes)"
echo ""