<#
.SYNOPSIS
    Перенос баз данных MSSQL на новый диск
.EXAMPLE
    .\move-databases.ps1 -DatabaseList "databases.txt"
#>

param(
    [Parameter(Mandatory=$true)][string]$DatabaseList
)

# === НАСТРОЙКИ ===
$SourcePath      = "C:\SQLData"      # Откуда копировать
$DataDestPath    = "D:\SQLData"      # Куда копировать файлы данных (.mdf, .ndf)
$LogDestPath     = "L:\SQLLog"       # Куда копировать файлы журналов (.ldf)
$ServerInstance  = "."               # Экземпляр SQL Server
# ===============

# Проверка путей
if (-not (Test-Path $SourcePath)) {
    Write-Host "Ошибка: Путь не существует: $SourcePath" -ForegroundColor Red
    exit 1
}
if (-not (Test-Path $DataDestPath)) {
    Write-Host "Ошибка: Путь не существует: $DataDestPath" -ForegroundColor Red
    exit 1
}
if (-not (Test-Path $LogDestPath)) {
    Write-Host "Ошибка: Путь не существует: $LogDestPath" -ForegroundColor Red
    exit 1
}

$conn = $null
$databases = Get-Content $DatabaseList | Where-Object { $_ -and $_ -notlike '#*' }

try {
    $conn = New-Object System.Data.SqlClient.SqlConnection("Server=$ServerInstance;Integrated Security=true;")
    $conn.Open()
    $cmd = $conn.CreateCommand()

    foreach ($db in $databases) {
        Write-Host "`n$db..." -ForegroundColor Cyan
        $files = @()
        $detachSuccess = $false

        try {
            # Проверка существования базы
            $cmd.CommandText = "SELECT database_id FROM sys.databases WHERE name = @dbName"
            $cmd.Parameters.Clear()
            $cmd.Parameters.AddWithValue("@dbName", $db) | Out-Null
            $dbId = $cmd.ExecuteScalar()

            if (-not $dbId) {
                Write-Host "  База данных не найдена. Пропуск." -ForegroundColor Yellow
                continue
            }

            # Получение списка файлов
            $cmd.CommandText = "SELECT physical_name, type_desc FROM sys.master_files WHERE database_id = @dbId"
            $cmd.Parameters.Clear()
            $cmd.Parameters.AddWithValue("@dbId", $dbId) | Out-Null
            $reader = $cmd.ExecuteReader()

            while ($reader.Read()) {
                $src = $reader.GetString(0)
                $type = $reader.GetString(1)
                $fileName = Split-Path $src -Leaf

                # Проверка что файл в исходной папке
                if (-not $src.StartsWith($SourcePath, [StringComparison]::OrdinalIgnoreCase)) {
                    throw "Файл не в исходной папке: $src"
                }

                $dest = if ($type -eq 'LOG') {
                    Join-Path $LogDestPath $fileName
                } else {
                    Join-Path $DataDestPath $fileName
                }

                $files += [PSCustomObject]@{
                    Source = $src
                    Dest   = $dest
                    Type   = $type
                }
            }
            $reader.Close()

            if ($files.Count -eq 0) {
                throw "Файлы базы данных не найдены"
            }

            # Отключение базы
            Write-Host "  Отключение базы..."
            $cmd.CommandText = "EXEC sp_detach_db @dbName"
            $cmd.Parameters.Clear()
            $cmd.Parameters.AddWithValue("@dbName", $db) | Out-Null
            $cmd.ExecuteNonQuery() | Out-Null
            $detachSuccess = $true

            # Копирование файлов
            Write-Host "  Копирование файлов..."
            foreach ($file in $files) {
                Write-Host "    $($file.Source) -> $($file.Dest)"
                Copy-Item -Path $file.Source -Destination $file.Dest -Force -ErrorAction Stop
            }

            # Прикрепление базы с новыми путями
            Write-Host "  Прикрепление базы..."
            $filesList = ($files | ForEach-Object { "(FILENAME = N'$($_.Dest)')" }) -join ", "
            $cmd.CommandText = "CREATE DATABASE [$db] ON $filesList FOR ATTACH"
            $cmd.ExecuteNonQuery() | Out-Null

            Write-Host "  Готово!" -ForegroundColor Green
        }
        catch {
            Write-Host "  Ошибка: $_" -ForegroundColor Red

            # Попытка прикрепить базу обратно со старыми путями
            if ($detachSuccess -and $files.Count -gt 0) {
                Write-Host "  Попытка восстановления..."
                try {
                    $oldFilesList = ($files | ForEach-Object { "(FILENAME = N'$($_.Source)')" }) -join ", "
                    $cmd.CommandText = "CREATE DATABASE [$db] ON $oldFilesList FOR ATTACH"
                    $cmd.ExecuteNonQuery() | Out-Null
                    Write-Host "  База восстановлена в исходном расположении." -ForegroundColor Yellow
                }
                catch {
                    Write-Host "  Не удалось восстановить базу: $_" -ForegroundColor Red
                }
            }
        }
    }
}
catch {
    Write-Host "Критическая ошибка: $_" -ForegroundColor Red
    exit 1
}
finally {
    if ($conn -and $conn.State -eq 'Open') {
        $conn.Close()
    }
}

Write-Host "`nЗавершено!" -ForegroundColor Green
