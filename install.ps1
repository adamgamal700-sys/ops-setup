# OPS - Claude Code UZ - one-click installer for Windows
# Plain ASCII on purpose: Windows PowerShell 5 misreads UTF-8 scripts.
# Installs Git + Python if missing, downloads the OPS project (private repo: GitHub sign-in once),
# creates the desktop icon and opens OPS.  Re-running it just updates.
$ErrorActionPreference = 'Stop'
$Repo = 'https://github.com/adamgamal700-sys/claude-code-uz.git'
$Dir  = if ($env:OPS_DIR) { $env:OPS_DIR } else { Join-Path $HOME 'Documents\OPS' }

function Say($t, $c = 'Cyan') { Write-Host $t -ForegroundColor $c }
function RefreshPath { $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') }
function Fail($t) { Say "`n[!] $t" 'Red'; Read-Host 'Press Enter to close'; exit 1 }

function Find-Git {
  $g = Get-Command git -ErrorAction SilentlyContinue
  if ($g) { return $g.Source }
  foreach ($p in "$env:ProgramFiles\Git\cmd\git.exe", "$env:LOCALAPPDATA\Programs\Git\cmd\git.exe") { if (Test-Path $p) { return $p } }
  return $null
}
function Find-Python {
  $c = Get-Command python -ErrorAction SilentlyContinue
  if ($c -and $c.Source -notmatch 'WindowsApps') { return $c.Source }          # skip the Microsoft Store stub
  $py = Get-Command py -ErrorAction SilentlyContinue
  if ($py) { try { $x = & $py.Source -3 -c "import sys;print(sys.executable)"; if ($x -and (Test-Path $x)) { return $x } } catch {} }
  foreach ($p in (Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe", "$env:ProgramFiles\Python3*\python.exe" -ErrorAction SilentlyContinue)) { return $p.FullName }
  return $null
}
function Install($id, $name) {
  if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Fail "$name is missing and winget is not available. Install $name manually, then run this again."
  }
  Say "Installing $name ..."
  winget install -e --id $id --accept-source-agreements --accept-package-agreements --silent | Out-Host
  RefreshPath
}

Say "`n=== OPS - Claude Code UZ ===`n"
$git = Find-Git;    if (-not $git) { Install 'Git.Git' 'Git';       $git = Find-Git }
$python = Find-Python; if (-not $python) { Install 'Python.Python.3.13' 'Python'; $python = Find-Python }
if (-not $git)    { Fail 'Git could not be installed.' }
if (-not $python) { Fail 'Python could not be installed.' }
$env:Path = (Split-Path $git) + ';' + (Split-Path $python) + ';' + $env:Path

if (Test-Path (Join-Path $Dir '.git')) {
  Say "Updating OPS in $Dir ..."
  & $git -C $Dir pull --ff-only | Out-Host
} else {
  Say "Downloading OPS to $Dir ...`n(GitHub may open a sign-in window - sign in with the account Adam invited)"
  & $git clone $Repo $Dir | Out-Host
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path (Join-Path $Dir 'ops\server.py'))) {
    $acct = (& $git credential-manager github list 2>$null) -join ', '
    Fail ("No access to the OPS project yet (GitHub says 'Repository not found').`n" +
          "  1) Send Adam your GitHub username so he can invite you.`n" +
          "  2) Accept the invitation: open https://github.com/notifications (or the email from GitHub).`n" +
          "  3) Run OPS-Setup.bat again.`n" +
          $(if ($acct) { "  Signed in on this PC as: $acct  (it must be the account Adam invited)" } else { "" }))
  }
}
& (Join-Path $Dir 'install\setup.ps1')
