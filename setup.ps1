# ==============================================================================
# AGENT SANDBOX - Windows Setup Script
# ==============================================================================
# PURPOSE: Configures the Agent Sandbox for your Windows machine.
#
# WHAT IT DOES:
#   1. Prompts you for Python version and package tier preferences
#   2. Discovers sibling Git repositories to mount
#   3. Generates config.json (your preferences)
#   4. Generates .devcontainer/devcontainer.json (container settings)
#   5. Generates workspace.code-workspace (multi-folder workspace)
#
# USAGE: Right-click this file and select "Run with PowerShell"
#        Or run: .\setup.ps1 [-Help] [-Version] [-Auto]
# ==============================================================================

param(
    [switch]$Auto,
    [switch]$Help,
    [switch]$Version
)

$ScriptVersion = "1.0.0"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigFile = Join-Path $ScriptDir "config.json"
$WorkspaceFile = Join-Path $ScriptDir "workspace.code-workspace"
$ParentDir = Split-Path -Parent $ScriptDir

# ------------------------------------------------------------------------------
# HELP & VERSION
# ------------------------------------------------------------------------------

if ($Help) {
    Write-Host "Agent Sandbox Setup Script" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Usage: .\setup.ps1 [OPTIONS]"
    Write-Host ""
    Write-Host "Options:"
    Write-Host "  -Help       Show this help message"
    Write-Host "  -Version    Show version information"
    Write-Host "  -Auto       Non-interactive mode with defaults"
    Write-Host ""
    Write-Host "This script configures the Agent Sandbox development container."
    Write-Host "Run it from outside the container on your host machine."
    exit 0
}

if ($Version) {
    Write-Host "Agent Sandbox v$ScriptVersion"
    exit 0
}

# ------------------------------------------------------------------------------
# PRE-FLIGHT CHECKS
# ------------------------------------------------------------------------------

# Check if running inside container
if ((Test-Path "/.dockerenv") -or ($env:SANDBOX_ACTIVE -eq "true")) {
    Write-Host "Already inside container, skipping setup." -ForegroundColor Yellow
    exit 0
}

# Check Docker is installed and running
try {
    $null = docker info 2>&1
    if ($LASTEXITCODE -ne 0) { throw }
}
catch {
    Write-Host ""
    Write-Host "ERROR: Docker is not running." -ForegroundColor Red
    Write-Host "Please start Docker Desktop and try again." -ForegroundColor Red
    Write-Host "Download: https://www.docker.com/products/docker-desktop/" -ForegroundColor Yellow
    exit 1
}

# ------------------------------------------------------------------------------
# CHECK EXISTING CONFIG
# ------------------------------------------------------------------------------

