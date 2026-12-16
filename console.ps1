<#
.SYNOPSIS
    Connects to the Minecraft "home" server console, RCON prompt, or live logs.
.EXAMPLE
    .\console.ps1         # Attach to full live server console (Ctrl+C detaches safely)
    .\console.ps1 -Rcon   # Open interactive RCON command prompt (no log stream)
    .\console.ps1 -Logs   # Follow live server logs only
#>
param(
    [switch]$Rcon,
    [switch]$Logs
)

$Container = "home"

$running = docker inspect -f "{{.State.Running}}" $Container 2>$null
if ($LASTEXITCODE -ne 0 -or $running -ne "true") {
    Write-Error "Container '$Container' is not running. Start it with: docker compose -f `"$PSScriptRoot\docker-compose.yml`" up -d"
    exit 1
}

if ($Logs) {
    docker logs -f --tail 100 $Container
}
elseif ($Rcon) {
    Write-Host "Connected via RCON. Type 'exit' or press Ctrl+C to quit." -ForegroundColor Cyan
    docker exec -it $Container rcon-cli
}
else {
    Write-Host "Attaching to '$Container' console (Press Enter for prompt; Ctrl+C or Ctrl+P, Ctrl+Q detaches without stopping the server)..." -ForegroundColor Cyan
    docker attach --sig-proxy=false $Container
}
