param([Parameter(Mandatory)][string]$Wav)
$ErrorActionPreference='Stop'
$source=Get-Item -LiteralPath $Wav
if($source.Extension -ine '.wav' -or $source.PSIsContainer){throw 'Выберите файл WAV'}
$exe=Join-Path $PSScriptRoot 'MCP-Capture.exe'
if(!(Test-Path -LiteralPath $exe)){ & "$PSScriptRoot\build.ps1" }
$process=Start-Process -FilePath $exe -ArgumentList ('--quiet "' + $source.FullName + '"') -WindowStyle Hidden -PassThru -Wait
if($process.ExitCode -ne 0){throw 'WAV занят или повреждён. Остановите Live, нажмите Edit на нужном клипе, оставьте редактор открытым и повторите.'}
$hash=(Get-FileHash -LiteralPath $source.FullName -Algorithm SHA256).Hash
$copy=Join-Path $PSScriptRoot ('Captures\Mix-'+$hash.Substring(0,16).ToLowerInvariant()+'.wav')
if((Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash -ne $hash){throw 'Копия не совпала с оригиналом'}
Write-Output $copy
Get-Content -LiteralPath ([IO.Path]::ChangeExtension($copy,'.txt')) -Encoding UTF8
