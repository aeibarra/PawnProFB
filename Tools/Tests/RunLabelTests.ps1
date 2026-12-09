param(
    [string]$StudioPath = 'C:\Program Files (x86)\Embarcadero\Studio\37.0'
)

$ErrorActionPreference = 'Stop'
$repoPath = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
$testOutput = Join-Path $repoPath 'Units\LabelTests'
$compilerPath = Join-Path $StudioPath 'bin\dcc64.exe'
$libraryPath = Join-Path $StudioPath 'lib\win64\release'
New-Item -ItemType Directory -Force $testOutput | Out-Null
Push-Location $repoPath
try {
    & $compilerPath -B -Q '-$R+' '-$Q+' "-U$libraryPath" "-E$testOutput" "-N0$testOutput" 'Tools\Tests\LabelTests.dpr'
    if ($LASTEXITCODE -ne 0) { throw 'Label tests did not compile.' }
    & (Join-Path $testOutput 'LabelTests.exe')
    if ($LASTEXITCODE -ne 0) { throw 'Label tests failed.' }
}
finally {
    Pop-Location
}
