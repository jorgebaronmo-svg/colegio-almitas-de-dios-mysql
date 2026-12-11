<#
.SYNOPSIS
    Restauración de la base de datos Colegio Almitas de Dios desde un respaldo .sql.

.DESCRIPTION
    Detecta automáticamente mysql.exe en Windows 11, valida el archivo .sql de
    respaldo indicado y ejecuta la restauración completa para pruebas de
    recuperación ante fallos.

.PARAMETER BackupFile
    Ruta al archivo .sql generado previamente por backup_colegio.ps1.

.PARAMETER Force
    Omite la confirmación interactiva antes de sobrescribir la base de datos.

.EXAMPLE
    .\scripts\restore_colegio.ps1 -BackupFile .\backups\colegio_almitas_20261210_214500.sql
    .\scripts\restore_colegio.ps1 -BackupFile .\backups\colegio_almitas_20261210_214500.sql -User root -Force
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = 'Ruta del archivo .sql de respaldo a restaurar')]
    [string]$BackupFile,

    [string]$DbHost   = 'localhost',
    [int]$Port        = 3306,
    [string]$User     = 'root',
    [string]$Password = '',
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Find-MySqlExecutable {
    param([string]$ExecutableName)

    $cmd = Get-Command $ExecutableName -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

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

Write-Host '=== Restauración MySQL - Colegio Almitas de Dios ===' -ForegroundColor Cyan

if (-not (Test-Path -Path $BackupFile -PathType Leaf)) {
    throw "El archivo de respaldo no existe: $BackupFile"
}

$resolvedFile = (Resolve-Path -Path $BackupFile).Path
$fileInfo = Get-Item -Path $resolvedFile
if ($fileInfo.Length -le 0) {
    throw "El archivo de respaldo está vacío: $resolvedFile"
}

if (-not $Force) {
    Write-Host "ADVERTENCIA: Esta operación restaurará '$resolvedFile' en $DbHost`:$Port y sobrescribirá los datos actuales." -ForegroundColor Yellow
    $confirm = Read-Host '¿Desea continuar? (S/N)'
    if ($confirm -notin @('S', 's', 'SI', 'si', 'Y', 'y')) {
        Write-Host 'Restauración cancelada por el usuario.' -ForegroundColor Yellow
        return
    }
}

$mysqlExe = Find-MySqlExecutable -ExecutableName 'mysql.exe'
Write-Host "Herramienta detectada: $mysqlExe" -ForegroundColor DarkGray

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

    $mysqlArgs = @(
        "--host=$DbHost",
        "--port=$Port",
        "--user=$User",
        '--default-character-set=utf8mb4'
    )

    Write-Host "Restaurando respaldo desde: $resolvedFile ..." -ForegroundColor Cyan

    # Redireccionar entrada estándar conserva la codificación UTF-8 intacta en Windows
    $proc = Start-Process -FilePath $mysqlExe `
                          -ArgumentList $mysqlArgs `
                          -RedirectStandardInput $resolvedFile `
                          -Wait `
                          -NoNewWindow `
                          -PassThru

    if ($proc.ExitCode -ne 0) {
        throw "mysql.exe finalizó con código de error $($proc.ExitCode)."
    }

    Write-Host 'Restauración completada exitosamente.' -ForegroundColor Green
}
finally {
    if ($hadEnvPwd) {
        $env:MYSQL_PWD = $prevEnvPwd
    }
    else {
        Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue
    }
}
