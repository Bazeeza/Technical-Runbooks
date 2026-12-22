# Pester 5 tests for 13-Backup-and-Restore/Test-RestoredFiles.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# Each test builds a small source folder and a "restored" copy in TestDrive, changes the copy on
# purpose, and checks the exit code and the CSV report. No real backup is read.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $script:Checker = Join-Path -Path $root -ChildPath '13-Backup-and-Restore/Test-RestoredFiles.ps1'

    # Creates the files of a hashtable (relative path -> content) under a folder
    function Write-TestTree {
        param([string]$Folder, [hashtable]$Files)
        New-Item -ItemType Directory -Path $Folder -Force | Out-Null
        foreach ($relative in $Files.Keys) {
            $path = Join-Path -Path $Folder -ChildPath $relative
            New-Item -ItemType Directory -Path (Split-Path -Path $path -Parent) -Force | Out-Null
            Set-Content -LiteralPath $path -Value $Files[$relative] -NoNewline
        }
    }

    # Runs the check, returns the exit code and the lines of the CSV report
    function Invoke-Checker {
        param([hashtable]$Source, [hashtable]$Restored)
        $case = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString('N'))
        $sourceFolder = Join-Path -Path $case -ChildPath 'source'
        $restoredFolder = Join-Path -Path $case -ChildPath 'restored'
        Write-TestTree -Folder $sourceFolder -Files $Source
        Write-TestTree -Folder $restoredFolder -Files $Restored
        $report = Join-Path -Path $case -ChildPath 'report.csv'
        & $script:Checker -SourcePath $sourceFolder -RestoredPath $restoredFolder -ReportPath $report -WarningAction SilentlyContinue 6>$null | Out-Null
        [pscustomobject]@{
            ExitCode = $LASTEXITCODE
            Rows     = @(if (Test-Path -LiteralPath $report) { Import-Csv -LiteralPath $report })
            Source   = $sourceFolder
        }
    }

    $script:Files = @{ 'budget.xlsx' = 'figures'; 'notes.txt' = 'minutes'; 'Archive/2025/q4.txt' = 'old figures' }
}

Describe 'Test-RestoredFiles.ps1' {

    It 'parses without errors' {
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($script:Checker, [ref]$null, [ref]$errors) | Out-Null
        $errors | Should -BeNullOrEmpty
    }

    It 'passes with exit code 0 when every file came back identical' {
        $result = Invoke-Checker -Source $script:Files -Restored $script:Files
        $result.ExitCode | Should -Be 0
        $result.Rows.Count | Should -Be 3
        @($result.Rows | Where-Object { $_.Status -ne 'Match' }).Count | Should -Be 0
    }

    It 'reports a file whose content changed as Different' {
        $restored = $script:Files.Clone()
        $restored['notes.txt'] = 'minutes, edited'
        $result = Invoke-Checker -Source $script:Files -Restored $restored
        $result.ExitCode | Should -Be 1
        $row = $result.Rows | Where-Object { $_.Status -eq 'Different' }
        $row.RelativePath | Should -Be 'notes.txt'
        $row.SourceHash | Should -Not -Be $row.RestoredHash
    }

    It 'reports a file that did not come back as Missing, with its path in a subfolder' {
        $restored = $script:Files.Clone()
        $restored.Remove('Archive/2025/q4.txt')
        $result = Invoke-Checker -Source $script:Files -Restored $restored
        $result.ExitCode | Should -Be 1
        $row = $result.Rows | Where-Object { $_.Status -eq 'Missing' }
        ($row.RelativePath -replace '\\', '/') | Should -Be 'Archive/2025/q4.txt'
    }

    It 'reports a file found only in the restored folder as Extra' {
        $restored = $script:Files.Clone()
        $restored['unexpected.tmp'] = 'temp'
        $result = Invoke-Checker -Source $script:Files -Restored $restored
        $result.ExitCode | Should -Be 1
        ($result.Rows | Where-Object { $_.Status -eq 'Extra' }).RelativePath | Should -Be 'unexpected.tmp'
    }

    It 'matches paths without regard to case, as Windows does' {
        $result = Invoke-Checker -Source @{ 'Report.TXT' = 'same' } -Restored @{ 'report.txt' = 'same' }
        $result.ExitCode | Should -Be 0
        $result.Rows[0].Status | Should -Be 'Match'
    }

    It 'fails when the source folder is empty, because nothing was proven' {
        $result = Invoke-Checker -Source @{} -Restored @{}
        $result.ExitCode | Should -Be 1
    }

    It 'stops with exit code 2 when a folder does not exist' {
        $missing = Join-Path -Path $TestDrive -ChildPath 'no-such-folder'
        & $script:Checker -SourcePath $missing -RestoredPath $TestDrive -ErrorAction SilentlyContinue 6>$null | Out-Null
        $LASTEXITCODE | Should -Be 2
    }

    It 'changes nothing in the source folder' {
        $result = Invoke-Checker -Source $script:Files -Restored @{ 'notes.txt' = 'other' }
        $after = @(Get-ChildItem -LiteralPath $result.Source -Recurse -File)
        $after.Count | Should -Be 3
        Get-Content -LiteralPath (Join-Path -Path $result.Source -ChildPath 'notes.txt') -Raw | Should -Be 'minutes'
    }
}
