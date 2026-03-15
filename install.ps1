# Claude Code PowerShell Installer
# Usage: irm https://claude.ai/install.ps1 | iex

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ClaudePackage = '@anthropic-ai/claude-code'

function Write-Status {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Green
}

function Write-Failure {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Red
}

function Test-CommandExists {
    param([string]$Command)
    $null -ne (Get-Command $Command -ErrorAction SilentlyContinue)
}

function Get-NodeVersion {
    try {
        $version = node --version 2>$null
        if ($version -match 'v(\d+)') {
            return [int]$Matches[1]
        }
    } catch {}
    return 0
}

function Install-NodeViaWinget {
    Write-Status 'Installing Node.js via winget...'
    winget install OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements | Out-Null
    # Refresh PATH for current session
    $env:PATH = [System.Environment]::GetEnvironmentVariable('PATH', 'Machine') + ';' +
                [System.Environment]::GetEnvironmentVariable('PATH', 'User')
}

function Install-NodeViaNvmWindows {
    Write-Status 'Installing nvm-windows and Node.js LTS...'
    winget install CoreyButler.NVMforWindows --accept-source-agreements --accept-package-agreements | Out-Null
    $env:PATH = [System.Environment]::GetEnvironmentVariable('PATH', 'Machine') + ';' +
                [System.Environment]::GetEnvironmentVariable('PATH', 'User')
    nvm install lts | Out-Null
    nvm use lts | Out-Null
}

# ── Header ────────────────────────────────────────────────────────────────────
Write-Host ''
Write-Host ' Claude Code Installer' -ForegroundColor Magenta
Write-Host ' ─────────────────────' -ForegroundColor DarkGray
Write-Host ''

# ── Node.js check / install ───────────────────────────────────────────────────
$MIN_NODE = 18
$nodeMajor = Get-NodeVersion

if ($nodeMajor -lt $MIN_NODE) {
    if ($nodeMajor -gt 0) {
        Write-Failure "Node.js v$nodeMajor detected — Node.js $MIN_NODE or later is required."
    } else {
        Write-Status 'Node.js not found.'
    }

    if (Test-CommandExists 'winget') {
        Install-NodeViaWinget
    } else {
        Write-Failure 'winget is not available. Please install Node.js manually from https://nodejs.org and re-run this script.'
        exit 1
    }

    $nodeMajor = Get-NodeVersion
    if ($nodeMajor -lt $MIN_NODE) {
        Write-Failure "Failed to install a compatible Node.js version. Please install Node.js $MIN_NODE+ from https://nodejs.org"
        exit 1
    }
}

Write-Success "Node.js $(node --version) detected."

# ── npm check ─────────────────────────────────────────────────────────────────
if (-not (Test-CommandExists 'npm')) {
    Write-Failure 'npm not found. Please reinstall Node.js from https://nodejs.org'
    exit 1
}

# ── Install Claude Code ───────────────────────────────────────────────────────
Write-Status "Installing $ClaudePackage..."

try {
    npm install -g $ClaudePackage --loglevel=error
} catch {
    Write-Failure "npm install failed: $_"
    exit 1
}

# ── Verify ────────────────────────────────────────────────────────────────────
if (-not (Test-CommandExists 'claude')) {
    # npm global bin may not be on PATH yet — check and add
    $npmBin = npm bin -g 2>$null
    if ($npmBin -and (Test-Path $npmBin)) {
        $env:PATH = "$npmBin;$env:PATH"
    }
}

if (Test-CommandExists 'claude') {
    $installedVersion = claude --version 2>$null
    Write-Host ''
    Write-Success "Claude Code $installedVersion installed successfully!"
    Write-Host ''
    Write-Host ' Get started:' -ForegroundColor White
    Write-Host '   claude          - start an interactive session' -ForegroundColor DarkGray
    Write-Host '   claude --help   - show all commands' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host ' Documentation: https://docs.anthropic.com/claude-code' -ForegroundColor DarkGray
    Write-Host ''
} else {
    Write-Failure 'Installation completed, but the `claude` command was not found on PATH.'
    Write-Host "You may need to restart your terminal or add $(npm bin -g 2>$null) to your PATH." -ForegroundColor Yellow
    exit 1
}
