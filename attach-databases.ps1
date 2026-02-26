<#
.SYNOPSIS
    Attach MSSQL databases from files
.EXAMPLE
    .\attach-databases.ps1 -DatabaseList "databases.txt"
#>

param(
    [Parameter(Mandatory=$true)][string]$DatabaseList
)

# === SETTINGS ===
$DataPath       = "C:\DATA\MSSQL13.MSSQLSERVER\MSSQL\DATA"
$ServerInstance = "."
# ===============

$conn = $null
$databases = Get-Content $DatabaseList | Where-Object { $_ -and $_ -notlike '#*' }

try {
    $conn = New-Object System.Data.SqlClient.SqlConnection("Server=$ServerInstance;Integrated Security=true;")
    $conn.Open()
    $cmd = $conn.CreateCommand()

    foreach ($db in $databases) {
        Write-Host "`n$db..." -ForegroundColor Cyan

        try {
            $cmd.CommandText = "SELECT database_id FROM sys.databases WHERE name = @dbName"
            $cmd.Parameters.Clear()
            $cmd.Parameters.AddWithValue("@dbName", $db) | Out-Null
            $dbId = $cmd.ExecuteScalar()

            if ($dbId) {
                Write-Host "  Database already exists. Skipping." -ForegroundColor Yellow
                continue
            }

            $mdfFile = Join-Path $DataPath "$db.mdf"
            $ldfFile = Join-Path $DataPath "${db}_log.ldf"

            if (-not (Test-Path $mdfFile)) {
                Write-Host "  MDF file not found: $mdfFile" -ForegroundColor Red
                continue
            }

            Write-Host "  Attaching database..."
            if (Test-Path $ldfFile) {
                $cmd.CommandText = "CREATE DATABASE [$db] ON (FILENAME = N'$mdfFile'), (FILENAME = N'$ldfFile') FOR ATTACH"
            } else {
                $cmd.CommandText = "CREATE DATABASE [$db] ON (FILENAME = N'$mdfFile') FOR ATTACH_REBUILD_LOG"
            }
            $cmd.ExecuteNonQuery() | Out-Null

            Write-Host "  Done!" -ForegroundColor Green
        }
        catch {
            Write-Host "  Error: $_" -ForegroundColor Red
        }
    }
}
catch {
    Write-Host "Critical error: $_" -ForegroundColor Red
    exit 1
}
finally {
    if ($conn -and $conn.State -eq 'Open') {
        $conn.Close()
    }
}

Write-Host "`nCompleted!" -ForegroundColor Green
