#!/bin/bash
# ==============================================================================
# AGENT SANDBOX - Post-Create Script
# ==============================================================================
# PURPOSE: This script runs INSIDE the container after it's created.
# It sets up safety guardrails and prepares the workspace.
#
# CRITICAL: This file MUST have Unix (LF) line endings, not Windows (CRLF).
# The setup scripts automatically convert this file using dos2unix before
# execution. This is enforced by .gitattributes and the postCreateCommand.
#
# WHAT IT DOES:
# 1. Configures git to prevent any pushes (safety)
# 2. Creates a BLOCKING WRAPPER that prevents ALL git operations
#    → This is a SECURITY FEATURE, not a bug. Git is intentionally disabled.
# 3. Generates a workspace file listing all mounted repositories
# 4. Displays a welcome message with instructions
#
# WHEN IT RUNS:
# Automatically after the container is created (via postCreateCommand)
# ==============================================================================

set -e  # Exit on any error
trap 'echo "❌ ERROR: Post-create script failed at line $LINENO"; exit 1' ERR

# ==============================================================================
# SAFETY GUARDRAILS - CRITICAL SECTION
# ==============================================================================
# These settings make it very difficult to accidentally push to git.
# Even if someone somehow gets past the tmpfs mask, these prevent damage.

echo "🛡️  Setting up git safety guardrails..."
echo "  [1/4] Configuring base git settings..."

# Setting 1: Make git refuse to push by default (belt-and-suspenders)
# Use the real git binary if wrapper already exists (container rebuild scenario)
GIT_BIN="/usr/bin/git"
if [ -f /usr/bin/.git-real ]; then
    GIT_BIN="/usr/bin/.git-real"
fi
"$GIT_BIN" config --global push.default nothing

# Setting 2: Mark all workspaces as safe (required for mounted directories)
"$GIT_BIN" config --global --add safe.directory '*'

# ==============================================================================
# CRITICAL: Replace git binary with blocking wrapper
# ==============================================================================
# This is more secure than an alias because it blocks ALL git calls including:
#   - Direct binary calls: /usr/bin/git
#   - Subshell calls: $(git status)
#   - Other programs calling git
#
# The real git is preserved but hidden for emergency use only.

# Move the real git binary to a hidden location
echo "  [2/4] Installing git blocking wrapper (requires sudo)..."
if [ -f /usr/bin/git ] && [ ! -f /usr/bin/.git-real ]; then
    sudo mv /usr/bin/git /usr/bin/.git-real
    
    # Create the blocking wrapper
    sudo tee /usr/bin/git > /dev/null << 'GITWRAPPER'
#!/bin/bash
# ==============================================================================
# GIT BLOCKING WRAPPER - Agent Sandbox Security
# ==============================================================================
# This wrapper replaces the real git binary to prevent ALL git operations.
# The real git is at /usr/bin/.git-real (for emergencies only).

echo ""
echo "╔══════════════════════════════════════════════════════════════════╗"
echo "║  🛑  GIT IS BLOCKED IN THIS SANDBOX                             ║"
echo "╠══════════════════════════════════════════════════════════════════╣"
echo "║  This is a SECURITY FEATURE to protect your repositories.       ║"
echo "║                                                                  ║"
echo "║  WHY: The .git folders are masked with empty filesystems,       ║"
echo "║       so git commands would fail or behave unexpectedly.        ║"
echo "║                                                                  ║"
echo "║  TO USE GIT:                                                     ║"
echo "║    1. Close this container (File > Close Remote Connection)    ║"
echo "║    2. Use git on your host machine                              ║"
echo "║    3. Changes you made are already saved to your real files    ║"
echo "╚══════════════════════════════════════════════════════════════════╝"
echo ""

# Exit with error to prevent any git operations
exit 1
GITWRAPPER

    sudo chmod +x /usr/bin/git
    
    # Restrict permissions on the real git binary to prevent bypass attempts
    # Only root can execute it (in case emergency recovery is needed)
    sudo chmod 700 /usr/bin/.git-real
    
    echo "  ✓ Git binary replaced with blocking wrapper"
    echo "  ✓ Real git binary secured (root access only)"
else
    echo "  ℹ  Git wrapper already installed or git not found"
fi

