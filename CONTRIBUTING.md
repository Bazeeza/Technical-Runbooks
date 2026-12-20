# Contributing

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CONTRIBUTING.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CONTRIBUTING.md)

Thank you for helping keep these runbooks accurate. A runbook is followed by someone under pressure, so a wrong command costs real time: every correction counts.

## Report an error

Open an issue with the **[Report an error in a runbook](https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml)** form. It asks for the runbook, the step, what happened and, if possible, a link to the official documentation.

> [!WARNING]
> Never paste passwords, internal IP addresses, hostnames, user names or screenshots that show them. Replace them with placeholders such as `<SERVER>` or `192.0.2.10` (an address reserved for documentation, [RFC 5737](https://www.rfc-editor.org/rfc/rfc5737)).

## Propose a change

1. Fork the repository and create a branch, for example `fix/04-dns-step`.
2. Make **one change per pull request** (one runbook, or one fix across runbooks).
3. Check your change locally, then open the pull request and describe what you verified.

## Writing rules

| Rule | Why |
|---|---|
| Follow [TEMPLATE.md](TEMPLATE.md): header table, Objective, Prerequisites, Procedure, Verification, Troubleshooting, Rollback | A technician always finds the same section in the same place |
| Open the runbook with a *Key points* box, written last and only from the runbook itself | A reader in a hurry gets the method and the main warning in ten seconds, without a claim the procedure does not support |
| Every step gives the exact command, **why** it is run and the **expected result** | The reader can tell immediately whether the step worked |
| Write in English, in your own words | Copied text is not accepted as a runbook; see [archive/](archive/README.md) for how copied notes are handled |
| Check commands against official vendor documentation and list it in the **Reference** row | A source lets the next reader verify, and protects the runbook's credibility |
| Use only generic values (`<USERNAME>`, `contoso.local`, `192.0.2.0/24`) | Public documentation must never expose a real network |
| Warn before any destructive step and give a rollback | Data protection comes before speed |
| Diagrams in Mermaid, code blocks with a language (`powershell`, `bash`, `text`) | Diagrams stay editable and commands are highlighted |
| End each runbook with *Previous · Contents · Next* links, and each companion guide with a link back to its runbook; a new runbook also updates the *Next* link of the one before it | A reader who reaches the end of a page always knows where to go next |

## Scripts

PowerShell scripts must:

- run on **Windows PowerShell 5.1** (the default on Windows 11) as well as PowerShell 7;
- support `-WhatIf` when they change the system (`[CmdletBinding(SupportsShouldProcess)]`);
- be saved as ASCII, or UTF-8 **with BOM** if they contain accented characters (Windows PowerShell 5.1 reads a file without BOM as ANSI);
- pass PSScriptAnalyzer with the repository settings:

```powershell
Install-Module PSScriptAnalyzer -Scope CurrentUser
Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
```

## Automatic checks

Every pull request runs the same checks as the `main` branch:

| Workflow | What it checks |
|---|---|
| [Markdown](.github/workflows/markdown.yml) | markdownlint rules listed in [`.markdownlint-cli2.jsonc`](.markdownlint-cli2.jsonc), every relative link between files, and the language pairs of [`docs/STYLE.md`](docs/STYLE.md) with [`Test-ReadmePair.ps1`](scripts/Test-ReadmePair.ps1) |
| [PowerShell](.github/workflows/powershell.yml) | PSScriptAnalyzer (errors and warnings), parsing of every script by Windows PowerShell 5.1, and the Pester tests in [`scripts/tests/`](scripts/tests/) on PowerShell 7 and Windows PowerShell 5.1 |
| [External links](.github/workflows/external-links.yml) | Every Monday, and on demand: each external link still answers. Not run on pull requests, so a slow vendor site never blocks a fix |
| [Personal data](.github/workflows/personal-data.yml) | No e-mail address outside the public contact and the example domains, no mesh VPN address, and none of the optional private patterns of the `PRIVATE_PATTERNS` secret, in any tracked file. Use `contoso.com` or `example.com` addresses in examples |

To run the Markdown checks locally (Node.js required):

```bash
npx markdownlint-cli2 "**/*.md"
```

To check the language pairs and run the script tests locally (Pester 5 required):

```powershell
.\scripts\Test-ReadmePair.ps1 -Path . -RequireTwin
Install-Module Pester -MinimumVersion 5.5.0 -Scope CurrentUser -SkipPublisherCheck
Invoke-Pester -Path .\scripts\tests -Output Detailed
```

## Translations

Each runbook is written in English (`X.md`) and gets a French twin (`X.fr.md`). The [documentation style guide](docs/STYLE.md) gives the rules: the language buttons under the title, the same sections, links and commands in both versions, and code, commands and file names never translated. A change to one version is made to the other in the same pull request.

## Changelog

Notable changes are listed in [CHANGELOG.md](CHANGELOG.md). Add a line under **Unreleased** in your pull request.
