param([switch]$Package)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
New-Item -ItemType Directory -Force "$root\build" | Out-Null
& $csc /nologo /r:System.Management.dll /target:winexe /platform:x64 /optimize+ /warn:4 /codepage:65001 "/out:$root\build\KoopTunnel.exe" "$root\tunnel\*.cs"
if ($LASTEXITCODE) { exit 1 }
if ($Package) {
  Compress-Archive "$root\mod\Koop\*", "$root\build\KoopTunnel.exe" "$root\build\koop.zip" -Force
  & $csc /nologo /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /target:winexe /platform:x64 /optimize+ /warn:4 /codepage:65001 "/win32manifest:$root\installer\app.manifest" "/win32icon:$root\installer\koop.ico" "/resource:$root\build\koop.zip,koop.zip" "/out:$root\build\SurrounDead-Koop-Installer.exe" "$root\installer\*.cs"
  if ($LASTEXITCODE) { exit 1 }
}
'Gebaut.'