if (Test-Path $ConfigFile) {
    if ($Auto) {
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

# ------------------------------------------------------------------------------
# SETUP WIZARD
# ------------------------------------------------------------------------------

Clear-Host
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  AGENT SANDBOX - Setup Wizard                                 " -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Python Version
if (-not $Auto) {
    Write-Host "Step 1: Python Version" -ForegroundColor Cyan
    Write-Host "[1] Python 3.11"
    Write-Host "[2] Python 3.12"
    Write-Host "[3] Python 3.13 (Default)"
    $PythonChoice = Read-Host "Enter choice [3]"
    switch ($PythonChoice) {
        "1" { $PythonVersion = "3.11" }
        "2" { $PythonVersion = "3.12" }
        default { $PythonVersion = "3.13" }
    }
}
else { $PythonVersion = "3.13" }

# Step 2: Package Tier
if (-not $Auto) {
    Write-Host "`nStep 2: Package Tier" -ForegroundColor Cyan
    Write-Host "[1] PhD Baseline - NumPy, Pandas, Matplotlib, Jupyter (Default)"
    Write-Host "[2] Modern AI    - Adds PyTorch, Transformers, JAX"
    Write-Host "[3] Full Suite   - Adds Dask, Polars, Plotly"
    Write-Host "[4] Barebones    - Python only, no packages"
    $BuildChoice = Read-Host "Enter choice [1]"
    switch ($BuildChoice) {
        "2" { $BuildType = "ai" }
        "3" { $BuildType = "full" }
        "4" { $BuildType = "barebones" }
        default { $BuildType = "basic" }
    }
}
else { $BuildType = "basic" }

# Step 3: LaTeX
if (-not $Auto) {
    Write-Host "`nStep 3: LaTeX Support (adds ~2GB to image)" -ForegroundColor Cyan
    $LatexChoice = Read-Host "Install LaTeX? (y/N) [N]"
    $InstallLatex = ($LatexChoice -match "^[Yy]$") ? "true" : "false"
}
else { $InstallLatex = "false" }

# Resource Check
Write-Host "`nChecking Resources..." -ForegroundColor Cyan
try {
    $DockerMem = docker info --format '{{.MemTotal}}'
    if ($DockerMem -lt 7516192768 -and ($BuildType -eq "ai" -or $BuildType -eq "full")) {
        Write-Host "⚠️  WARNING: Low Docker Memory detected ($([math]::round($DockerMem / 1GB, 1)) GB)" -ForegroundColor Yellow
        Write-Host "   The AI and Full suites require at least 8GB of RAM for a reliable build." -ForegroundColor Yellow
        Write-Host "   Please increase memory in Docker Desktop: Settings -> Resources -> Memory." -ForegroundColor Yellow
        $Continue = Read-Host "   Continue anyway? (y/N) [N]"
        if ($Continue -ne "y" -and $Continue -ne "Y") {
            exit 1
        }
    }
    else {
        Write-Host "  Docker Memory: $([math]::round($DockerMem / 1GB, 1)) GB - OK" -ForegroundColor Green
    }
}
catch {
    Write-Host "  Could not determine Docker memory limits. Ensure Docker is running." -ForegroundColor Yellow
}

# ------------------------------------------------------------------------------
# DISCOVER SIBLING REPOSITORIES
# ------------------------------------------------------------------------------

Write-Host "`nDiscovering Repositories..." -ForegroundColor Cyan
$Repos = @()
Get-ChildItem -Path $ParentDir -Directory | ForEach-Object {
    $DirName = $_.Name
    if ($DirName -ne "agent-sandbox" -and (Test-Path (Join-Path $_.FullName ".git"))) {
        $Repos += $DirName
        Write-Host "  Found: $DirName" -ForegroundColor Green
    }
}

if ($Repos.Count -eq 0) {
    Write-Host "  No sibling repositories found." -ForegroundColor Yellow
    Write-Host "  Place your Git repos next to agent-sandbox folder." -ForegroundColor Yellow
}

# ------------------------------------------------------------------------------
# SAVE CONFIG.JSON
# ------------------------------------------------------------------------------

$Config = @{
    python_version   = $PythonVersion
    build_type       = $BuildType
    install_latex    = ($InstallLatex -eq "true")
    discovered_repos = $Repos
    created_at       = (Get-Date -Format "o")
} | ConvertTo-Json -Depth 3
$Config | Out-File -FilePath $ConfigFile -Encoding UTF8
Write-Host "`nSaved: config.json" -ForegroundColor Green

# ------------------------------------------------------------------------------
# GENERATE DEVCONTAINER.JSON
# ------------------------------------------------------------------------------

$DevContainerFile = Join-Path (Join-Path $ScriptDir ".devcontainer") "devcontainer.json"

# Build mounts array
$MountsList = @()
foreach ($Repo in $Repos) {
    $EscapedRepo = $Repo -replace '\\', '\\' -replace '"', '\"'
    $MountsList += "        `"source=`$`{localWorkspaceFolder`}/../$EscapedRepo,target=/workspaces/$EscapedRepo,type=bind`""
    $MountsList += "        `"target=/workspaces/$EscapedRepo/.git,type=tmpfs`""
}
if ($MountsList.Count -eq 0) {
    $MountsString = ""
}
else {
    $MountsString = $MountsList -join ",`n"
}

$DevContainerContent = @"
{
    "name": "Agent Sandbox",
    "build": {
        "context": "..",
        "dockerfile": "Dockerfile",
        "args": {
            "PYTHON_VERSION": "$PythonVersion",
            "BUILD_TYPE": "$BuildType",
            "INSTALL_LATEX": "$InstallLatex"
        }
    },
    "mounts": [
$MountsString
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
"@

$DevContainerContent | Out-File -FilePath $DevContainerFile -Encoding UTF8
Write-Host "Saved: .devcontainer/devcontainer.json" -ForegroundColor Green

# ------------------------------------------------------------------------------
# GENERATE WORKSPACE.CODE-WORKSPACE
# ------------------------------------------------------------------------------

$WorkspaceFolders = @()
$WorkspaceFolders += @{ name = "Agent Sandbox"; path = "." }
foreach ($Repo in $Repos) {
    $WorkspaceFolders += @{ name = $Repo; path = "/workspaces/$Repo" }
}

$WorkspaceContent = @{
    folders  = $WorkspaceFolders
    settings = @{
        "git.enabled"                   = $false
        "git.autoRepositoryDetection"   = $false
        "python.defaultInterpreterPath" = "/opt/conda/envs/sandbox/bin/python"
        "files.autoSave"                = "afterDelay"
    }
} | ConvertTo-Json -Depth 3

$WorkspaceContent | Out-File -FilePath $WorkspaceFile -Encoding UTF8
Write-Host "Saved: workspace.code-workspace" -ForegroundColor Green

# ------------------------------------------------------------------------------
# DONE
# ------------------------------------------------------------------------------

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  Setup Complete!                                              " -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Cyan
Write-Host "  1. Open this folder in VS Code or Antigravity"
Write-Host "  2. Click 'Reopen in Container' when prompted"
Write-Host "  3. Wait for the container to build (first time takes a few minutes)"
Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor DarkGray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")