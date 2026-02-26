# Перенос баз данных MSSQL

Два скрипта для работы с базами данных SQL Server.

## Что делают

**attach-databases.ps1** — прикрепляет базы из файлов `.mdf`/`.ldf` к SQL Server.

**move-databases.ps1** — переносит подключённые базы на другой диск (копирует файлы и обновляет пути).

## Как использовать

### 1. Прикрепить базы из файлов

Откройте `attach-databases.ps1`, укажите путь к файлам:
```powershell
$DataPath = "C:\DATA\MSSQL13.MSSQLSERVER\MSSQL\DATA"
```

Запустите:
```powershell
.\attach-databases.ps1 -DatabaseList "databases.txt"
```

### 2. Перенести базы на другой диск

Откройте `move-databases.ps1`, настройте пути:
```powershell
$SourcePath   = "C:\DATA\MSSQL13.MSSQLSERVER\MSSQL\DATA"  # Откуда
$DataDestPath = "D:\SQLData"  # Куда файлы .mdf
$LogDestPath  = "L:\SQLLog"   # Куда файлы .ldf
```

Запустите:
```powershell
.\move-databases.ps1 -DatabaseList "databases.txt"
```

## Файл databases.txt

Простой список имён баз, по одной в строке:
```
test1
test2
test3
```

Можно добавлять комментарии через `#`:
```
# Продакшен
prod_db1

# Тестовые
test1
test2
```

## Важно

- Скрипты не удаляют исходные файлы
- При ошибке переноса база возвращается на старое место
- Требуется запуск от имени пользователя с правами администратора SQL Server

---

# MSSQL Database Transfer

Two scripts for working with SQL Server databases.

## What they do

**attach-databases.ps1** — attaches databases from `.mdf`/`.ldf` files to SQL Server.

**move-databases.ps1** — transfers attached databases to another disk (copies files and updates paths).

## How to use

### 1. Attach databases from files

Open `attach-databases.ps1`, specify the path to database files:
```powershell
$DataPath = "C:\DATA\MSSQL13.MSSQLSERVER\MSSQL\DATA"
```

Run:
```powershell
.\attach-databases.ps1 -DatabaseList "databases.txt"
```

### 2. Transfer databases to another disk

Open `move-databases.ps1`, configure paths:
```powershell
$SourcePath   = "C:\DATA\MSSQL13.MSSQLSERVER\MSSQL\DATA"  # Source
$DataDestPath = "D:\SQLData"  # Destination for .mdf files
$LogDestPath  = "L:\SQLLog"   # Destination for .ldf files
```

Run:
```powershell
.\move-databases.ps1 -DatabaseList "databases.txt"
```

## databases.txt file

Simple list of database names, one per line:
```
test1
test2
test3
```

You can add comments with `#`:
```
# Production
prod_db1

# Test
test1
test2
```

## Important

- Scripts do not delete source files
- On transfer error, database is restored to original location
- Requires running as a user with SQL Server admin rights
