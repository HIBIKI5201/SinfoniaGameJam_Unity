<#
.SYNOPSIS
    クローン直後のセットアップを行う。Git の設定と、Unity のバージョンが入っているかを確かめる。
.PARAMETER Check
    何も変更せず、確認だけを行う。
#>
param(
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$root = Split-Path -Parent $PSScriptRoot
$problems = 0

function Write-Ok($message) { Write-Host "[OK]   $message" -ForegroundColor Green }
function Write-Fix($message) { Write-Host "[FIX]  $message" -ForegroundColor Cyan }
function Write-Ng($message) { Write-Host "[NG]   $message" -ForegroundColor Red; $script:problems++ }
function Write-Hint($message) { Write-Host "       $message" -ForegroundColor Yellow }

Write-Host "=== Sinfonia GameJam セットアップ ===" -ForegroundColor White
Write-Host "プロジェクト: $root"
if ($Check) { Write-Host "(確認のみ: 何も変更しません)" }
Write-Host ""

# --- パス -------------------------------------------------------------------
if ($root -match '[^\x00-\x7F]' -or $root -match ' ') {
    Write-Ng "プロジェクトのパスに日本語または空白が含まれています。"
    Write-Hint "C:\GameJam\TeamA のような英数字だけのパスにクローンし直してください。"
}
else {
    Write-Ok "プロジェクトのパス"
}

# --- Git --------------------------------------------------------------------
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Ng "git が見つかりません。"
    Write-Hint "https://git-scm.com/ から Git for Windows を入れてください。"
}
else {
    $settings = [ordered]@{
        'core.longpaths' = 'true'   # Library や パッケージの長いパスで失敗しないようにする
        'pull.rebase'    = 'false'  # pull はマージで取り込む（初心者でも状態を追いやすい）
    }
    foreach ($key in $settings.Keys) {
        $want = $settings[$key]
        $have = git -C $root config --local --get $key 2>$null
        if ($have -eq $want) {
            Write-Ok "git config $key = $want"
        }
        elseif ($Check) {
            Write-Ng "git config $key が $want ではありません（現在: '$have'）。"
            Write-Hint "Setup.bat を -Check なしで実行すると設定します。"
        }
        else {
            git -C $root config --local $key $want
            Write-Fix "git config $key = $want を設定しました"
        }
    }

    $userName = git -C $root config --get user.name 2>$null
    $userEmail = git -C $root config --get user.email 2>$null
    if ($userName -and $userEmail) {
        Write-Ok "git のユーザー名とメールアドレス ($userName)"
    }
    else {
        Write-Ng "git のユーザー名かメールアドレスが未設定です。"
        Write-Hint 'git config --global user.name "GitHubのユーザー名"'
        Write-Hint 'git config --global user.email "GitHubに登録したメールアドレス"'
    }
}

# --- Unity ------------------------------------------------------------------
$versionFile = Join-Path $root 'ProjectSettings\ProjectVersion.txt'
$version = (Select-String -Path $versionFile -Pattern '^m_EditorVersion:\s*(\S+)').Matches[0].Groups[1].Value

$candidates = @(
    "C:\Program Files\Unity\Hub\Editor\$version\Editor\Unity.exe"
)
$hubConfig = Join-Path $env:APPDATA 'UnityHub\secondaryInstallPath.json'
if (Test-Path $hubConfig) {
    $secondary = (Get-Content $hubConfig -Raw).Trim().Trim('"')
    if ($secondary) { $candidates += Join-Path $secondary "$version\Editor\Unity.exe" }
}

$editor = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($editor) {
    Write-Ok "Unity $version ($editor)"
    $windowsSupport = Join-Path (Split-Path -Parent $editor) 'Data\PlaybackEngines\windowsstandalonesupport\Variations\win64_player_development_il2cpp'
    if (Test-Path $windowsSupport) {
        Write-Ok "Windows Build Support (IL2CPP)"
    }
    else {
        Write-Host "[--]   Windows Build Support (IL2CPP) は入っていません（Mono でビルドするなら不要）。" -ForegroundColor DarkGray
    }
}
else {
    Write-Ng "Unity $version が見つかりません。"
    Write-Hint "Unity Hub の「インストール」から $version を入れてください。"
    Write-Hint "アーカイブ: https://unity.com/releases/editor/archive"
}

# --- 結果 -------------------------------------------------------------------
Write-Host ""
if ($problems -eq 0) {
    Write-Host "セットアップは完了しています。Unity Hub の「追加」からこのフォルダを開いてください。" -ForegroundColor Green
    exit 0
}
else {
    Write-Host "$problems 件の問題があります。上の [NG] の指示に従って直してから、もう一度実行してください。" -ForegroundColor Red
    exit 1
}
