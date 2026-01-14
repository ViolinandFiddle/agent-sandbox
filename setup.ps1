# ==============================================================================
# AGENT SANDBOX - Windows Setup Script (PowerShell)
# ==============================================================================
# PURPOSE: Configures the sandbox environment on Windows.
# ==============================================================================

param([switch]$Auto)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigFile = Join-Path $ScriptDir "config.json"
$ParentDir = Split-Path -Parent $ScriptDir

# Check Container Context
if ((Test-Path "/.dockerenv") -or ($env:SANDBOX_ACTIVE -eq "true")) {
    Write-Host "Already inside container, skipping setup." -ForegroundColor Yellow
    exit 0
}

# Check Existing Config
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

Clear-Host
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  AGENT SANDBOX - Setup Wizard                                 " -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Python Version
if (-not $Auto) {
    Write-Host "Step 1: Python Version (Default: 3.13)" -ForegroundColor Cyan
    $PythonChoice = Read-Host "Enter choice (1=3.11, 2=3.12, 3=3.13) [3]"
    switch ($PythonChoice) {
        "1" { $PythonVersion = "3.11" }
        "2" { $PythonVersion = "3.12" }
        default { $PythonVersion = "3.13" }
    }
} else { $PythonVersion = "3.13" }

# Step 2: Build Type
if (-not $Auto) {
    Write-Host "`nStep 2: Package Tier" -ForegroundColor Cyan
    Write-Host "[1] PhD Baseline (Default)"
    Write-Host "[2] Modern AI"
    Write-Host "[3] Full Data Science"
    Write-Host "[4] Barebones"
    $BuildChoice = Read-Host "Enter choice [1]"
    switch ($BuildChoice) {
        "2" { $BuildType = "ai" }
        "3" { $BuildType = "full" }
        "4" { $BuildType = "barebones" }
        default { $BuildType = "basic" }
    }
} else { $BuildType = "basic" }

# Step 3: LaTeX
if (-not $Auto) {
    Write-Host "`nStep 3: LaTeX Support" -ForegroundColor Cyan
    $LatexChoice = Read-Host "Install LaTeX? (y/N) [N]"
    $InstallLatex = ($LatexChoice -match "^[Yy]$") ? "true" : "false"
} else { $InstallLatex = "false" }

# Discover Repos
Write-Host "`nDiscovering Repositories..." -ForegroundColor Cyan
$Repos = @()
Get-ChildItem -Path $ParentDir -Directory | ForEach-Object {
    $DirName = $_.Name
    if ($DirName -ne "agent-sandbox" -and (Test-Path (Join-Path $_.FullName ".git"))) {
        $Repos += $DirName
        Write-Host "  [OK] Found: $DirName" -ForegroundColor Green
    }
}

# Save Config
$Config = @{
    python_version = $PythonVersion
    build_type = $BuildType
    install_latex = ($InstallLatex -eq "true")
    discovered_repos = $Repos
    created_at = (Get-Date -Format "o")
} | ConvertTo-Json -Depth 3
$Config | Out-File -FilePath $ConfigFile -Encoding UTF8

# Generate devcontainer.json
Write-Host "`n> Generating devcontainer.json..."
$DevContainerFile = Join-Path (Join-Path $ScriptDir ".devcontainer") "devcontainer.json"

$MountsList = @()
foreach ($Repo in $Repos) {
    $EscapedRepo = $Repo -replace '\\', '\\' -replace '"', '\"'
    $MountsList += "        `"source=`${localWorkspaceFolder}/../$EscapedRepo,target=/workspaces/$EscapedRepo,type=bind`""
    $MountsList += "        `"target=/workspaces/$EscapedRepo/.git,type=tmpfs`""
}
if ($MountsList.Count -eq 0) {
    $MountsString = "        // No sibling repositories detected."
} else {
    $MountsString = $MountsList -join ",`n"
}

# Simplified devcontainer.json template
$DevContainerContent = @"
{
    "name": "Agent Sandbox",
    "build": {
        "context": "..",
        "dockerfile": ".devcontainer/Dockerfile",
        "args": {
            "PYTHON_VERSION": "$PythonVersion",
            "BUILD_TYPE": "$BuildType",
            "INSTALL_LATEX": "$InstallLatex"
        }
    },
    "mounts": [
        "source=${localWorkspaceFolder},target=/workspaces/agent-sandbox,type=bind",
$MountsString
    ],
    "postCreateCommand": "bash .devcontainer/post-create.sh",
    "workspaceFolder": "/workspaces/agent-sandbox",
    "customizations": {
        "vscode": {
            "extensions": ["ms-python.python", "ms-python.vscode-pylance", "ms-toolsai.jupyter"],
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
Write-Host "  [OK] Setup complete! Open in Antigravity/VS Code." -ForegroundColor Green