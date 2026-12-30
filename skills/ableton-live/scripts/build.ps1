$ErrorActionPreference='Stop'
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if(!(Test-Path -LiteralPath $compiler)){throw 'Нужен компилятор .NET Framework 4.x x64'}
& $compiler /nologo /target:winexe /optimize+ /codepage:65001 "/out:$PSScriptRoot\MCP-Capture.exe" "$PSScriptRoot\Capture.cs"
if($LASTEXITCODE){throw 'Ошибка сборки MCP Capture'}
