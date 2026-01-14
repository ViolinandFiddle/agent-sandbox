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

# Configuration file path
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigFile = Join-Path $ScriptDir "config.json"
$ParentDir = Split-Path -Parent $ScriptDir

# PARAMETERS
# -Auto: Run non-interactively with defaults (Python 3.13, Miniconda, Basic, No LaTeX)
param([switch]$Auto)

# ==============================================================================
# CHECK IF RUNNING IN CONTAINER
# ==============================================================================
# If we're already inside a container, skip setup (it already ran)

if ((Test-Path "/.dockerenv") -or ($env:SANDBOX_ACTIVE -eq "true")) {
    Write-Host "Already inside container, skipping setup." -ForegroundColor Yellow
    exit 0
}

# ==============================================================================
# CHECK IF ALREADY CONFIGURED
# ==============================================================================

if (Test-Path $ConfigFile) {
    if ($Auto) {
        # prioritizing existing config in auto mode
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
# STEP 2: CONDA DISTRIBUTION
# ==============================================================================

if (-not $Auto) {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "  Step 2 of 4: Distribution" -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [1] Miniconda (Recommended) - Lightweight (~100MB)"
    Write-Host "  [2] Anaconda (Full) - Heavyweight (~1GB, 250+ packages)"
    Write-Host ""

    $DistChoice = Read-Host "Enter your choice (1/2) [1]"

    switch ($DistChoice) {
        "2" { $CondaDist = "anaconda"; Write-Host "[OK] Selected Anaconda (Full)" -ForegroundColor Green }
        default { $CondaDist = "miniconda"; Write-Host "[OK] Selected Miniconda (default)" -ForegroundColor Green }
    }
}
else {
    $CondaDist = "miniconda"
    Write-Host "[OK] Auto-selected Miniconda" -ForegroundColor Green
}

# ==============================================================================
# STEP 3: BUILD TYPE
# ==============================================================================

if (-not $Auto) {
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "  Step 3 of 4: Build Type" -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [1] BASIC     - Minimal Python"
    Write-Host "  [2] AI/SCIENCE - Full data science stack"
    Write-Host ""

    if ($CondaDist -eq "anaconda") {
        Write-Host "  Note: With Anaconda, most libraries are already included." -ForegroundColor Yellow
    }

    $BuildChoice = Read-Host "Enter your choice (1/2) [1]"

    switch ($BuildChoice) {
        "2" { $BuildType = "ai"; Write-Host "[OK] Selected AI/Science build" -ForegroundColor Green }
        default { $BuildType = "basic"; Write-Host "[OK] Selected Basic build (default)" -ForegroundColor Green }
    }
}
else {
    $BuildType = "basic"
    Write-Host "[OK] Auto-selected Basic build" -ForegroundColor Green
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
    conda_dist       = $CondaDist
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
        "dockerfile": "Dockerfile",
        "args": {
            "PYTHON_VERSION": "$PythonVersion",
            "CONDA_DIST": "$CondaDist",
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
$MountsString
    ],

    // Post-create setup (git safety, workspace generation)
    "postCreateCommand": "bash /workspaces/agent-sandbox/.devcontainer/post-create.sh",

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
