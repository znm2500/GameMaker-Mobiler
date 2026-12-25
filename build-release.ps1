#Requires -Version 5.1
[CmdletBinding()]
param([string]$MakeNsis)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$artifacts = Join-Path $root 'artifacts'
$stageName = 'build-' + [Guid]::NewGuid().ToString('N')
$stage = Join-Path $artifacts $stageName
$publish = Join-Path $stage 'publish'
$installer = 'GameMaker-Mobiler-Setup.exe'

# Git excludes bin/. Restore only the missing launchers and native libraries from
# the exact Temurin distribution matching the tracked lib/modules and config.
function Restore-JavaBin {
    $jre = Join-Path $root 'Tools\jre'
    $bin = Join-Path $jre 'bin'
    if (Test-Path -LiteralPath $bin) { return }

    $hash = 'a183e7280220ad5f6fe94ecbf025a5f10fc5797a0b18c600ed8f813c8158c530'
    $url = 'https://github.com/adoptium/temurin25-binaries/releases/download/jdk-25.0.3%2B9/OpenJDK25U-jre_x64_windows_hotspot_25.0.3_9.zip'
    $archive = Join-Path $stage 'temurin.zip'
    $ProgressPreference = 'SilentlyContinue'
    Write-Host 'Restoring Temurin 25.0.3+9 (Windows x64)...'
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $archive -TimeoutSec 300
    if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $hash) {
        throw 'Temurin archive SHA-256 mismatch.'
    }
    Expand-Archive -LiteralPath $archive -DestinationPath $stage
    $vendor = Join-Path $stage 'jdk-25.0.3+9-jre'
    if ((Get-FileHash -LiteralPath "$vendor\lib\modules").Hash -ne (Get-FileHash -LiteralPath "$jre\lib\modules").Hash) {
        throw 'The bundled Java modules do not match the downloaded Temurin version.'
    }
    # Same-volume directory rename avoids leaving a partial runtime if interrupted.
    [IO.Directory]::Move("$vendor\bin", $bin)
}

