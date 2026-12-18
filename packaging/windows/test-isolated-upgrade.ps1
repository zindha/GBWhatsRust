# Run from the repository root. The disposable package gets fresh component,
# upgrade, shortcut, registry and executable identities on every run.
param(
    [string]$Wix = 'wix',
    [string]$Extension = 'WixToolset.Util.wixext',
    [ValidateSet('afterInstallValidate', 'afterInstallInitialize', 'afterInstallExecute', 'afterInstallExecuteAgain')]
    [string]$Schedule = 'afterInstallExecute'
)
$ErrorActionPreference = 'Stop'
$name = 'GBTest' + [guid]::NewGuid().ToString('N')
$root = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP $name)).FullName
$folder = Join-Path $env:LOCALAPPDATA "Programs\$name-NativePlus"
$program = Join-Path $folder "$name-native.exe"
$registry = "HKCU:\Software\$name"
$shortcut = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\$name.lnk"
$source = Get-Content packaging/windows/zapfast.wxs -Raw -Encoding UTF8
$source = $source -replace 'GBWhatsRust', $name
$source = $source -replace 'Schedule="afterInstallExecute"', "Schedule=`"$Schedule`""
foreach ($guid in ([regex]::Matches($source, '\{[A-F0-9-]{36}\}').Value | Sort-Object -Unique)) {
    $source = $source.Replace($guid, [guid]::NewGuid().ToString('B').ToUpperInvariant())
}
if ($source -match 'gbwhatsrust|C43D1D43|D8B7C447' -or (Test-Path $registry -PathType Container)) {
    throw 'Package identity collision'
}
$upgrade = ([xml]$source).Wix.Package.UpgradeCode
$installer = New-Object -ComObject WindowsInstaller.Installer
function Get-FixtureProducts {
    @($installer.GetType().InvokeMember('RelatedProducts', 'GetProperty', $null, $installer, @($upgrade)) |
        Where-Object { $installer.ProductState($_) -ge 0 } |
        ForEach-Object { [pscustomobject]@{ Code = $_; Version = $installer.ProductInfo($_, 'VersionString'); State = $installer.ProductState($_) } })
}
Copy-Item packaging/windows/zapfast.ico, packaging/windows/zapfast-installer.txt, README.md, LICENSE, THIRD-PARTY-NOTICES.md -Destination $root
function New-FixturePackage([string]$version, [switch]$FailUpgrade) {
    $xml = $source
    if ($FailUpgrade) {
        # Fail after new files are copied but before RemoveExistingProducts, so
        # Windows Installer must roll the new product back and keep the old one.
        $xml = $xml.Replace('<InstallExecuteSequence>', '<CustomAction Id="TestFailure" Error="Controlled rollback test" /><InstallExecuteSequence><Custom Action="TestFailure" After="InstallFiles" Condition="NOT Installed" />')
    }
    Set-Content -Path "$root\test.wxs" -Value $xml -Encoding UTF8
    Set-Content -Path "$root\$name-native.exe" -Value $version -NoNewline
    & $Wix build "$root\test.wxs" -arch x64 -ext $Extension -d "Version=$version" -d "SourceDir=$root" -pdbtype none -o "$root\$version.msi"
    if ($LASTEXITCODE) { throw "Build failed $version" }
}
function Invoke-FixturePackage([string]$version, [string]$operation, [int]$expected) {
    $log = "$root\$version-$operation.log"
    $p = Start-Process msiexec.exe -ArgumentList "/$operation `"$root\$version.msi`" /qn /norestart /l*v `"$log`"" -Wait -PassThru
    if ($p.ExitCode -ne $expected) { throw "Unexpected MSI result $($p.ExitCode). See $log" }
    if ($expected -eq 1603 -and !(Select-String -Path $log -SimpleMatch 'Controlled rollback test' -Quiet)) { throw "Wrong failure. See $log" }
}
function Assert-FixtureVersion([string]$version) {
    if ((Get-Content $program -Raw) -ne $version) { throw "Expected $version in $program" }
    $products = @(Get-FixtureProducts)
    if ($products.Count -ne 1 -or $products[0].Version -ne $version -or $products[0].State -ne 5) {
        $detail = ($products | ForEach-Object { "$($_.Code)=$($_.Version)/$($_.State)" }) -join ', '
        throw "Incorrect registered products after $version ($Schedule): $detail"
    }
}
New-FixturePackage '0.23.0'
New-FixturePackage '0.24.0'
New-FixturePackage '0.25.0' -FailUpgrade
New-FixturePackage '0.26.0'
$installed = $null
$failure = $null
try {
    Invoke-FixturePackage '0.23.0' i 0
    $installed = '0.23.0'
    Assert-FixtureVersion $installed
    Invoke-FixturePackage '0.24.0' i 0
    $installed = '0.24.0'
    Assert-FixtureVersion $installed
    Invoke-FixturePackage '0.25.0' i 1603
    Assert-FixtureVersion $installed
    Invoke-FixturePackage '0.26.0' i 0
    $installed = '0.26.0'
    Assert-FixtureVersion $installed
    Write-Output "Install, upgrade and controlled rollback passed ($Schedule)"
    Write-Output 'Upgrade after rollback passed'
} catch {
    $failure = $_
} finally {
    # Remove every fixture product, newest first, so one failed rollback cannot
    # block uninstalling the remaining fixture versions.
    $products = @(Get-FixtureProducts | Sort-Object Version -Descending)
    foreach ($product in $products) {
        $p = Start-Process msiexec.exe -ArgumentList "/x $($product.Code) /qn /norestart" -Wait -PassThru
        if ($p.ExitCode -ne 0) { Write-Output "Fixture cleanup exit $($p.ExitCode) for $($product.Code)" }
    }
    if (Test-Path $folder) { Remove-Item -LiteralPath $folder -Recurse -Force }
    if (Test-Path $shortcut) { Remove-Item -LiteralPath $shortcut -Force }
    if (Test-Path $registry) { Remove-Item -LiteralPath $registry -Recurse -Force }
}
if ($failure) { throw $failure }
if (Test-Path $program) { throw 'Program survived uninstall' }
if (Test-Path $shortcut) { throw 'Shortcut survived uninstall' }
if (Test-Path $registry) { throw 'Registry key survived uninstall' }
if (@(Get-FixtureProducts).Count -ne 0) { throw 'Fixture product survived uninstall' }
Remove-Item -LiteralPath $root -Recurse -Force
Write-Output 'Uninstall passed'
