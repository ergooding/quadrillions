# Starts the game. Double-clicking may open an editor instead, so right-click
# this file and choose "Run with PowerShell", or run it from a terminal.

$project = $PSScriptRoot
$godot = Join-Path $project 'tools\godot\Godot_v4.3-stable_win64.exe'
$branch = 'classic-ui'

function Stop-WithMessage([string]$message) {
    Write-Host $message -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}

if (-not (Test-Path $godot)) {
    Stop-WithMessage "Godot is missing. Expected it at $godot"
}

# Switch to the branch with the newest version, unless the current version already includes
# it (for example after it has been merged) or the branch no longer exists.
git -C $project show-ref --verify --quiet "refs/heads/$branch"
if ($LASTEXITCODE -eq 0) {
    git -C $project merge-base --is-ancestor $branch HEAD
    if ($LASTEXITCODE -ne 0) {
        git -C $project switch $branch
        if ($LASTEXITCODE -ne 0) {
            Stop-WithMessage "Couldn't switch to $branch. Git's message above says why."
        }
    }
}

# Godot needs a generated list of the project's script types (in .godot), and it
# goes out of date when scripts are added. Starting the game does not rebuild it,
# so do that first.
Write-Host 'Preparing the project...'
$console = Join-Path $project 'tools\godot\Godot_v4.3-stable_win64_console.exe'
& $console --headless --path $project --import | Out-Host
if ($LASTEXITCODE -ne 0 -or -not (Test-Path (Join-Path $project '.godot\global_script_class_cache.cfg'))) {
    Stop-WithMessage "Godot couldn't prepare the project. Its messages above say why."
}

# Avoid a wait of about 40 seconds on PCs with a keyboard or other device that is slow to
# answer. The game still starts without this, just more slowly.
try {
    & (Join-Path $project 'skip_joystick_search.ps1') -GodotFolder (Split-Path $godot)
} catch {
    Write-Host "Couldn't skip the joystick search, so starting may take longer: $_" -ForegroundColor Yellow
}

Write-Host 'Starting the game.'
Start-Process -FilePath $godot -ArgumentList '--path', "`"$project`""
