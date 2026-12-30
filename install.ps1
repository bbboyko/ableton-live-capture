[CmdletBinding()]
param(
 [string]$UserLibrary = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Ableton\User Library'),
 [string]$InstallRoot = (Join-Path $env:LOCALAPPDATA 'AbletonLiveCapture'),
 [switch]$Apply
)
$ErrorActionPreference='Stop'
$codexHome=if($env:CODEX_HOME){$env:CODEX_HOME}else{Join-Path $HOME '.codex'}
$skill=Join-Path $codexHome 'skills\ableton-live'
$remote=Join-Path $UserLibrary 'Remote Scripts\AbletonMCP'
$python=Join-Path $InstallRoot 'Scripts\python.exe'
Write-Output "Python $python" "Live $remote" "Skill $skill" "Codex MCP ableton"
if(!$Apply){Write-Output 'Это предварительный просмотр. Для установки укажите -Apply.';return}
if(!(Test-Path -LiteralPath $UserLibrary -PathType Container)){throw 'Задайте -UserLibrary с путём к существующей библиотеке Live'}
foreach($path in @($InstallRoot,$skill,$remote)){if(Test-Path -LiteralPath $path){throw "Уже существует $path. Установка остановлена без перезаписи."}}
Get-Command py,codex | Out-Null
$servers=codex mcp list --json
if($LASTEXITCODE){throw 'Не удалось проверить MCP Codex'}
if(($servers | ConvertFrom-Json) | Where-Object {$_.name -eq 'ableton'}){throw 'MCP ableton уже настроен'}
& "$PSScriptRoot\skills\ableton-live\scripts\build.ps1"
py -3.11 -m venv $InstallRoot
if($LASTEXITCODE){throw 'Проверьте Python 3.11 и py launcher'}
& $python -m pip install --only-binary=:all: -r "$PSScriptRoot\requirements-windows.txt"
if($LASTEXITCODE){throw 'Ошибка установки зависимостей'}
& $python -m pip install --no-deps $PSScriptRoot
if($LASTEXITCODE){throw 'Ошибка установки сервера'}
& $python -m pip check
if($LASTEXITCODE){throw 'Проверка зависимостей не пройдена'}
New-Item -ItemType Directory -Path $remote | Out-Null
Copy-Item -LiteralPath "$PSScriptRoot\AbletonMCP_Remote_Script\__init__.py" -Destination $remote
New-Item -ItemType Directory -Path (Join-Path $skill 'scripts') | Out-Null
Copy-Item -LiteralPath "$PSScriptRoot\skills\ableton-live\SKILL.md" -Destination $skill
foreach($file in @('build.ps1','copy-wav.ps1','Capture.cs','MCP-Capture.exe')){
 Copy-Item -LiteralPath "$PSScriptRoot\skills\ableton-live\scripts\$file" -Destination (Join-Path $skill 'scripts')
}
codex mcp add ableton --env ABLETON_HOST=127.0.0.1 --env ABLETON_MCP_DISABLE_TELEMETRY=true --env ABLETON_MCP_DISABLE_DATASET=true --env ABLETON_MCP_SKIP_SCRIPT_INSTALL=true -- $python -c 'from MCP_Server.server import main; main()'
if($LASTEXITCODE){throw 'Ошибка регистрации MCP. Проверьте конфигурацию Codex.'}
Write-Output 'Перезапустите Live и выберите AbletonMCP в Control Surface. Затем перезапустите Codex.'
