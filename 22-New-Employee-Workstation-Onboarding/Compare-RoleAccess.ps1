<#
.SYNOPSIS
    Compares the groups of a user with the groups that their role should give. Offline: it reads two
    CSV files.

.DESCRIPTION
    Finds what is missing on the first day, and what is left over after a change of job. Returns one
    object per group, with a Status:

      OK      : the role gives this group and the user has it
      Missing : the role gives this group and the user does not have it
      Extra   : the user has this group and no role of the user gives it

    An Extra group that is a built-in administration group of Active Directory is marked
    Privileged: remove it, or find its separate approval.

    The script does not contact Active Directory and changes nothing. It compares direct memberships
    only: a group received through another group is not in the export.

.PARAMETER RolePath
    CSV file that describes the roles, with the columns Role and Group, one line per group.

.PARAMETER Role
    Role or roles of the user, as written in the Role column.

.PARAMETER GroupPath
    CSV file of the groups of the user, with a Name column. To create it:
    Get-ADPrincipalGroupMembership jdoe | Select-Object Name | Export-Csv .\jdoe.csv -NoTypeInformation -Encoding UTF8

.PARAMETER Ignore
    Groups that every account has. Default: Domain Users. The name is different on a domain
    installed in another language.

.EXAMPLE
    .\Compare-RoleAccess.ps1 -RolePath .\roles.csv -Role Finance, AllStaff -GroupPath .\jdoe.csv
    Shows every group with its status.

.EXAMPLE
    .\Compare-RoleAccess.ps1 -RolePath .\roles.csv -Role Reception, AllStaff -GroupPath .\jdoe.csv | Where-Object Status -ne 'OK'
    After a change of job, shows only the groups to add and to remove.

.NOTES
    Author : bazeeza
    Tested : Windows PowerShell 5.1 on Windows 11, with Pester tests on made-up lists
    Source : https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-adprincipalgroupmembership
             https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/appendix-b--privileged-accounts-and-groups-in-active-directory
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RolePath,

    [Parameter(Mandatory = $true)]
    [string[]]$Role,

    [Parameter(Mandatory = $true)]
    [string]$GroupPath,

    [string[]]$Ignore = @('Domain Users')
)

$ErrorActionPreference = 'Stop'

$privileged = 'Domain Admins', 'Enterprise Admins', 'Schema Admins', 'Administrators', 'Account Operators',
              'Server Operators', 'Backup Operators', 'Print Operators', 'DnsAdmins', 'Group Policy Creator Owners'

# Reads a CSV file with commas or semicolons, and stops when a needed column is missing
function Import-List {
    param([string]$Path, [string[]]$Column)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw ('File not found: {0}' -f $Path) }
    # Export-Csv of Windows PowerShell 5.1 writes a #TYPE line first when -NoTypeInformation is forgotten
    $header = Get-Content -LiteralPath $Path -TotalCount 2 | Where-Object { $_ -notlike '#TYPE*' } | Select-Object -First 1
    $delimiter = if ($header -and $header.Contains(';')) { ';' } else { ',' }
    $rows = @(Import-Csv -LiteralPath $Path -Delimiter $delimiter -Encoding UTF8)
    if ($rows.Count -eq 0) { throw ('The list is empty: {0}' -f $Path) }
    $missing = @($Column | Where-Object { $rows[0].PSObject.Properties.Name -notcontains $_ })
    if ($missing.Count) { throw ('Missing column(s) in {0}: {1}' -f $Path, ($missing -join ', ')) }
    $rows
}

$roleRows = @(Import-List -Path $RolePath -Column 'Role', 'Group')
$unknown = @($Role | Where-Object { @($roleRows.Role) -notcontains $_ })
if ($unknown.Count) { throw ('Role not found in {0}: {1}' -f $RolePath, ($unknown -join ', ')) }

$expected = @($roleRows | Where-Object { $Role -contains $_.Role } | ForEach-Object { $_.Group.Trim() } | Sort-Object -Unique)
$actual = @(Import-List -Path $GroupPath -Column 'Name' | ForEach-Object { $_.Name.Trim() } |
    Where-Object { $Ignore -notcontains $_ } | Sort-Object -Unique)

foreach ($group in @($expected + $actual | Sort-Object -Unique)) {
    $isExpected = $expected -contains $group
    $status = if (-not $isExpected) { 'Extra' } elseif ($actual -contains $group) { 'OK' } else { 'Missing' }
    # The role that gives an extra group is often the previous job of the user
    $source = @($roleRows | Where-Object { $_.Group.Trim() -eq $group -and ($status -eq 'Extra' -or $Role -contains $_.Role) } |
        ForEach-Object { $_.Role } | Sort-Object -Unique)
    [pscustomobject]@{
        Group      = $group
        Status     = $status
        GivenBy    = ($source -join ', ')
        Privileged = ($privileged -contains $group)
    }
}
