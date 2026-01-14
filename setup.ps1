# ==============================================================================
# AGENT SANDBOX - Windows Setup Script (PowerShell)
# ==============================================================================
# PURPOSE: This is the Windows equivalent of setup.sh.
# It runs when you open the agent-sandbox folder in Antigravity on Windows.
#
# HOW TO USE:
# This script runs automatically. You don't need to run it manually.
# If you need to run it manually: Right-click > Run with PowerShell
# ==============================================================================

# PARAMETERS
# -Auto: Run non-interactively with defaults (Python 3.13, Miniforge, Basic, No LaTeX)
param([switch]$Auto)

# Configuration file path
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigFile = Join-Path $ScriptDir "config.json"
$ParentDir = Split-Path -Parent $ScriptDir

# ==============================================================================
# CHECK IF RUNNING IN CONTAINER
# ==============================================================================
# ELI5: This setup script runs on your HOST machine (Windows).
#       But if you rebuild the container, PowerShell might try to run this
#       script INSIDE the container. We detect this and skip to avoid errors.
#
# HOW: We check for /.dockerenv (Docker creates this) or SANDBOX_ACTIVE
#      environment variable (set in devcontainer.json).

if ((Test-Path "/.dockerenv") -or ($env:SANDBOX_ACTIVE -eq "true")) {
    Write-Host "Already inside container, skipping setup." -ForegroundColor Yellow
    exit 0
}

# ==============================================================================
# CHECK IF ALREADY CONFIGURED
# ==============================================================================
# If config.json exists, ask the user if they want to reconfigure.
# In -Auto mode, we respect the existing config and exit silently.

if (Test-Path $ConfigFile) {
    if ($Auto) {
        # ELI5: In auto mode, we don't ask questions. If a config exists,
        #       we assume it's correct and use it as-is.
        Write-Host "Using existing configuration." -ForegroundColor Cyan
        exit 0
    }
    
    Write-Host ""
    Write-Host "An existing configuration was found." -ForegroundColor Yellow
    $Reconfigure = Read-Host "Would you like to reconfigure? (y/N)"
    if ($Reconfigure -ne "y" -and $Reconfigure -ne "Y") {
        Write-Host "Using existing configuration." -ForegroundColor Cyan
        exit 0
    }
}

# ==============================================================================
# WELCOME
# ==============================================================================

Clear-Host
Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  AGENT SANDBOX - Setup Wizard                                 " -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This wizard will help you configure your isolated development environment."
Write-Host ""

# ==============================================================================
# STEP 1: PYTHON VERSION
# ==============================================================================

if (-not $Auto) {
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "  Step 1 of 4: Python Version" -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [1] Python 3.11  (LTS, most compatible)"
    Write-Host "  [2] Python 3.12  (Stable)"
    Write-Host "  [3] Python 3.13  (Latest) [DEFAULT]"
    Write-Host ""

    $PythonChoice = Read-Host "Enter your choice (1/2/3) [3]"

    switch ($PythonChoice) {
        "1" { $PythonVersion = "3.11"; Write-Host "[OK] Selected Python 3.11" -ForegroundColor Green }
        "2" { $PythonVersion = "3.12"; Write-Host "[OK] Selected Python 3.12" -ForegroundColor Green }
        default { $PythonVersion = "3.13"; Write-Host "[OK] Selected Python 3.13 (default)" -ForegroundColor Green }
    }
}
else {
    $PythonVersion = "3.13"
    Write-Host "[OK] Auto-selected Python 3.13" -ForegroundColor Green
}

# ==============================================================================
# STEP 2: PACKAGES (BUILD TYPE)
# ==============================================================================

# Miniforge (Mamba) is now hardcoded in Dockerfile
# $CondaDist was removed as a variable option

