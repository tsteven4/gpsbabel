# set up environmental variables for Qt and MSVC
# see https://github.com/microsoft/vswhere/wiki/Start-Developer-Command-Prompt


param(
    [string]$qtdir = 'C:\Qt\6.12.1\msvc2022_64',
    [ValidateSet('x86', 'amd64', 'arm64')][string]$arch = 'amd64',
    [ValidateSet('x86', 'amd64', 'arm64')][string]$host_arch = 'amd64',
    [string]$vcversion
)

$ErrorActionPreference = 'Stop'

function Invoke-QtEnvironment {
    param([string]$InstallationPath)

    $qtBin = Join-Path -Path $InstallationPath -ChildPath 'bin'
    if (-not (Test-Path -LiteralPath $qtBin -PathType Container)) {
        throw "Qt bin directory not found: $qtBin"
    }

    # Normalize trailing slashes to prevent near-duplicate matches
    $normalizedQtBin = $qtBin.TrimEnd('\')

    # Remove existing instances (case-insensitive) and prepend to the front
    $filteredPaths = ($env:Path -split ';') | Where-Object {
        $_ -and ($_.TrimEnd('\') -ne $normalizedQtBin)
    }

    $env:Path = (@($normalizedQtBin) + $filteredPaths) -join ';'
}

function Invoke-VSDevEnvironment {
    param(
        [string]$Arch,
        [string]$HostArch,
        [string]$VcVersion
    )

    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path -LiteralPath $vswhere)) {
        throw "vswhere.exe not found at: $vswhere"
    }

    $installationPath = & $vswhere -latest -property installationPath
    if (-not $installationPath) {
        throw 'No Visual Studio installation found.'
    }

    $devShellModule = Join-Path -Path $installationPath -ChildPath 'Common7\Tools\Microsoft.VisualStudio.DevShell.dll'
    Import-Module $devShellModule

    $enterArgs = @{
        VsInstallPath         = $installationPath
        Arch                  = $Arch
        HostArch              = $HostArch
        SkipAutomaticLocation = $true
    }

    if ($VcVersion) {
        $enterArgs.DevCmdArguments = "-vcvars_ver=$VcVersion"
    }

    Enter-VsDevShell @enterArgs
}

Invoke-QtEnvironment -InstallationPath $qtdir
# verify qmake can be found.
Get-Command qmake.exe | Format-Table -AutoSize -Wrap

Invoke-VSDevEnvironment -Arch $arch -HostArch $host_arch -VcVersion $vcversion
# verify the c compiler can be found.
Get-Command cl.exe | Format-Table -AutoSize -Wrap
