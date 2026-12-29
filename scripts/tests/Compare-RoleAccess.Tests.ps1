# Pester 5 tests for 22-New-Employee-Workstation-Onboarding/Compare-RoleAccess.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
# The roles, groups and users are made up. No test contacts Active Directory.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Compare = Join-Path -Path $root -ChildPath '22-New-Employee-Workstation-Onboarding/Compare-RoleAccess.ps1'

    function Export-List {
        param([string]$Name, [string[]]$Line)
        $path = Join-Path -Path $TestDrive -ChildPath $Name
        [System.IO.File]::WriteAllLines($path, $Line)
        return $path
    }

    $script:Roles = Export-List 'roles.csv' 'Role,Group', 'Finance,GRP-Finance', 'Finance,GRP-Finance-Mailbox',
        'Reception,GRP-Reception', 'AllStaff,GRP-AllStaff'
}

Describe 'Compare-RoleAccess.ps1' {

    Context 'Comparison' {

        It 'reports only OK when the groups match the roles, and ignores Domain Users' {
            $groups = Export-List 'user.csv' '"Name"', '"Domain Users"', '"GRP-AllStaff"', '"GRP-Finance"', '"GRP-Finance-Mailbox"'
            $r = @(& $script:Compare -RolePath $script:Roles -Role Finance, AllStaff -GroupPath $groups)
            $r.Group | Should -Be @('GRP-AllStaff', 'GRP-Finance', 'GRP-Finance-Mailbox')
            $r.Status | Should -Be @('OK', 'OK', 'OK')
        }

        It 'finds a missing group and the role that gives it' {
            $groups = Export-List 'user.csv' 'Name', 'GRP-AllStaff', 'GRP-Finance'
            $r = @(& $script:Compare -RolePath $script:Roles -Role Finance, AllStaff -GroupPath $groups | Where-Object Status -eq 'Missing')
            $r.Group | Should -Be 'GRP-Finance-Mailbox'
            $r.GivenBy | Should -Be 'Finance'
        }

        It 'finds the groups of the previous job after a change of role' {
            $groups = Export-List 'user.csv' 'Name', 'GRP-AllStaff', 'GRP-Finance', 'GRP-Reception'
            $r = @(& $script:Compare -RolePath $script:Roles -Role Reception, AllStaff -GroupPath $groups | Where-Object Status -eq 'Extra')
            $r.Group | Should -Be 'GRP-Finance'
            $r.GivenBy | Should -Be 'Finance'
        }

        It 'marks an administration group, and leaves GivenBy empty when no role gives it' {
            $groups = Export-List 'user.csv' 'Name', 'GRP-AllStaff', 'Domain Admins', 'GRP-Old'
            $r = @(& $script:Compare -RolePath $script:Roles -Role AllStaff -GroupPath $groups)
            ($r | Where-Object Privileged).Group | Should -Be 'Domain Admins'
            ($r | Where-Object Group -eq 'GRP-Old').Status | Should -Be 'Extra'
            ($r | Where-Object Group -eq 'GRP-Old').GivenBy | Should -BeNullOrEmpty
        }

        It 'ignores upper and lower case, as Active Directory does' {
            $groups = Export-List 'user.csv' 'Name', 'grp-allstaff'
            (& $script:Compare -RolePath $script:Roles -Role allstaff -GroupPath $groups).Status | Should -Be 'OK'
        }

        It 'ignores the group given with -Ignore on a domain in another language' {
            $groups = Export-List 'user.csv' 'Name', 'GRP-AllStaff', 'Everyday Group'
            @(& $script:Compare -RolePath $script:Roles -Role AllStaff -GroupPath $groups -Ignore 'Everyday Group').Count | Should -Be 1
        }

        It 'reports every group of the role as missing when the account has only Domain Users' {
            $groups = Export-List 'user.csv' 'Name', 'Domain Users'
            (& $script:Compare -RolePath $script:Roles -Role Finance -GroupPath $groups).Status | Should -Be @('Missing', 'Missing')
        }
    }

    Context 'Files' {

        It 'reads semicolons and a #TYPE line' {
            $roles = Export-List 'roles-semicolon.csv' 'Role;Group;Note', 'AllStaff;GRP-AllStaff;made up'
            $groups = Export-List 'user.csv' '#TYPE Selected.Microsoft.ActiveDirectory.Management.ADGroup', '"Name";"SID"', '"GRP-AllStaff";"x"'
            (& $script:Compare -RolePath $roles -Role AllStaff -GroupPath $groups).Status | Should -Be 'OK'
        }

        It 'refuses an unknown role, a missing column, an empty list and a missing file' {
            $groups = Export-List 'user.csv' 'Name', 'GRP-AllStaff'
            { & $script:Compare -RolePath $script:Roles -Role Finanse -GroupPath $groups } | Should -Throw '*Role not found*Finanse*'
            { & $script:Compare -RolePath $groups -Role Finance -GroupPath $groups } | Should -Throw '*Missing column*Role, Group*'
            { & $script:Compare -RolePath $script:Roles -Role Finance -GroupPath (Export-List 'empty.csv' 'Name') } | Should -Throw '*list is empty*'
            { & $script:Compare -RolePath $script:Roles -Role Finance -GroupPath (Join-Path $TestDrive 'none.csv') } | Should -Throw '*File not found*'
        }
    }
}
