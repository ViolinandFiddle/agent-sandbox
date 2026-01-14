#!/bin/bash
# ==============================================================================
# AGENT SANDBOX - Interactive Setup Script
# ==============================================================================
# Wraps the configuration logic and calls generate-devcontainer.sh
# ==============================================================================

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/config.json"
PARENT_DIR="$(dirname "$SCRIPT_DIR")"

# Dependency Check
if ! command -v jq &>/dev/null; then
    echo -e "❌ Error: 'jq' is required. Please install it (brew install jq / apt install jq)."
    exit 1
fi

# Auto Mode Check
AUTO_MODE="false"
for arg in "$@"; do
    if [ "$arg" = "--auto" ]; then AUTO_MODE="true"; fi
done

# Check if inside container
if [ -f "/.dockerenv" ] || [ -n "$SANDBOX_ACTIVE" ]; then
    echo "Already inside container. Skipping."
    exit 0
fi

# Check existing config
if [ -f "$CONFIG_FILE" ] && [ "$AUTO_MODE" = "false" ]; then
    echo -e "${YELLOW}Existing configuration found.${NC}"
    read -p "Reconfigure? (y/N) " reconfigure
    if [[ ! "$reconfigure" =~ ^[Yy]$ ]]; then
        echo "Using existing configuration."
        exit 0
    fi
fi

# Wizard
if [ "$AUTO_MODE" = "false" ]; then
    clear
    echo -e "${CYAN}======================================================${NC}"
    echo -e "${CYAN}  AGENT SANDBOX - Setup Wizard${NC}"
    echo -e "${CYAN}======================================================${NC}"
    
    # Python
    echo ""
    echo "  [1] Python 3.11"
    echo "  [2] Python 3.12"
    echo "  [3] Python 3.13 [Default]"
    read -p "  Choice [3]: " p_choice
    case "$p_choice" in
        1) P_VER="3.11" ;;
        2) P_VER="3.12" ;;
        *) P_VER="3.13" ;;
    esac

    # Build
    echo ""
    echo "  [1] PhD Baseline [Default]"
    echo "  [2] Modern AI"
    echo "  [3] Full Data Science"
    echo "  [4] Barebones"
    read -p "  Choice [1]: " b_choice
    case "$b_choice" in
        2) B_TYPE="ai" ;;
        3) B_TYPE="full" ;;
        4) B_TYPE="barebones" ;;
        *) B_TYPE="basic" ;;
    esac

    # LaTeX
    echo ""
    read -p "  Install LaTeX? (y/N) [N]: " l_choice
    if [[ "$l_choice" =~ ^[Yy]$ ]]; then I_LATEX="true"; else I_LATEX="false"; fi
else
    P_VER="3.13"; B_TYPE="basic"; I_LATEX="false"
fi

# Repo Discovery
REPOS=()
for dir in "$PARENT_DIR"/*/; do
    dir_name=$(basename "$dir")
    if [ "$dir_name" != "agent-sandbox" ] && [ -d "$dir/.git" ]; then
        REPOS+=("$dir_name")
    fi
done

# Save Config
cat > "$CONFIG_FILE" << EOF
{
    "python_version": "${P_VER}",
    "build_type": "${B_TYPE}",
    "install_latex": ${I_LATEX},
    "discovered_repos": $(printf '%s\n' "${REPOS[@]}" | jq -R . | jq -s .),
    "created_at": "$(date -Iseconds)"
}
EOF

# Generate
echo ""
bash "${SCRIPT_DIR}/generate-devcontainer.sh"

echo -e "\n${GREEN}Setup complete! You can now reopen in container.${NC}\n"