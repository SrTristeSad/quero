param([string]$Destination = '')
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not $Destination) { $Destination = Join-Path $PSScriptRoot 'game\estou-louco.wad' }
$Destination = [IO.Path]::GetFullPath($Destination)
$dir = Split-Path -Parent $Destination
New-Item -ItemType Directory -Force -Path $dir | Out-Null
# A standard PWAD with one LUAHUDS lump. Lua code is kept as editable text.
$source = Join-Path $PSScriptRoot 'game\lua\main.lua'
$payload = [Text.UTF8Encoding]::new($false).GetBytes([IO.File]::ReadAllText($source))
$tmp = $Destination + '.partial'
try {
    $stream = [IO.File]::Open($tmp,[IO.FileMode]::Create)
    $writer = [IO.BinaryWriter]::new($stream)
    try {
        $writer.Write([Text.Encoding]::ASCII.GetBytes('PWAD'))
        $writer.Write([int]1)
        $writer.Write([int](12 + $payload.Length))
        $writer.Write($payload)
        $writer.Write([int]12)
        $writer.Write([int]$payload.Length)
        $writer.Write([Text.Encoding]::ASCII.GetBytes("LUAHUDS" + [char]0))
    } finally { $writer.Dispose() }
    Move-Item -LiteralPath $tmp -Destination $Destination -Force
} finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
Write-Host "Conteudo Lua: $Destination"
