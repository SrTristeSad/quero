param([string]$Destination = '')
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not $Destination) { $Destination = Join-Path $PSScriptRoot 'game\estou-louco.wad' }
$Destination = [IO.Path]::GetFullPath($Destination)
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Destination) | Out-Null
$utf8 = [Text.UTF8Encoding]::new($false)
$map = Join-Path $PSScriptRoot 'game\maps\MAP01'
# A PWAD containing the original dungeon plus the project's existing Lua HUD hook.
$lumps = @(
    @{Name='MAP01'; Data=[byte[]]@()},
    @{Name='TEXTMAP'; Data=$utf8.GetBytes([IO.File]::ReadAllText((Join-Path $map 'TEXTMAP.txt')))},
    @{Name='ENDMAP'; Data=[byte[]]@()},
    @{Name='UMAPINFO'; Data=$utf8.GetBytes([IO.File]::ReadAllText((Join-Path $map 'UMAPINFO.txt')))},
    @{Name='LUAHUDS'; Data=$utf8.GetBytes([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'game\lua\main.lua')))}
)
$directory = 12
foreach ($lump in $lumps) { $directory += $lump.Data.Length }
$tmp = $Destination + '.partial'
try {
    $stream = [IO.File]::Open($tmp,[IO.FileMode]::Create)
    $writer = [IO.BinaryWriter]::new($stream)
    try {
        $writer.Write([Text.Encoding]::ASCII.GetBytes('PWAD'))
        $writer.Write([int]$lumps.Count)
        $writer.Write([int]$directory)
        $offset = 12
        foreach ($lump in $lumps) {
            $lump.Offset = $offset
            $writer.Write([byte[]]$lump.Data)
            $offset += $lump.Data.Length
        }
        foreach ($lump in $lumps) {
            $writer.Write([int]$lump.Offset)
            $writer.Write([int]$lump.Data.Length)
            $writer.Write([Text.Encoding]::ASCII.GetBytes($lump.Name.PadRight(8,[char]0)))
        }
    } finally { $writer.Dispose() }
    if ((Get-Item -LiteralPath $tmp).Length -ne ($directory + 16 * $lumps.Count)) { throw 'Tamanho do WAD invalido.' }
    Move-Item -LiteralPath $tmp -Destination $Destination -Force
} finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
Write-Host "Masmorra MAP01 e Lua: $Destination"
