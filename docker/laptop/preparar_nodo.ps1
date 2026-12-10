# Prepara esta laptop para alojar UN nodo del SGBDD en modo red (Plan B).
# Uso (PowerShell como administrador, en la raiz del proyecto):
#   .\docker\laptop\preparar_nodo.ps1 sc
# Codigos: lp, sc, cb, tj, or, be.
# No toca .env.azure.bak ni .env.lab. Solo modifica .env (MODO, BIND_IP, NODOS_LOCALES).

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("lp", "sc", "cb", "tj", "or", "be")]
    [string]$Nodo
)

$ErrorActionPreference = "Stop"
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$envFile = Join-Path $raiz ".env"

$puertos = @{ lp = 15431; sc = 15432; cb = 15433; tj = 15434; or = 15435; be = 15436 }
$puerto = $puertos[$Nodo]

# 1. Administrador (necesario para la regla de firewall)
$esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $esAdmin) { throw "Ejecute PowerShell como administrador." }

# 2. Docker activo
docker info *> $null
if ($LASTEXITCODE -ne 0) { throw "Docker no responde. Abra Docker Desktop y vuelva a intentar." }

# 3. Tailscale conectado: la IP que debe ir en HOST_<NODO> de los 7 equipos
$tsExe = "C:\Program Files\Tailscale\tailscale.exe"
if (-not (Test-Path $tsExe)) { throw "Tailscale no esta instalado. Instalelo con la cuenta del grupo." }
$ip = (& $tsExe ip -4 2>$null | Select-Object -First 1)
if (-not $ip) { throw "Tailscale no tiene IP. Inicie sesion con la cuenta del grupo." }

# 4. .env: crear desde la plantilla si no existe, luego fijar el nodo de esta laptop
if (-not (Test-Path $envFile)) {
    Copy-Item (Join-Path $raiz ".env.example") $envFile
    Write-Host "Se creo .env desde .env.example. Cambie las contrasenas antes de montar." -ForegroundColor Yellow
}
$lineas = Get-Content $envFile
function Fijar($clave, $valor) {
    $script:encontrado = $false
    $script:lineas = $script:lineas | ForEach-Object {
        if ($_ -match "^$clave=") { $script:encontrado = $true; "$clave=$valor" } else { $_ }
    }
    if (-not $script:encontrado) { $script:lineas += "$clave=$valor" }
}
Fijar "MODO" "red"
Fijar "BIND_IP" "0.0.0.0"
Fijar "NODOS_LOCALES" $Nodo
Set-Content -Path $envFile -Value $lineas -Encoding ASCII

# 5. Firewall: el puerto del nodo, solo desde la red Tailscale (100.64.0.0/10)
$regla = "SGBDD nodo $Nodo"
Remove-NetFirewallRule -DisplayName $regla -ErrorAction SilentlyContinue
New-NetFirewallRule -DisplayName $regla -Direction Inbound -Protocol TCP -LocalPort $puerto `
    -RemoteAddress 100.64.0.0/10 -Action Allow | Out-Null

Write-Host ""
Write-Host "Listo: nodo '$Nodo' en puerto $puerto." -ForegroundColor Green
Write-Host "IP Tailscale de esta laptop (anotela en HOST_$($Nodo.ToUpper())): $ip"
Write-Host "Siguiente: copiar el .env comun (las 6 IPs y contrasenas), luego: python gestion.py levantar"