if (-not $Auto) {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "  Step 2 of 3: Package Tiers" -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [1] PhD Baseline  (Scientific Python, Jupyter, Ruff)"
    Write-Host "  [2] Modern AI     (Baseline + PyTorch CUDA 12.4, JAX)"
    Write-Host "  [3] Full Data Science (AI + Dask, Numba, Bokeh, etc.)"
    Write-Host "  [4] Barebones     (Python only - install packages yourself)"
    Write-Host ""

    $BuildChoice = Read-Host "Enter your choice (1/2/3/4) [1]"

    switch ($BuildChoice) {
        "2" { $BuildType = "ai"; Write-Host "[OK] Selected Modern AI Tier" -ForegroundColor Green }
        "3" { $BuildType = "full"; Write-Host "[OK] Selected Full Data Science Tier" -ForegroundColor Green }
        "4" { $BuildType = "barebones"; Write-Host "[OK] Selected Barebones Tier" -ForegroundColor Green }
        default { $BuildType = "basic"; Write-Host "[OK] Selected PhD Baseline (default)" -ForegroundColor Green }
    }
}
else {
    $BuildType = "basic"
    Write-Host "[OK] Auto-selected PhD Baseline" -ForegroundColor Green
}

# ==============================================================================
# STEP 4: LATEX
# ==============================================================================

if (-not $Auto) {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "  Step 4 of 4: LaTeX Installation" -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  LaTeX enables PDF export from Jupyter notebooks."
    Write-Host "  WARNING: Adds ~2GB to image size." -ForegroundColor Yellow
    Write-Host ""

    $LatexChoice = Read-Host "Install LaTeX? (y/N) [N]"

    if ($LatexChoice -eq "y" -or $LatexChoice -eq "Y") {
        $InstallLatex = "true"
        Write-Host "[OK] LaTeX will be installed" -ForegroundColor Green
    }
    else {
        $InstallLatex = "false"
        Write-Host "[OK] Skipping LaTeX (default)" -ForegroundColor Green
    }
}
else {
    $InstallLatex = "false"
    Write-Host "[OK] Auto-selected No LaTeX" -ForegroundColor Green
}

# ==============================================================================
# DISCOVER REPOSITORIES
# ==============================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  Discovering Repositories..." -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

$Repos = @()

Get-ChildItem -Path $ParentDir -Directory | ForEach-Object {
    $DirName = $_.Name
    $GitPath = Join-Path $_.FullName ".git"
    
    if ($DirName -ne "agent-sandbox" -and (Test-Path $GitPath)) {
        $Repos += $DirName
        Write-Host "  [OK] Found repository: $DirName" -ForegroundColor Green
    }
}

if ($Repos.Count -eq 0) {
    Write-Host "  [!] No git repositories found" -ForegroundColor Yellow
}
else {
    Write-Host ""
    Write-Host "  Found $($Repos.Count) repository(ies)" -ForegroundColor Cyan
}

# ==============================================================================
# SAVE CONFIGURATION
# ==============================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  Saving Configuration..." -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan



$Config = @{
    python_version   = $PythonVersion
    # conda_dist removed (hardcoded to miniforge)
    build_type       = $BuildType
    install_latex    = ($InstallLatex -eq "true")
    discovered_repos = $Repos
    created_at       = (Get-Date -Format "o")
} | ConvertTo-Json -Depth 3

$Config | Out-File -FilePath $ConfigFile -Encoding UTF8

Write-Host "  [OK] Configuration saved" -ForegroundColor Green

# ==============================================================================
# GENERATE DEVCONTAINER.JSON WITH MOUNTS
# ==============================================================================

Write-Host ""
Write-Host "> Generating devcontainer.json..."

$DevContainerDir = Join-Path $ScriptDir ".devcontainer"
$DevContainerFile = Join-Path $DevContainerDir "devcontainer.json"

