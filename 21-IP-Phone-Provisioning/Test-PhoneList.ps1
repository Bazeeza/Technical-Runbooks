<#
.SYNOPSIS
    Checks a list of IP phones before a deployment and gives the name of the configuration file that
    each phone will ask for. Offline: it reads one CSV file.

.DESCRIPTION
    Most provisioning errors are typing errors: a MAC address with a missing digit, the same phone
    twice, two phones with the same extension, or a file name in the wrong case. The script reads
    the list of the deployment, changes nothing, and returns one object per phone with:

      - The MAC address in the usual form (00-00-5e-00-53-01)
      - The name of the configuration file for the brand
      - Problems: what must be corrected before the phone is plugged in
      - Verdict: OK or Fix

    The CSV file needs the columns Mac, Extension and Brand. Other columns are ignored. The comma and
    the semicolon (Excel with French regional settings) are both accepted as separators.

    Never put a SIP secret in this list: the script warns when a column looks like one.

.PARAMETER Path
    CSV file with the list of phones.

.PARAMETER ProvisioningPath
    Optional. Folder of the provisioning server, or a copy of it. The script checks that the file of
    each phone is there, with the exact upper and lower case: a Linux server treats 0000AB.cfg and
    0000ab.cfg as two different files. The files are not opened.

.EXAMPLE
    .\Test-PhoneList.ps1 -Path .\phones.csv
    Checks the list and shows the file name of each phone.

.EXAMPLE
    .\Test-PhoneList.ps1 -Path .\phones.csv -ProvisioningPath \\prov01\phones | Where-Object Verdict -eq 'Fix'
    Shows only the phones to correct, including those without a configuration file.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11, with Pester tests on made-up lists
    Source : https://documentation.grandstream.com/knowledge-base/sip-device-provisioning-guide/
             https://www.cisco.com/c/en/us/td/docs/voice_ip_comm/cucme/admin/configuration/manual/cmeadm/cmefiles.html
             https://www.manualslib.com/manual/1599211/Yealink-Vp59.html?page=27
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [string]$ProvisioningPath
)

$ErrorActionPreference = 'Stop'

# {0} is the MAC address in lower case, {1} in upper case, both without separators
$fileNames = @{
    'Cisco'       = 'SEP{1}.cnf.xml'
    'Grandstream' = 'cfg{0}.xml'
    'Yealink'     = '{0}.cfg'
}

if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw ('File not found: {0}' -f $Path) }
$header = Get-Content -LiteralPath $Path -TotalCount 1
$delimiter = if ($header -and $header.Contains(';')) { ';' } else { ',' }
$rows = @(Import-Csv -LiteralPath $Path -Delimiter $delimiter)
if ($rows.Count -eq 0) { throw 'The list has no phone.' }

$columns = @($rows[0].PSObject.Properties.Name)
$missing = @('Mac', 'Extension', 'Brand' | Where-Object { $columns -notcontains $_ })
if ($missing.Count -gt 0) { throw ('Missing column(s) in the list: {0}' -f ($missing -join ', ')) }
$secretColumns = @($columns | Where-Object { $_ -match 'secret|password|passwd|mot de passe' })
if ($secretColumns.Count -gt 0) {
    Write-Warning ('The list has a column that looks like a password ({0}): remove it, SIP secrets stay on the PBX.' -f ($secretColumns -join ', '))
}

$serverFiles = $null
if ($ProvisioningPath) {
    if (-not (Test-Path -LiteralPath $ProvisioningPath -PathType Container)) { throw ('Folder not found: {0}' -f $ProvisioningPath) }
    $serverFiles = @(Get-ChildItem -LiteralPath $ProvisioningPath -File | ForEach-Object { $_.Name })
}

# First pass: clean values, needed to find the duplicates
$phones = @(foreach ($row in $rows) {
    [pscustomobject]@{
        Mac       = ([string]$row.Mac -replace '[\s:.\-]', '').ToLowerInvariant()
        MacText   = [string]$row.Mac
        Extension = ([string]$row.Extension).Trim()
        Brand     = ([string]$row.Brand).Trim()
    }
})
$macCount = @{}
$extensionCount = @{}
foreach ($phone in $phones) {
    $macCount[$phone.Mac] = 1 + $macCount[$phone.Mac]
    $extensionCount[$phone.Extension] = 1 + $extensionCount[$phone.Extension]
}

# Second pass: one result per phone. Line 1 of the file is the header.
$lineNumber = 1
foreach ($phone in $phones) {
    $lineNumber++
    $problems = New-Object -TypeName System.Collections.Generic.List[string]
    $macIsValid = $phone.Mac -match '^[0-9a-f]{12}$'
    $fileName = $null

    if (-not $macIsValid) {
        $problems.Add(('"{0}" is not a MAC address of 12 hexadecimal digits: read the label again (Excel can also change a MAC address made only of digits)' -f $phone.MacText))
    }
    else {
        # The lowest bit of the first byte marks a group address, never the address of a device
        if ([Convert]::ToInt32($phone.Mac.Substring(0, 2), 16) -band 1) { $problems.Add('This is a multicast address, not the address of a phone: read the label again') }
        if ($macCount[$phone.Mac] -gt 1) { $problems.Add('The same MAC address is in the list more than once') }
    }

    if ($phone.Extension -notmatch '^\d+$') { $problems.Add(('"{0}" is not an extension number' -f $phone.Extension)) }
    elseif ($extensionCount[$phone.Extension] -gt 1) { $problems.Add(('Extension {0} is in the list more than once' -f $phone.Extension)) }

    if (-not $fileNames.ContainsKey($phone.Brand)) {
        $problems.Add(('File name unknown for the brand "{0}": see the provisioning guide of the vendor. Known brands: {1}' -f $phone.Brand, (($fileNames.Keys | Sort-Object) -join ', ')))
    }
    elseif ($macIsValid) {
        $fileName = $fileNames[$phone.Brand] -f $phone.Mac, $phone.Mac.ToUpperInvariant()
        if ($null -ne $serverFiles -and $serverFiles -cnotcontains $fileName) {
            if ($serverFiles -contains $fileName) { $problems.Add('The file exists with another upper or lower case: a Linux server will not find it') }
            else { $problems.Add('No configuration file for this phone in the folder') }
        }
    }

    [pscustomobject]@{
        Line      = $lineNumber
        Extension = $phone.Extension
        Mac       = if ($macIsValid) { ($phone.Mac -replace '(..)(?!$)', '$1-') } else { $phone.MacText }
        FileName  = $fileName
        Verdict   = if ($problems.Count) { 'Fix' } else { 'OK' }
        Problems  = $problems.ToArray()
    }
}
