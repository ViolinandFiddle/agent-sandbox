#!/bin/bash
# ==============================================================================
# AGENT SANDBOX - Interactive Setup Script
# ==============================================================================
# PURPOSE: This script asks you a few questions and saves your choices.
# Those choices determine what gets installed in your container.
#
# HOW TO USE:
# This script runs automatically when you open the agent-sandbox folder in
# Antigravity. You don't need to run it manually.
#
# WHAT IT DOES:
# 1. Asks which Python version you want (3.11, 3.12, or 3.13)
# 2. Asks if you want basic Python or a full AI/science stack
# 3. Asks if you want LaTeX installed (for PDF export)
# 4. Discovers any git repositories next to this folder
# 5. Saves everything to config.json for the Dockerfile to use
#
# REQUIREMENTS:
# - Bash shell (built into Mac and Linux)
# - On Windows, this runs in Git Bash or WSL
# ==============================================================================

set -e  # Exit on any error

# Colors for prettier output (must be defined BEFORE any error messages)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color (reset)

trap 'echo -e "\n${RED}❌ ERROR: Setup failed at line $LINENO${NC}"; exit 1' ERR

# ==============================================================================
# DEPENDENCY CHECK
# ==============================================================================
# jq is required for JSON generation

if ! command -v jq &>/dev/null; then
    echo -e "${RED}ERROR: 'jq' is required but not installed.${NC}"
    echo ""
    echo "Install with:"
    echo "  Mac:    brew install jq"
    echo "  Ubuntu: sudo apt install jq"
    echo "  Windows: choco install jq  (in PowerShell)"
    echo ""
    echo "Or use setup.ps1 on Windows (no jq required)."
    exit 1
fi

# Get the directory where this script lives
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/config.json"
PARENT_DIR="$(dirname "$SCRIPT_DIR")"

# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================

# Print a header (used for section titles)
print_header() {
    echo ""
    printf '%b\n' "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    printf '%b\n' "${CYAN}║${NC}  $1"
    printf '%b\n' "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

# Print an info message
print_info() {
    printf '%b\n' "${BLUE}ℹ${NC}  $1"
}

# Print a success message
print_success() {
    printf '%b\n' "${GREEN}✓${NC}  $1"
}

# Print a warning message
print_warning() {
    printf '%b\n' "${YELLOW}⚠${NC}  $1"
}

# ==============================================================================
# CHECK IF RUNNING IN CONTAINER
# ==============================================================================
# If we're already inside a container, skip setup (it already ran)

if [ -f "/.dockerenv" ] || [ -n "$SANDBOX_ACTIVE" ]; then
    echo "Already inside container, skipping setup."
    exit 0
fi

# Check for non-interactive mode (e.g. when run by devcontainer.json in background)
if [ ! -t 0 ]; then
    echo "Using default configuration (non-interactive mode)."
    # Write default config if it doesn't exist
    if [ ! -f "$CONFIG_FILE" ]; then
        cat > "$CONFIG_FILE" << EOF
{
    "python_version": "3.13",
    "conda_dist": "miniconda",
    "build_type": "basic",
    "install_latex": false,
    "discovered_repos": [],
    "created_at": "$(date -Iseconds)"
}
EOF
        # Run generator to ensure devcontainer.json exists
        bash "${SCRIPT_DIR}/generate-devcontainer.sh"
    fi
    exit 0
fi

# ==============================================================================
# CHECK FOR EXISTING CONFIG
# ==============================================================================
# If config.json already exists, ask if user wants to reconfigure

if [ -f "$CONFIG_FILE" ]; then
    echo ""
    echo -e "${YELLOW}An existing configuration was found.${NC}"
    read -p "Would you like to reconfigure? (y/N): " RECONFIGURE
    if [[ ! "$RECONFIGURE" =~ ^[Yy]$ ]]; then
        print_info "Using existing configuration."
        exit 0
    fi
fi

# ==============================================================================
# WELCOME MESSAGE
# ==============================================================================

clear
print_header "🛡️  AGENT SANDBOX - Setup Wizard"

echo "This wizard will help you configure your isolated development environment."
echo "Your choices will be saved and used to build the container."
echo ""
echo -e "${YELLOW}Note:${NC} This only runs once. To reconfigure later, delete config.json"
echo "      and reopen the folder in Antigravity."
echo ""

# ==============================================================================
# STEP 1: PYTHON VERSION
# ==============================================================================

print_header "Step 1 of 4: Python Version"

echo "Which Python version would you like to use?"
echo ""
echo "  [1] Python 3.11  (LTS, most compatible with older packages)"
echo "  [2] Python 3.12  (Stable, good balance of features and compatibility)"  
echo "  [3] Python 3.13  (Latest, with newest features) [DEFAULT]"
echo ""

read -p "Enter your choice (1/2/3) [3]: " PYTHON_CHOICE

case "$PYTHON_CHOICE" in
    1) PYTHON_VERSION="3.11"; print_success "Selected Python 3.11" ;;
    2) PYTHON_VERSION="3.12"; print_success "Selected Python 3.12" ;;
    *) PYTHON_VERSION="3.13"; print_success "Selected Python 3.13 (default)" ;;
esac

# ==============================================================================
# STEP 2: CONDA DISTRIBUTION
# ==============================================================================

print_header "Step 2 of 4: Distribution"

