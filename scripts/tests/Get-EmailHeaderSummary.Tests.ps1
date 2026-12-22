# Pester 5 tests for 14-Phishing-Report-and-First-Response/Get-EmailHeaderSummary.ps1
# Run from the repository root:  Invoke-Pester -Path ./scripts/tests -Output Detailed
#
# The script only reads a text file, so the tests use the fictional sample of the runbook folder
# and small header blocks written to TestDrive. Every domain is a reserved example domain or the
# Microsoft documentation name contoso.com, as in the sample.

BeforeAll {
    $root = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    $folder = Join-Path -Path $root -ChildPath '14-Phishing-Report-and-First-Response'
    $script:Summary = Join-Path -Path $folder -ChildPath 'Get-EmailHeaderSummary.ps1'
    $script:Sample = Join-Path -Path $folder -ChildPath 'sample-headers-suspicious.txt'

    # Writes a header block to TestDrive and runs the script on it
    function Invoke-Summary {
        param([string[]]$Lines)
        $file = Join-Path -Path $TestDrive -ChildPath 'headers.txt'
        Set-Content -LiteralPath $file -Value $Lines
        & $script:Summary -Path $file
    }

    # A message that passes every check, used as the base of several tests
    $script:CleanHeaders = @(
        'Received: from mail.contoso.com (198.51.100.10) by mx.fabrikam.example (192.0.2.20)'
        ' with ESMTP; Mon, 26 Oct 2026 09:00:01 +0000'
        'Authentication-Results: spf=pass (sender IP is 198.51.100.10)'
        ' smtp.mailfrom=contoso.com; dkim=pass header.d=contoso.com;dmarc=pass'
        ' action=none header.from=contoso.com;compauth=pass reason=100'
        'Return-Path: billing@contoso.com'
        'From: Contoso Billing <billing@contoso.com>'
        'Reply-To: billing@contoso.com'
        'Subject: Invoice 1001'
        'Date: Mon, 26 Oct 2026 09:00:00 +0000'
        'Message-ID: <1001@contoso.com>'
    )
}

