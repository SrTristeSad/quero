$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$engine = Join-Path $PSScriptRoot 'engine'
if (Test-Path (Join-Path $engine 'CMakeLists.txt')) { Write-Host 'Fonte ja presente.'; exit 0 }
if (Test-Path -LiteralPath $engine) { throw 'Pasta engine existente; nao sera sobrescrita.' }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'Instale Git para obter a fonte.' }
$tmp = Join-Path $PSScriptRoot ('.edge-source-' + [guid]::NewGuid())
try {
    & git init -q $tmp
    if ($LASTEXITCODE -ne 0) { throw 'git init falhou.' }
    & git -C $tmp fetch --depth=1 --no-tags https://github.com/edge-classic/EDGE-classic.git b0370fbd0c3091422526303977b6b847da3e5db1
    if ($LASTEXITCODE -ne 0) { throw 'git fetch falhou.' }
    & git -C $tmp -c core.autocrlf=false checkout --detach FETCH_HEAD
    if ($LASTEXITCODE -ne 0) { throw 'git checkout falhou.' }
    $actual = & git -C $tmp rev-parse HEAD
    if ($actual -ne 'b0370fbd0c3091422526303977b6b847da3e5db1') { throw 'Commit incorreto.' }
    Remove-Item -LiteralPath (Join-Path $tmp '.git') -Recurse -Force
    Move-Item -LiteralPath $tmp -Destination $engine
} finally {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
}