echo "Which Conda distribution do you want to install?"
echo ""
echo "  [1] Miniconda (Recommended)"
echo "      - Lightweight (~100MB installer)"
echo "      - You install only what you need"
echo "      - Faster Docker build time"
echo ""
echo "  [2] Anaconda (Full)"
echo "      - Heavyweight (~1GB installer)"
echo "      - Comes with 250+ packages pre-installed"
echo "      - Slower download and build time"
echo ""

read -p "Enter your choice (1/2) [1]: " DIST_CHOICE

case "$DIST_CHOICE" in
    2) CONDA_DIST="anaconda"; print_success "Selected Anaconda (Full)" ;;
    *) CONDA_DIST="miniconda"; print_success "Selected Miniconda (default)" ;;
esac

# ==============================================================================
# STEP 3: BUILD TYPE
# ==============================================================================

print_header "Step 3 of 4: Build Type"

echo "What type of development will you be doing?"
echo ""
echo "  [1] BASIC    - Minimal Python installation"
echo "               - Best for: General scripting, web development"
echo "               - Includes: Python + pip + ipykernel"
echo "               - Size: ~500MB"
echo ""
echo "  [2] AI/SCIENCE - Full data science and ML stack"
echo "               - Best for: Data analysis, machine learning, research"
echo "               - Includes: NumPy, Pandas, SciPy, Matplotlib, Scikit-learn,"
echo "                          Jupyter, JupyterLab"
echo "               - Size: ~2GB"
echo ""
echo "  Note: If you selected Anaconda above, most of these are already included."
echo ""

read -p "Enter your choice (1/2) [1]: " BUILD_CHOICE

case "$BUILD_CHOICE" in
    2) BUILD_TYPE="ai"; print_success "Selected AI/Science build" ;;
    *) BUILD_TYPE="basic"; print_success "Selected Basic build (default)" ;;
esac

# ==============================================================================
# STEP 4: LATEX INSTALLATION
# ==============================================================================

print_header "Step 4 of 4: LaTeX Installation"

echo "Do you want to install LaTeX for PDF document generation?"
echo ""
echo "  LaTeX is used for:"
echo "  - Exporting Jupyter notebooks to PDF"
echo "  - Creating professional scientific documents"
echo "  - Rendering mathematical equations"
echo ""
echo -e "  ${YELLOW}WARNING:${NC} LaTeX (texlive-full) adds ~2GB to the image"
echo "           and takes 5-10 minutes to download."
echo ""

read -p "Install LaTeX? (y/N) [N]: " LATEX_CHOICE

if [[ "$LATEX_CHOICE" =~ ^[Yy]$ ]]; then
    INSTALL_LATEX="true"
    print_success "LaTeX will be installed"
else
    INSTALL_LATEX="false"
    print_success "Skipping LaTeX installation (default)"
fi

# ==============================================================================
# DISCOVER SIBLING REPOSITORIES
# ==============================================================================

print_header "Discovering Repositories..."

echo "Looking for git repositories in: $PARENT_DIR"
echo ""

REPOS=()
REPO_MOUNTS=""

for dir in "$PARENT_DIR"/*/; do
    dir_name=$(basename "$dir")
    
    # Skip the agent-sandbox folder itself
    if [ "$dir_name" = "agent-sandbox" ]; then
        continue
    fi
    
    # Check if it's a git repository
    if [ -d "$dir/.git" ]; then
        REPOS+=("$dir_name")
        print_success "Found repository: $dir_name"
    fi
done

if [ ${#REPOS[@]} -eq 0 ]; then
    print_warning "No git repositories found in $PARENT_DIR"
    print_info "Place your repositories next to the agent-sandbox folder."
else
    echo ""
    print_info "Found ${#REPOS[@]} repository(ies) to sandbox"
fi

# ==============================================================================
# SAVE CONFIGURATION
# ==============================================================================

print_header "Saving Configuration..."

# Create config.json with all the choices
# This file is read by devcontainer.json to set build arguments
cat > "$CONFIG_FILE" << EOF
{
    "python_version": "${PYTHON_VERSION}",
    "conda_dist": "${CONDA_DIST}",
    "build_type": "${BUILD_TYPE}",
    "install_latex": ${INSTALL_LATEX},
    "discovered_repos": $(printf '%s\n' "${REPOS[@]}" | jq -R . | jq -s .),
    "created_at": "$(date -Iseconds)"
}
EOF

print_success "Configuration saved to config.json"

# ==============================================================================
# GENERATE DEVCONTAINER.JSON WITH MOUNTS
# ==============================================================================
# Now we call the script that creates devcontainer.json with the discovered repos

echo ""
bash "${SCRIPT_DIR}/generate-devcontainer.sh"

# ==============================================================================
# SUMMARY
# ==============================================================================

print_header "📋 Configuration Summary"

echo "  Python Version:    ${PYTHON_VERSION}"
echo "  Build Type:        ${BUILD_TYPE}"
echo "  LaTeX Installed:   ${INSTALL_LATEX}"
echo "  Repositories:      ${#REPOS[@]} found"

for repo in "${REPOS[@]}"; do
    echo "                     - ${repo}"
done

echo ""
echo -e "${GREEN}══════════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Setup complete! The container will now build.${NC}"
echo -e "${GREEN}  This may take a few minutes on first run.${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════════${NC}"
echo ""