# Generate Mounts JSON string
$MountsList = @()
foreach ($Repo in $Repos) {
    if ($Repo -ne "agent-sandbox") {
        # Escape repo name for JSON (handle spaces and special chars)
        $EscapedRepo = $Repo -replace '\\', '\\' -replace '"', '\"'
        # Bind mount
        $MountsList += "        `"source=`${localWorkspaceFolder}/../$EscapedRepo,target=/workspaces/$EscapedRepo,type=bind`""
        # tmpfs overlay
        $MountsList += "        `"target=/workspaces/$EscapedRepo/.git,type=tmpfs`""
    }
}

if ($MountsList.Count -eq 0) {
    $MountsString = "        // No sibling repositories detected.`n        // Place git repos next to agent-sandbox and rebuild."
}
else {
    $MountsString = $MountsList -join ",`n"
}

# Generate the JSON content
$DevContainerContent = @"
{
    // ==========================================================================
    // AGENT SANDBOX - Dev Container Configuration
    // ==========================================================================
    // AUTO-GENERATED by setup.ps1
    // To regenerate: delete this file and config.json, then rebuild container.
    //
    // This file configures an isolated development environment that:
    // 1. Mounts your sibling repositories for file editing
    // 2. Masks .git folders to prevent git operations
    // 3. Provides a safe sandbox for AI coding assistants
    // ==========================================================================

    "name": "Agent Sandbox",

    // Build configuration
    "build": {
        "context": "..",
        "dockerfile": ".devcontainer/Dockerfile",
        "args": {
            "PYTHON_VERSION": "$PythonVersion",
            "BUILD_TYPE": "$BuildType",
            "INSTALL_LATEX": "$InstallLatex"
        }
    },

    // Mounts: Your repositories + tmpfs overlays on .git folders
    // These were auto-discovered from sibling directories
    //
    // IMPORTANT: Mount order matters! For each repo:
    //   1. First: bind mount the entire repo (read-write access to files)
    //   2. Second: tmpfs overlay on .git (masks git data with empty RAM disk)
    // The devcontainer spec processes mounts sequentially, ensuring tmpfs
    // correctly overlays the bind-mounted .git directory.
    "mounts": [
        "source=${localWorkspaceFolder},target=/workspaces/agent-sandbox,type=bind",
$MountsString
    ],

    // Post-create setup (git safety, workspace generation)
    // Uses polling loop to handle Windows mount lag robustly
    // Improved error handling shows failures instead of hiding them
    "postCreateCommand": "bash -c 'echo \`"🔍 Waiting for mount...\`"; SCRIPT=/workspaces/agent-sandbox/.devcontainer/post-create.sh; for i in `$(seq 1 10); do if [ -f `$SCRIPT ]; then echo \`"✓ Mount ready\`"; break; fi; echo \`"  Retry `$i/10...\`"; sleep 1; done; if [ -f `$SCRIPT ]; then sudo dos2unix `$SCRIPT 2>/dev/null || true; sudo bash `$SCRIPT || echo \`"⚠️ Post-create script failed with exit code `$?\`"; else echo \`"❌ ERROR: post-create.sh not found at `$SCRIPT\`"; fi'",

    // Open in the sandbox folder
    "workspaceFolder": "/workspaces/agent-sandbox",

    // IDE customizations (Antigravity/VS Code)
    "customizations": {
        "vscode": {
            "extensions": [
                "ms-python.python",
                "ms-python.vscode-pylance",
                "ms-toolsai.jupyter",
                "ms-toolsai.jupyter-renderers"
            ],
            "settings": {
                // CRITICAL: Git is disabled for safety
                "git.enabled": false,
                "git.autoRepositoryDetection": false,
                "git.ignoredRepositories": ["*"],
                
                // Python environment
                "python.defaultInterpreterPath": "/opt/conda/envs/sandbox/bin/python",
                
                // Auto-save enabled
                "files.autoSave": "afterDelay",
                "files.autoSaveDelay": 1000
            }
        }
    },

    // Environment markers
    "containerEnv": {
        "SANDBOX_ACTIVE": "true",
        "GIT_AUTHOR_EMAIL": "sandbox@localhost",
        "GIT_COMMITTER_EMAIL": "sandbox@localhost"
    },

    "remoteUser": "vscode"
}
"@

$DevContainerContent | Out-File -FilePath $DevContainerFile -Encoding UTF8
Write-Host "  [OK] devcontainer.json generated successfully"

# ==============================================================================
# SUMMARY
# ==============================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  Setup complete! The container will now build.               " -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  Python Version: $PythonVersion"
Write-Host "  Build Type:     $BuildType"
Write-Host "  LaTeX:          $InstallLatex"
Write-Host "  Repositories:   $($Repos.Count)"
Write-Host ""