# Also set up the alias as a secondary layer (for shells that cache PATH)
mkdir -p /home/vscode/.local/bin
if ! grep -q "^alias git=" /home/vscode/.bashrc 2>/dev/null; then
    echo 'alias git="echo \"🛑 Git is blocked in sandbox. Use git on host machine.\" && false"' >> /home/vscode/.bashrc
fi

echo "  ✓ Git push.default set to 'nothing'"
echo "  ✓ Git blocking complete"

# ==============================================================================
# GENERATE WORKSPACE FILE
# ==============================================================================
# A workspace file tells Antigravity/VS Code to open multiple folders at once.
# We auto-generate this to include all discovered repositories.

echo ""
echo "📂 Generating workspace file..."
echo "  [3/4] Scanning for repositories..."

WORKSPACE_FILE="/workspaces/agent-sandbox/workspace.code-workspace"

# Start the workspace JSON
cat > "$WORKSPACE_FILE" << 'WORKSPACE_HEADER'
{
    // ==============================================================================
    // AUTO-GENERATED WORKSPACE FILE
    // ==============================================================================
    // This file was created automatically by the agent-sandbox setup.
    // It opens all your sandboxed repositories in one window.
    //
    // HOW TO USE:
    // 1. In Antigravity, go to File > Open Workspace from File...
    // 2. Select this file (workspace.code-workspace)
    // 3. All your repositories will open in the sidebar
    //
    // IMPORTANT: Changes to files are saved to your real repositories!
    //            Only git operations are blocked.
    // ==============================================================================
    
    "folders": [
        {
            "name": "📁 Agent Sandbox (Config)",
            "path": "/workspaces/agent-sandbox"
        }
WORKSPACE_HEADER

# Add each mounted repository
for dir in /workspaces/*/; do
    dir_name=$(basename "$dir")
    
    # Skip agent-sandbox (already added)
    if [ "$dir_name" = "agent-sandbox" ]; then
        continue
    fi
    
    # Escape special characters for JSON (quotes and backslashes)
    escaped_name=$(echo "$dir_name" | sed 's/\\/\\\\/g; s/"/\\"/g')
    
    # Add this folder to the workspace
    cat >> "$WORKSPACE_FILE" << WORKSPACE_FOLDER
        ,{
            "name": "🔒 ${escaped_name}",
            "path": "/workspaces/${escaped_name}"
        }
WORKSPACE_FOLDER
    
    echo "  ✓ Added: ${dir_name}"
done

# Close the JSON
cat >> "$WORKSPACE_FILE" << 'WORKSPACE_FOOTER'
    ],
    "settings": {
        // CRITICAL: Keep git disabled in the workspace
        "git.enabled": false,
        "git.autoRepositoryDetection": false,
        
        // Python settings
        "python.defaultInterpreterPath": "/opt/conda/envs/sandbox/bin/python",
        
        // Auto-save to prevent data loss
        "files.autoSave": "afterDelay",
        "files.autoSaveDelay": 1000
    }
}
WORKSPACE_FOOTER

echo "  ✓ Workspace file created: workspace.code-workspace"
echo "  [4/4] Finishing setup..."

# ==============================================================================
# WELCOME MESSAGE
# ==============================================================================

echo ""
echo "╔══════════════════════════════════════════════════════════════════╗"
echo "║                                                                  ║"
echo "║   🛡️  AGENT SANDBOX READY                                       ║"
echo "║                                                                  ║"
echo "╠══════════════════════════════════════════════════════════════════╣"
echo "║                                                                  ║"
echo "║   Your isolated development environment is configured.          ║"
echo "║                                                                  ║"
echo "║   NEXT STEP:                                                     ║"
echo "║   Open workspace.code-workspace to see all repositories.        ║"
echo "║                                                                  ║"
echo "║   SAFETY STATUS:                                                 ║"
echo "║   ✓ Git push.default = nothing                                 ║"
echo "║   ✓ Git blocking wrapper active                                 ║"
echo "║   ✓ Repository .git folders masked                             ║"
echo "║                                                                  ║"
echo "║   REMEMBER:                                                      ║"
echo "║   • File changes ARE saved to your real repositories           ║"
echo "║   • Git operations are BLOCKED (use git on host machine)       ║"
echo "║   • Close the container when done to apply changes             ║"
echo "║                                                                  ║"
echo "╚══════════════════════════════════════════════════════════════════╝"
echo ""
