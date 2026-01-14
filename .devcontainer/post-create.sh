#!/bin/bash
# ==============================================================================
# AGENT SANDBOX - Post-Create Script
# ==============================================================================
# PURPOSE: Finalizes the container environment.
#
# ACTIONS:
# 1. Enforces git safety guardrails (Blocking Wrapper).
# 2. Generates the workspace file.
# 3. Sets permissions.
# ==============================================================================

set -e

echo "🛡️  Initializing Agent Sandbox..."

# ==============================================================================
# 1. GIT BLOCKING (SECURITY LAYER)
# ==============================================================================
# Replaces the git binary with a script that refuses to execute.

GIT_BIN="/usr/bin/git"
REAL_GIT="/usr/bin/.git-real"

if [ -f "$GIT_BIN" ] && [ ! -f "$REAL_GIT" ]; then
    echo "  🔒 Installing git blocking wrapper..."
    sudo mv "$GIT_BIN" "$REAL_GIT"
    
    # Create the blocker
    sudo tee "$GIT_BIN" > /dev/null << 'GITWRAPPER'
#!/bin/bash
echo "🛑 BLOCKED: Git is disabled in this sandbox for security."
echo "   Please close the container and use git on your host machine."
exit 1
GITWRAPPER

    sudo chmod +x "$GIT_BIN"
    # Lock down the real binary
    sudo chmod 700 "$REAL_GIT"
    echo "  ✓ Git has been blocked."
else
    echo "  ℹ  Git is already blocked."
fi

# ==============================================================================
# 2. GENERATE WORKSPACE FILE
# ==============================================================================
# Creates the .code-workspace file to easily open all repos.

WORKSPACE_FILE="/workspaces/agent-sandbox/workspace.code-workspace"
echo "  📂 Generating workspace file..."

cat > "$WORKSPACE_FILE" << 'HEADER'
{
	"folders": [
		{
			"name": "📁 Agent Sandbox (Config)",
			"path": "/workspaces/agent-sandbox"
		}
HEADER

# Add sibling directories found in /workspaces
for dir in /workspaces/*/; do
    dir_name=$(basename "$dir")
    if [ "$dir_name" = "agent-sandbox" ]; then continue; fi
    
    # Escape for JSON
    escaped_name=$(echo "$dir_name" | sed 's/\\/\\\\/g; s/"/\\"/g')
    
    cat >> "$WORKSPACE_FILE" << ITEM
		,{
			"name": "🔒 ${escaped_name}",
			"path": "/workspaces/${escaped_name}"
		}
ITEM
done

cat >> "$WORKSPACE_FILE" << 'FOOTER'
	],
	"settings": {
		"git.enabled": false,
		"git.autoRepositoryDetection": false,
		"python.defaultInterpreterPath": "/opt/conda/envs/sandbox/bin/python",
		"files.autoSave": "afterDelay"
	}
}
FOOTER

echo "  ✓ Workspace generated at: $WORKSPACE_FILE"

# ==============================================================================
# 3. COMPLETION
# ==============================================================================

echo "✅ Sandbox Ready."
echo "   To view your repos, open: File > Open Workspace from File..."