# Pester 5 tests for 21-IP-Phone-Provisioning/Test-PhoneList.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
# The lists are made up. The MAC addresses come from the documentation range of RFC 9542.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Check = Join-Path -Path $root -ChildPath '21-IP-Phone-Provisioning/Test-PhoneList.ps1'

    function Export-List {
        param([string[]]$Row, [string]$Header = 'Mac,Extension,Brand')
        $path = Join-Path -Path $TestDrive -ChildPath 'phones.csv'
        Set-Content -LiteralPath $path -Value (@($Header) + $Row) -Encoding ASCII
        return $path
    }
}

Describe 'Test-PhoneList.ps1' {

    Context 'Name of the configuration file' {

        It 'gives <Expected> for <Brand>' -ForEach @(
            @{ Brand = 'Cisco'; Expected = 'SEP00005E0053AB.cnf.xml' }
            @{ Brand = 'Grandstream'; Expected = 'cfg00005e0053ab.xml' }
            @{ Brand = 'Yealink'; Expected = '00005e0053ab.cfg' }
        ) {
            $r = & $script:Check -Path (Export-List "00:00:5E:00:53:ab,201,$Brand")
            $r.FileName | Should -BeExactly $Expected
            $r.Verdict | Should -Be 'OK'
        }

        It 'reads the MAC address written as <Mac>' -ForEach @(
            @{ Mac = '00005E0053AB' }
            @{ Mac = '00-00-5E-00-53-AB' }
            @{ Mac = '0000.5e00.53ab' }
            @{ Mac = ' 00:00:5e:00:53:ab ' }
        ) {
            (& $script:Check -Path (Export-List "$Mac,201,Yealink")).Mac | Should -BeExactly '00-00-5e-00-53-ab'
        }

        It 'does not guess the file name of another brand' {
            $r = & $script:Check -Path (Export-List '00005e005301,201,Other')
            $r.FileName | Should -BeNullOrEmpty
            $r.Problems | Should -BeLike 'File name unknown for the brand "Other"*'
        }
    }

    Context 'Errors in the list' {

        It 'refuses the MAC address <Mac>' -ForEach @(
            @{ Mac = '00005e00530'; Expected = '*is not a MAC address*' }
            @{ Mac = '00005e00530g'; Expected = '*is not a MAC address*' }
            @{ Mac = '1.23457E+11'; Expected = '*Excel*' }
            @{ Mac = '01005e901001'; Expected = 'This is a multicast address*' }
        ) {
            $r = & $script:Check -Path (Export-List "$Mac,201,Yealink")
            $r.Verdict | Should -Be 'Fix'
            $r.Problems | Should -BeLike $Expected
        }

        It 'finds the same MAC address in two formats, on both lines' {
            $r = @(& $script:Check -Path (Export-List '00005e005301,201,Yealink', '00:00:5E:00:53:01,202,Yealink', '00005e005303,203,Yealink'))
            $r.Verdict | Should -Be @('Fix', 'Fix', 'OK')
            $r.Line | Should -Be @(2, 3, 4)
            $r[0].Problems | Should -BeLike 'The same MAC address*'
        }

        It 'finds an extension used twice, and one that is not a number' {
            $r = @(& $script:Check -Path (Export-List '00005e005301,201,Yealink', '00005e005302,201,Yealink', '00005e005303,,Yealink'))
            $r[1].Problems | Should -BeLike 'Extension 201 is in the list more than once'
            $r[2].Problems | Should -BeLike '*is not an extension number'
        }

        It 'reads a list saved with semicolons' {
            (& $script:Check -Path (Export-List -Header 'Mac;Extension;Brand;Jack' -Row '00005e005301;201;Cisco;1-A-12')).Verdict | Should -Be 'OK'
        }

        It 'warns about a password column without showing its values' {
            $path = Export-List -Header 'Mac,Extension,Brand,Secret' -Row '00005e005301,201,Cisco,made-up-value'
            $output = & $script:Check -Path $path 3>&1 | Out-String
            $output | Should -BeLike '*looks like a password (Secret)*'
            $output | Should -Not -BeLike '*made-up-value*'
        }
    }

    Context 'Files on the provisioning server' {

        BeforeAll {
            $script:Server = Join-Path -Path $TestDrive -ChildPath 'server'
            $null = New-Item -Path $script:Server -ItemType Directory
            foreach ($name in '00005e0053ab.cfg', '00005E0053CD.cfg') {
                Set-Content -LiteralPath (Join-Path -Path $script:Server -ChildPath $name) -Value 'made-up file' -Encoding ASCII
            }
        }

        It 'finds the file, a file in the wrong case and a missing file' {
            $list = Export-List '00005e0053ab,201,Yealink', '00005e0053cd,202,Yealink', '00005e0053ef,203,Yealink'
            $r = @(& $script:Check -Path $list -ProvisioningPath $script:Server)
            $r[0].Verdict | Should -Be 'OK'
            $r[1].Problems | Should -BeLike '*another upper or lower case*'
            $r[2].Problems | Should -BeLike 'No configuration file*'
        }
    }

    Context 'Lists that cannot be read' {

        It 'refuses a list without a needed column, an empty list and a missing file or folder' {
            { & $script:Check -Path (Export-List -Header 'Mac,Brand' -Row '00005e005301,Cisco') } | Should -Throw '*Missing column*Extension*'
            { & $script:Check -Path (Export-List -Row @()) } | Should -Throw '*no phone*'
            { & $script:Check -Path (Join-Path $TestDrive 'none.csv') } | Should -Throw '*File not found*'
            { & $script:Check -Path (Export-List '00005e005301,201,Cisco') -ProvisioningPath (Join-Path $TestDrive 'none') } | Should -Throw '*Folder not found*'
        }
    }
}