Describe 'Get-EmailHeaderSummary.ps1' {

    It 'parses without errors' {
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($script:Summary, [ref]$null, [ref]$errors) | Out-Null
        $errors | Should -BeNullOrEmpty
    }

    Context 'the fictional sample of the runbook' {
        BeforeAll { $script:Result = & $script:Summary -Path $script:Sample }

        It 'reads the authentication results from a header folded over four lines' {
            $script:Result.SPF | Should -Be 'softfail'
            $script:Result.DKIM | Should -Be 'none'
            $script:Result.DMARC | Should -Be 'none'
            $script:Result.CompAuth | Should -Be 'fail'
        }

        It 'lists the Received hops from the origin to the mailbox' {
            $script:Result.HopCount | Should -Be 3
            $script:Result.Hops[0].From | Should -Be 'mail.bulk-sender.example'
            $script:Result.Hops[0].By | Should -Be 'mx-in.contoso.com'
            $script:Result.Hops[2].By | Should -Be 'DB9PR01MB0002.example.prod.outlook.example'
            $script:Result.Hops[0].Date | Should -Be 'Mon, 26 Oct 2026 14:02:16 +0000'
        }

        It 'reads the subject, the date and the message ID' {
            $script:Result.Subject | Should -Be 'URGENT: your mailbox will be deleted in 24 hours'
            $script:Result.Date | Should -Be 'Mon, 26 Oct 2026 14:02:10 +0000'
            $script:Result.MessageId | Should -Be '<20261026140210.4471@bulk-sender.example>'
        }

        It 'flags the failed checks, the other domains and the fake display name' {
            $text = $script:Result.Findings -join "`n"
            $text | Should -Match 'SPF = softfail'
            $text | Should -Match 'DKIM = none'
            $text | Should -Match 'DMARC = none'
            $text | Should -Match 'compauth = fail'
            $text | Should -Match 'Reply-To domain \(mail-collect\.example\)'
            $text | Should -Match 'Return-Path domain \(bulk-sender\.example\)'
            $text | Should -Match 'display name shows it-support@contoso\.com but the real sender is it-support@contoso-helpdesk\.example'
        }

        It 'ignores the explanation written after the header block' {
            $script:Result.Findings -join "`n" | Should -Not -Match 'training sample'
        }
    }

    It 'finds no red flag in a message that passes every check' {
        $result = Invoke-Summary -Lines $script:CleanHeaders
        $result.Findings.Count | Should -Be 1
        $result.Findings[0] | Should -Match '^No red flag found'
        $result.CompAuth | Should -Be 'pass'
    }

    It 'does not flag a Reply-To in a subdomain of the From domain' {
        $lines = $script:CleanHeaders -replace '^Reply-To: .*$', 'Reply-To: replies@mail.contoso.com'
        $result = Invoke-Summary -Lines $lines
        $result.Findings -join "`n" | Should -Not -Match 'Reply-To domain'
    }

    It 'flags a Reply-To in another domain under the same country second level' {
        $lines = ($script:CleanHeaders -replace 'billing@contoso\.com', 'billing@contoso.co.uk') -replace '^Reply-To: .*$', 'Reply-To: billing@fabrikam.co.uk'
        $result = Invoke-Summary -Lines $lines
        $result.Findings -join "`n" | Should -Match 'Reply-To domain \(fabrikam\.co\.uk\) differs from the From domain \(contoso\.co\.uk\)'
    }

    It 'does not flag a subdomain under a country second level' {
        $lines = ($script:CleanHeaders -replace 'billing@contoso\.com', 'billing@contoso.co.uk') -replace '^Reply-To: .*$', 'Reply-To: replies@mail.contoso.co.uk'
        $result = Invoke-Summary -Lines $lines
        $result.Findings -join "`n" | Should -Not -Match 'Reply-To domain'
    }

    It 'accepts bestguesspass as a DMARC result' {
        $lines = $script:CleanHeaders -replace 'dmarc=pass', 'dmarc=bestguesspass'
        $result = Invoke-Summary -Lines $lines
        $result.DMARC | Should -Be 'bestguesspass'
        $result.Findings -join "`n" | Should -Not -Match 'DMARC ='
    }

    It 'reports headers without Authentication-Results' {
        $lines = $script:CleanHeaders | Where-Object { $_ -notmatch '^(Authentication-Results:| smtp\.mailfrom| action=)' }
        $result = Invoke-Summary -Lines $lines
        $result.SPF | Should -BeNullOrEmpty
        $result.Findings[0] | Should -Match '^No Authentication-Results header'
    }

    It 'uses the first Authentication-Results header, added by the receiving system' {
        $lines = @('Authentication-Results: spf=fail smtp.mailfrom=contoso.com', 'Authentication-Results: spf=pass smtp.mailfrom=contoso.com') + ($script:CleanHeaders | Select-Object -Skip 5)
        $result = Invoke-Summary -Lines $lines
        $result.SPF | Should -Be 'fail'
    }

    It 'skips empty lines before the headers and stops at the first empty line after them' {
        $lines = @('', '') + $script:CleanHeaders + @('', 'Authentication-Results: spf=fail', 'Body text')
        $result = Invoke-Summary -Lines $lines
        $result.SPF | Should -Be 'pass'
    }

    It 'accepts files from the pipeline' {
        $file = Join-Path -Path $TestDrive -ChildPath 'piped.txt'
        Set-Content -LiteralPath $file -Value $script:CleanHeaders
        $result = Get-Item -LiteralPath $file | & $script:Summary
        $result.Subject | Should -Be 'Invoice 1001'
    }

    It 'reports a missing file' {
        { & $script:Summary -Path (Join-Path -Path $TestDrive -ChildPath 'missing.txt') -ErrorAction Stop } | Should -Throw '*File not found*'
    }

    It 'reports a file with only a message body' {
        $file = Join-Path -Path $TestDrive -ChildPath 'body.txt'
        Set-Content -LiteralPath $file -Value @('Hello,', 'please find the invoice attached.')
        { & $script:Summary -Path $file -ErrorAction Stop } | Should -Throw '*No header found*'
    }
}
