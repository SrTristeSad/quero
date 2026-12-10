param([string]$LlamaRef = '0bc838c75ca2daedab8791077f954a0b8eff0c15', [switch]$SkipSmoke)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$root = $PSScriptRoot
$cache = Join-Path $root '.build'
$dist = Join-Path $root 'dist\LuaLocalAI'
function Run-Native([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program falhou: $LASTEXITCODE" }
}
function Download([string]$Url,[string]$Path,[string]$Hash='') {
    if ((Test-Path $Path) -and $Hash -and ((Get-FileHash $Path -Algorithm SHA256).Hash -ne $Hash)) { Remove-Item $Path }
    if (!(Test-Path $Path)) {
        Write-Host "Baixando $Url"
        Run-Native 'curl.exe' @('--fail','--location','--retry','3','--output',"$Path.part",$Url)
        Move-Item "$Path.part" $Path -Force
    }
    if ($Hash -and ((Get-FileHash $Path -Algorithm SHA256).Hash -ne $Hash)) { throw "SHA256 incorreto: $Path" }
}
if (!(Get-Command cmake -ErrorAction SilentlyContinue)) {
    $candidate = Join-Path $env:ProgramFiles 'CMake\bin'
    if (Test-Path "$candidate\cmake.exe") { $env:PATH="$candidate;$env:PATH" }
}
foreach($cmd in @('git','cmake','curl.exe')) { if (!(Get-Command $cmd -ErrorAction SilentlyContinue)) { throw "Instale $cmd ou baixe o pacote pronto em GitHub Actions." } }
if (![Environment]::Is64BitOperatingSystem) { throw 'Windows x64 necessario.' }
New-Item -ItemType Directory -Force -Path $cache,$dist,"$dist\models","$dist\licenses" | Out-Null
$llama = Join-Path $cache 'llama.cpp'
if (!(Test-Path "$llama\.git")) { Run-Native 'git' @('init',$llama); Run-Native 'git' @('-C',$llama,'remote','add','origin','https://github.com/ggml-org/llama.cpp.git') }
Run-Native 'git' @('-C',$llama,'fetch','--depth','1','origin',$LlamaRef)
Run-Native 'git' @('-C',$llama,'checkout','--detach','FETCH_HEAD')
$revision = (& git -C $llama rev-parse HEAD).Trim()
if ($LASTEXITCODE -ne 0) { throw 'Falha ao identificar revisao.' }
$revision | Set-Content "$dist\llama-revision.txt" -Encoding ASCII
$loveZip = Join-Path $cache 'love-win64.zip'
Download 'https://github.com/love2d/love/releases/download/11.5/love-11.5-win64.zip' $loveZip 'BA6E56BE2685E53C817749C4A5007F51137136FE5A3AB64920508BABC2E74369'
Expand-Archive $loveZip "$cache\love" -Force
$loveExe = Get-ChildItem "$cache\love" -Recurse -Filter 'love.exe' | Select-Object -First 1
if (!$loveExe) { throw 'love.exe ausente.' }
$loveDir = $loveExe.Directory.FullName
$model = Join-Path $cache 'model.gguf'
$modelBase = 'https://huggingface.co/LiquidAI/LFM2.5-350M-GGUF/resolve/657e078c9408'
Download "$modelBase/LFM2.5-350M-QAD-Q4_0.gguf" $model '3d10b6ab8fc91a919534b9558e266255aca0bbc7f6d015963599aa9e74e05b1d'
Download "$modelBase/LICENSE" "$cache\MODEL-LICENSE.txt"
Run-Native 'cmake' @('-S',"$root\native",'-B',"$cache\native",'-G','Visual Studio 17 2022','-A','x64',"-DLLAMA_SOURCE=$llama")
Run-Native 'cmake' @('--build',"$cache\native",'--config','Release','--target','localai','ai_smoke','--parallel','4')
$bin = Join-Path $cache 'native\Release'
if (!$SkipSmoke) { Run-Native "$bin\ai_smoke.exe" @($model) }
Copy-Item "$bin\localai.dll" $dist -Force
Copy-Item "$root\DIAGNOSTICO.bat" $dist -Force
Copy-Item "$loveDir\*.dll" $dist -Force
Copy-Item $model "$dist\models\model.gguf" -Force
Copy-Item "$cache\MODEL-LICENSE.txt" "$dist\licenses\MODEL-LICENSE.txt" -Force
Copy-Item "$llama\LICENSE" "$dist\licenses\LLAMA-LICENSE.txt" -Force
Get-ChildItem $loveDir -File | Where-Object { $_.Name -match 'license|readme|changes' } | Copy-Item -Destination "$dist\licenses" -Force
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$game = Join-Path $cache 'app.love'
if(Test-Path $game){Remove-Item $game}
$archive = [System.IO.Compression.ZipFile]::Open($game,[System.IO.Compression.ZipArchiveMode]::Create)
try {
    Get-ChildItem "$root\app" -Recurse -File | ForEach-Object {
        $entry = $_.FullName.Substring(("$root\app").Length+1).Replace('\','/')
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$_.FullName,$entry) | Out-Null
    }
} finally { $archive.Dispose() }
$exe = [System.IO.File]::Create("$dist\LuaLocalAI.exe")
try { foreach($part in @($loveExe.FullName,$game)) { $src=[System.IO.File]::OpenRead($part); try { $src.CopyTo($exe) } finally { $src.Dispose() } } } finally { $exe.Dispose() }
if (!$SkipSmoke) {
    $report=Join-Path $cache 'app-selftest.txt'
    if(Test-Path $report){Remove-Item $report}
    $env:LOCALAI_SELFTEST=$report
    try {
        $process=Start-Process -FilePath "$dist\LuaLocalAI.exe" -WorkingDirectory $dist -PassThru
        if(!$process.WaitForExit(180000)){ $process.Kill(); throw 'Timeout no teste do aplicativo empacotado.' }
        if(!(Test-Path $report)){throw "Aplicativo nao iniciou o autoteste (exit $($process.ExitCode))."}
        $result=Get-Content $report -Raw
        Write-Host $result
        if($process.ExitCode -ne 0 -or !$result.StartsWith("PASS")){throw 'Falha no autoteste Lua/FFI/inferencia.'}
    } finally { Remove-Item Env:LOCALAI_SELFTEST -ErrorAction SilentlyContinue }
}
Write-Host "Pronto: $dist\LuaLocalAI.exe"