# Generate both sides from the same file list. Only empty directories are
# removed, so files added by the user survive uninstallation.
function Write-PayloadManifest {
    $versions = '2.0.6','2.2.2','2.3.0','2.3.2','2.3.7','2022.1','2022.3','2022.5','2022.8',
                '2022.11','2022.12','2023.2','2023.4','2023.6','2023.11','2024.8','2024.11','2024.13','2024.14'
    $files = @(
        Get-ChildItem -LiteralPath $publish -File -Recurse
        # Adjacent releases share binaries that compress well in a solid archive.
        foreach ($version in $versions) { Get-Item -LiteralPath "GMS2 APK\$version.apk" }
        Get-Item -LiteralPath 'Tools\apktool_3.0.3.jar','Tools\apksigner.jar','Tools\zipalign.exe','Tools\w.jks'
        Get-ChildItem -LiteralPath 'Tools\jre' -File -Recurse | Where-Object {
            $_.Name -notlike 'classes_*.jsa' -and $_.Name -notin 'desktop.ini','Thumbs.db'
        }
        Get-ChildItem -LiteralPath 'Tools\移植脚本' -File -Recurse | Where-Object { $_.Extension -in '.csx','.gml','.png','.csv','.ogg','.txt' }
    )
    $install = [Collections.Generic.List[string]]::new()
    $remove = [Collections.Generic.List[string]]::new()
    $directories = @{}
    $lastDir = $null
    foreach ($file in $files) {
        $source = $file.FullName.Substring($root.Length + 1)
        $target = $source
        if ($file.FullName.StartsWith("$publish\", [StringComparison]::OrdinalIgnoreCase)) {
            $target = $file.FullName.Substring($publish.Length + 1)
        }
        if ($source.Contains('$')) { throw "Unsupported NSIS filename: $source" }
        $dir = [IO.Path]::GetDirectoryName($target)
        if ($dir -ne $lastDir) {
            $install.Add(('SetOutPath "$INSTDIR\{0}"' -f $dir))
            $lastDir = $dir
            while ($dir -and !$directories.ContainsKey($dir)) {
                $directories[$dir] = $true
                $dir = [IO.Path]::GetDirectoryName($dir)
            }
        }
        $install.Add(('File "{0}"' -f $source))
        $remove.Add(('Delete "$INSTDIR\{0}"' -f $target))
    }
    foreach ($dir in ($directories.Keys | Sort-Object Length -Descending)) {
        $remove.Add(('RMDir "$INSTDIR\{0}"' -f $dir))
    }
    Set-Content -LiteralPath "$stage\install.nsh" -Value $install -Encoding UTF8
    Set-Content -LiteralPath "$stage\uninstall.nsh" -Value $remove -Encoding UTF8
    Write-Host ('Packaging {0} files ({1:N1} MiB)' -f $files.Count, (($files | Measure-Object Length -Sum).Sum / 1MB))
}

if (!$MakeNsis) {
    $MakeNsis = (Get-Command makensis.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (!$MakeNsis) {
        $MakeNsis = @("$env:ProgramFiles\NSIS\makensis.exe", "${env:ProgramFiles(x86)}\NSIS\makensis.exe") |
            Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    }
}
if (!$MakeNsis) { throw 'Install NSIS 3 or pass -MakeNsis with the path to makensis.exe.' }
$MakeNsis = (Resolve-Path -LiteralPath $MakeNsis).Path

# A new directory prevents old DLLs, language packs and local files leaking into a build.
New-Item -ItemType Directory -Path $stage | Out-Null
Push-Location -LiteralPath $root
try {
    Restore-JavaBin
    foreach ($path in @('Tools\jre\bin\java.exe', 'Tools\jre\bin\server\jvm.dll', 'Tools\jre\lib\modules',
            'Tools\移植脚本\导入所有音乐.csx', 'Tools\移植脚本\安卓脚本v2.0\Mobile集成脚本.csx',
            'Tools\移植脚本\安卓脚本v2.0\MobileScript\ImportFonts.csx',
            'Tools\移植脚本\安卓脚本v2.0\MobileScript\ImportGraphics.csx')) {
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing runtime file: $path" }
    }

    $publishArgs = @('publish', 'GameMaker-Mobiler\GameMaker-Mobiler.csproj', '-c', 'Release', '-r', 'win-x64',
        '--no-self-contained', '-o', $publish, '-p:SatelliteResourceLanguages=zh-Hans', '-p:DebugType=None',
        '-p:GenerateDocumentationFile=false', '-p:GeneratePackageOnBuild=false')
    & dotnet @publishArgs
    if ($LASTEXITCODE) { throw "dotnet publish failed ($LASTEXITCODE)." }
    foreach ($file in @('GameMaker-Mobiler.exe', 'Magick.Native-Q8-x64.dll', 'zh-Hans\Microsoft.CodeAnalysis.resources.dll',
            'GameSpecificData\Underanalyzer\gamemaker.json')) {
        if (!(Test-Path -LiteralPath "$publish\$file" -PathType Leaf)) { throw "Missing publish file: $file" }
    }
    Write-PayloadManifest
    & $MakeNsis '/V2' '/INPUTCHARSET' 'UTF8' "/DSTAGE=artifacts\$stageName" 'Setup.nsi'
    if ($LASTEXITCODE) { throw "NSIS failed ($LASTEXITCODE)." }

    $hash = (Get-FileHash -LiteralPath "$stage\$installer" -Algorithm SHA256).Hash.ToLowerInvariant()
    Move-Item -LiteralPath "$stage\$installer" -Destination "$artifacts\$installer" -Force
    Set-Content -LiteralPath "$artifacts\$installer.sha256" -Value "$hash  $installer" -Encoding ASCII
    Write-Host ('Created {0}\{1} ({2:N1} MiB)' -f $artifacts, $installer, ((Get-Item "$artifacts\$installer").Length / 1MB))
} finally {
    Pop-Location
    if ((Resolve-Path -LiteralPath $stage).Path -eq (Join-Path $artifacts $stageName)) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
