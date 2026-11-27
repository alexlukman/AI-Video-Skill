# One-time setup for the animation skills on Windows (the Mac/Linux version is setup.sh).
# Checks ffmpeg, Node and Python, installs three.js + Playwright into kit\node_modules, copies GSAP and installs Pillow.
# Rendering uses the built-in Microsoft Edge, so no Chromium download is needed.
#   powershell -ExecutionPolicy Bypass -File kit\setup.ps1              # set up the kit
#   powershell -ExecutionPolicy Bypass -File kit\setup.ps1 -LinkSkills  # also link every skill into %USERPROFILE%\.claude\skills
# Not on Windows yet: the free local voice (setup.sh --voice). Use your own recording or ElevenLabs.
param([switch]$LinkSkills)
$ErrorActionPreference = 'Stop'
$Kit = $PSScriptRoot
$Root = Split-Path $Kit -Parent

foreach ($tool in 'ffmpeg', 'node', 'npm', 'python') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "$tool is missing. Install it (winget install Gyan.FFmpeg / OpenJS.NodeJS.LTS / Python.Python.3.12) and run this again."
    }
}
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge -and -not $env:CHROME) {
    throw "Microsoft Edge was not found. Set CHROME to the path of chrome.exe or msedge.exe and run this again."
}

Write-Host "installing three.js and Playwright into kit\node_modules" -ForegroundColor Cyan
Push-Location $Kit
try { npm install --no-audit --no-fund; if ($LASTEXITCODE) { throw "npm install failed (a dropped connection? run this again)" } }
finally { Pop-Location }

New-Item -ItemType Directory -Force "$Kit\vendor" | Out-Null
# GSAP comes from npm (pinned, with an integrity hash in package-lock.json) instead of a bare CDN download
Copy-Item "$Kit\node_modules\gsap\dist\gsap.min.js" "$Kit\vendor\gsap.min.js" -Force

Write-Host "installing Pillow (contact sheets for /styles)" -ForegroundColor Cyan
python -m pip install --quiet Pillow
if ($LASTEXITCODE) { throw "pip install Pillow failed (a dropped connection? run this again)" }

if ($LinkSkills) {
    $dest = Join-Path $env:USERPROFILE '.claude\skills'
    New-Item -ItemType Directory -Force $dest | Out-Null
    foreach ($skill in Get-ChildItem "$Root\skills" -Directory) {
        $link = Join-Path $dest $skill.Name
        if (Test-Path $link) {
            if ((Get-Item $link).LinkType -ne 'Junction') { Write-Host "skip $($skill.Name): $link already exists and is not a link"; continue }
            (Get-Item $link).Delete()  # removes only the link, never the skill files
        }
        # a junction needs no admin rights or Developer Mode, unlike a symlink
        New-Item -ItemType Junction -Path $link -Target $skill.FullName | Out-Null
        Write-Host "linked /$($skill.Name)"
    }
}
Write-Host "ready (rendering with $(if ($env:CHROME) { $env:CHROME } else { $edge }))" -ForegroundColor Green
