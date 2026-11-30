@echo off
rem ============================================================
rem  指定フォルダの中身をディレクトリ構造ごとコピーする
rem
rem  使い方: copy_tree.bat [コピー元] [コピー先]
rem    引数省略時は下記 CFG_SOURCE / CFG_DEST を使用
rem
rem  robocopy を使うので追加インストールは不要
rem ============================================================
setlocal

rem ==================== 設定 (ここを編集) ====================
rem コピー元フォルダ (第1引数で上書き)
set "CFG_SOURCE="
rem コピー先フォルダ (第2引数で上書き)
set "CFG_DEST="
rem 除外するディレクトリを ; 区切りで列挙
rem   例: set "CFG_EXCLUDE_DIRS=temp;cache;old\backup"
rem   名前だけ (temp) なら全階層の同名ディレクトリを除外
rem   \ を含む場合 (old\backup) はコピー元からの相対パスとして除外
set "CFG_EXCLUDE_DIRS="
rem ==========================================================

cd /d "%~dp0"

set "SRCBAT=%~f0"
set "CTREE_SOURCE=%~1"
set "CTREE_DEST=%~2"
for /f "delims=: tokens=1" %%i in ('findstr /n "^### POWERSHELL ###" "%~f0"') do set "SKIP=%%i"
if not defined SKIP (echo marker not found 1>&2 & exit /b 1)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$l=[IO.File]::ReadAllLines($env:SRCBAT,[Text.Encoding]::GetEncoding(932)); $sb=[ScriptBlock]::Create((($l|Select-Object -Skip $env:SKIP) -join [Environment]::NewLine)); & $sb $env:CTREE_SOURCE $env:CTREE_DEST"
set RC=%ERRORLEVEL%

endlocal & exit /b %RC%

### POWERSHELL ###
param(
  [string]$ArgSource,
  [string]$ArgDest
)

$ErrorActionPreference = 'Stop'

function Get-FullPath([string]$Path) {
  $p = [System.IO.Path]::GetFullPath($Path)
  if ($p.Length -gt 3) { $p = $p.TrimEnd('\') }
  return $p
}

function Test-ReparseInPath([string]$Path) {
  $cur = Get-FullPath $Path
  while ($true) {
    if (Test-Path -LiteralPath $cur) {
      $item = Get-Item -LiteralPath $cur -Force
      if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { return $true }
    }
    $parent = Split-Path -Parent $cur
    if ([string]::IsNullOrEmpty($parent) -or $parent -eq $cur) { break }
    $cur = $parent
  }
  return $false
}

$source = if ($ArgSource) { $ArgSource } else { $env:CFG_SOURCE }
$dest   = if ($ArgDest)   { $ArgDest }   else { $env:CFG_DEST }

if ([string]::IsNullOrWhiteSpace($source) -or [string]::IsNullOrWhiteSpace($dest)) {
  Write-Host '使い方: copy_tree.bat [コピー元] [コピー先]'
  Write-Host '引数省略時は bat 先頭の CFG_SOURCE / CFG_DEST を使います'
  exit 2
}

$source = Get-FullPath ($source.Trim('"'))
$dest   = Get-FullPath ($dest.Trim('"'))

if (-not (Test-Path -LiteralPath $source -PathType Container)) {
  throw "コピー元フォルダがありません: $source"
}
$sourceKey = $source.TrimEnd('\')
$destKey = $dest.TrimEnd('\')
if ($destKey -ieq $sourceKey -or
    $destKey.StartsWith($sourceKey + '\', [StringComparison]::OrdinalIgnoreCase) -or
    $sourceKey.StartsWith($destKey + '\', [StringComparison]::OrdinalIgnoreCase)) {
  throw 'コピー元とコピー先が重なっています'
}
if ((Test-ReparseInPath $source) -or (Test-ReparseInPath $dest)) {
  throw 'コピー元/コピー先にジャンクションまたはシンボリックリンクは使えません'
}

$excludeArgs = @()
foreach ($item in (($env:CFG_EXCLUDE_DIRS -split ';'))) {
  $item = $item.Trim().Trim('"')
  if ($item -eq '') { continue }
  if ([System.IO.Path]::IsPathRooted($item)) {
    $excludeArgs += (Get-FullPath $item)
  } elseif ($item -match '[\\/]') {
    $excludeArgs += (Get-FullPath (Join-Path $source $item))
  } else {
    $excludeArgs += $item
  }
}

Write-Host "コピー元: $source"
Write-Host "コピー先: $dest"
if ($excludeArgs.Count -gt 0) { Write-Host "除外: $($excludeArgs -join '; ')" }

$rcArgs = @($source, $dest, '/E', '/COPY:DAT', '/DCOPY:T', '/R:1', '/W:1', '/XJ', '/NFL', '/NDL', '/NP')
if ($excludeArgs.Count -gt 0) {
  $rcArgs += '/XD'
  $rcArgs += $excludeArgs
}

& robocopy @rcArgs
$rc = $LASTEXITCODE
if ($rc -ge 8) {
  Write-Host "コピーに失敗しました (robocopy exit=$rc)"
  exit $rc
}

Write-Host 'コピー完了'
exit 0
