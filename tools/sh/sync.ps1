# Session-start sync for Windows (no bash needed): fetch origin, fast-forward a clean main, warn loudly otherwise.
$ErrorActionPreference = 'SilentlyContinue'
$git = (Get-Command git -ErrorAction SilentlyContinue).Source
if (-not $git) { $git = Get-ChildItem "$env:LOCALAPPDATA\GitHubDesktop\app-*\resources\app\git\cmd\git.exe" | Sort-Object FullName | Select-Object -Last 1 -ExpandProperty FullName }
if (-not $git) { Write-Output "SYNC WARNING: git not found, cannot check main."; exit 0 }
Set-Location (Join-Path $PSScriptRoot '..\..')
& $git fetch origin '+refs/heads/*:refs/remotes/origin/*' --prune 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Output "SYNC WARNING: fetch failed, origin/main may be stale. Do not trust 'behind' counts." }
$branch = (& $git rev-parse --abbrev-ref HEAD).Trim()
$behind = [int](& $git rev-list --count HEAD..origin/main)
$dirty  = @(& $git status --porcelain).Count
if ($branch -eq 'main' -and $behind -gt 0 -and $dirty -eq 0) {
    & $git merge --ff-only origin/main 2>$null | Out-Null
    $behind = [int](& $git rev-list --count HEAD..origin/main)
    Write-Output "SYNC: main was behind, fast-forwarded to origin/main ($((& $git rev-parse --short HEAD).Trim()))."
}
Write-Output "ShardFall: branch $branch, $behind commits behind origin/main, $dirty uncommitted files."
if ($behind -gt 0) { Write-Output "SYNC WARNING: this checkout is $behind commits behind origin/main. Before any work: git switch -c claude/<topic> origin/main (commit or stash local edits first). Do not plan or review from this state." }
if ($dirty -gt 0 -and $branch -eq 'main') { Write-Output "SYNC WARNING: uncommitted edits on main ($dirty files). Ask the user whether to commit, stash or discard them before starting." }
$bash = (Get-Command bash -ErrorAction SilentlyContinue).Source
if (-not $bash) { $bash = Get-ChildItem "$env:ProgramFiles\Git\bin\bash.exe" | Select-Object -First 1 -ExpandProperty FullName }
if ($bash) { $env:BRANCHES_NO_FETCH = '1'; & $bash tools/sh/branches.sh --brief 2>$null | Select-Object -First 14 } else { Write-Output "SYNC WARNING: bash not found; run tools/sh/branches.sh by hand to see open work and the next free step." }
Write-Output "Start with the lean-session and session-sync skills. Run by someone other than the owner? Read CONTRIBUTING-AGENTS.md first."
exit 0
