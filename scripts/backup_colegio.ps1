<#
.SYNOPSIS
    Respaldo lógico completo de la base de datos Colegio Almitas de Dios.

.DESCRIPTION
    Detecta automáticamente mysqldump.exe en Windows 11, crea la carpeta
    backups/ si no existe y genera un respaldo completo (.sql) incluyendo
    esquema, datos, rutinas, triggers y eventos programados.

.EXAMPLE
    .\scripts\backup_colegio.ps1
    .\scripts\backup_colegio.ps1 -User root -DbHost localhost -Port 3306
#>

[CmdletBinding()]
param(
    [string]$DbHost   = 'localhost',
    [int]$Port        = 3306,
    [string]$User     = 'root',
    [string]$Password = '',
    [string]$Database = 'colegio_almitas_de_dios',
    [string]$BackupDir = ''
)

$ErrorActionPreference = 'Stop'

function Find-MySqlExecutable {
    param([string]$ExecutableName)

    # 1. Revisar si ya está en el PATH del sistema
    $cmd = Get-Command $ExecutableName -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    # 2. Rutas estándar de MySQL 8.0+ en Windows 11
    $candidatePatterns = @(
        "C:\Program Files\MySQL\MySQL Server 8.0\bin\$ExecutableName",
        "C:\Program Files\MySQL\MySQL Server 8.*\bin\$ExecutableName",
        "C:\Program Files\MySQL\MySQL Server *\bin\$ExecutableName",
        "C:\Program Files (x86)\MySQL\MySQL Server *\bin\$ExecutableName",
        "C:\xampp\mysql\bin\$ExecutableName",
        "C:\laragon\bin\mysql\mysql*\bin\$ExecutableName"
    )

    foreach ($pattern in $candidatePatterns) {
        $found = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue |
                 Sort-Object FullName -Descending |
                 Select-Object -First 1
        if ($found) {
            return $found.FullName
        }
    }

    throw "No se encontró '$ExecutableName'. Verifique que MySQL Server 8.0+ esté instalado o agregado al PATH."
}

Write-Host '=== Respaldo MySQL - Colegio Almitas de Dios ===' -ForegroundColor Cyan

$mysqldumpExe = Find-MySqlExecutable -ExecutableName 'mysqldump.exe'
Write-Host "Herramienta detectada: $mysqldumpExe" -ForegroundColor DarkGray

# Determinar carpeta backups/ en la raíz del proyecto
$projectRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($BackupDir)) {
    $BackupDir = Join-Path $projectRoot 'backups'
}

if (-not (Test-Path -Path $BackupDir)) {
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
    Write-Host "Carpeta creada: $BackupDir" -ForegroundColor Yellow
}

$timestamp  = Get-Date -Format 'yyyyMMdd_HHmmss'
$backupFile = Join-Path $BackupDir ("colegio_almitas_{0}.sql" -f $timestamp)

# Solicitar contraseña de forma segura si no fue proporcionada por parámetro
$hadEnvPwd = Test-Path Env:MYSQL_PWD
$prevEnvPwd = if ($hadEnvPwd) { $env:MYSQL_PWD } else { $null }

if ([string]::IsNullOrEmpty($Password)) {
    $securePwd = Read-Host "Ingrese la contraseña de MySQL para el usuario '$User'" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePwd)
    try {
        $Password = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

try {
    if (-not [string]::IsNullOrEmpty($Password)) {
        $env:MYSQL_PWD = $Password
    }

    $dumpArgs = @(
        "--host=$DbHost",
        "--port=$Port",
        "--user=$User",
        '--default-character-set=utf8mb4',
        '--single-transaction',
        '--routines',
        '--triggers',
        '--events',
        '--set-gtid-purged=OFF',
        "--result-file=$backupFile",
        '--databases',
        $Database
    )

    Write-Host "Generando respaldo en: $backupFile ..." -ForegroundColor Cyan
    & $mysqldumpExe @dumpArgs

    if ($LASTEXITCODE -ne 0) {
        if (Test-Path $backupFile) {
            Remove-Item $backupFile -Force -ErrorAction SilentlyContinue
        }
        throw "mysqldump finalizó con código de error $LASTEXITCODE."
    }

    $fileInfo = Get-Item -Path $backupFile
    $sizeKb   = [Math]::Round($fileInfo.Length / 1KB, 2)
    Write-Host "Respaldo completado exitosamente ($sizeKb KB): $($fileInfo.FullName)" -ForegroundColor Green
}
finally {
    if ($hadEnvPwd) {
        $env:MYSQL_PWD = $prevEnvPwd
    }
    else {
        Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue
    }
}
