$ErrorActionPreference='Stop'
$root=Join-Path ([IO.Path]::GetTempPath()) ('ableton-test-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $root | Out-Null
foreach($f in @('Capture.cs','build.ps1','copy-wav.ps1')){
 Copy-Item -LiteralPath "$PSScriptRoot\..\skills\ableton-live\scripts\$f" -Destination $root
}
& "$root\build.ps1"
$sample=Join-Path $root 'Тест [01].wav'
$writer=New-Object IO.BinaryWriter([IO.File]::Create($sample))
try{
 $writer.Write([Text.Encoding]::ASCII.GetBytes('RIFF'))
 $writer.Write([int]32036)
 $writer.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
 $writer.Write([int]16)
 $writer.Write([int16]1)
 $writer.Write([int16]2)
 $writer.Write([int]8000)
 $writer.Write([int]32000)
 $writer.Write([int16]4)
 $writer.Write([int16]16)
 $writer.Write([Text.Encoding]::ASCII.GetBytes('data'))
 $writer.Write([int]32000)
 for($i=0;$i -lt 8000;$i++){$writer.Write([int16]16384);$writer.Write([int16](-8192))}
}finally{$writer.Close()}
$before=(Get-FileHash -LiteralPath $sample).Hash
$report=& "$root\copy-wav.ps1" -Wav $sample
& "$root\copy-wav.ps1" -Wav $sample | Out-Null
if(($report -join ' ') -notmatch '-6.02.*-12.04'){throw 'Уровни не совпали'}
if(@(Get-ChildItem "$root\Captures" -Filter '*.wav').Count -ne 1){throw 'Найден дубль'}
if((Get-FileHash -LiteralPath $sample).Hash -ne $before){throw 'Изменился исходник'}
Write-Output 'WAV copy, channel levels, deduplication and original hash OK'
