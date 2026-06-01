# S2D-WearLevel-Reporter

Production-oriented PowerShell tooling for reporting SSD wear-level and reliability counters from Microsoft Storage Spaces Direct (S2D) clusters.

The project provides the renamed script entry point (`Get-S2D-WearLevel-Reporter.ps1`) and keeps reusable logic in the renamed module under `src/S2D-WearLevel-Reporter`.

## Features

- Discovers S2D clusters in a domain or targets a known cluster directly.
- Queries online cluster nodes through CIM sessions with a configurable per-operation timeout.
- Reports physical disk identity, health, wear, temperature, power-on hours, and error counters when exposed by Windows.
- Classifies SSD wear values with vendor/model/bus-type interpretation metadata.
- Defaults to SSD and NVMe media; `-IncludeSasSata` is explicit because some SAS/SATA devices may be HDDs or controller-translated media.
- Supports non-interactive automation with `-ClusterName` and `-NonInteractive`.
- Validates export paths and requires `-Force` before overwriting CSV output.
- Supports `-WhatIf` / `-Confirm` for CSV export.

## Repository layout

```text
.
├── .github/workflows/ci.yml
├── docs/
│   ├── operations.md
│   └── review-report.md
├── examples/
│   ├── config.example.psd1
│   └── run-from-config.ps1
├── src/S2D-WearLevel-Reporter/
│   ├── S2D-WearLevel-Reporter.psd1
│   └── S2D-WearLevel-Reporter.psm1
├── tests/
│   └── S2D-WearLevel-Reporter.Tests.ps1
├── CHANGELOG.md
├── LICENSE
├── COMMERCIAL-LICENSE.md
├── README.md
├── SECURITY_REVIEW.md
├── Get-S2D-WearLevel-Reporter.ps1
└── Resolve-S2D-WearInterpretation.ps1
```

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+ on Windows.
- `FailoverClusters` and `Storage` modules available on the execution host.
- Permissions to enumerate clusters, query cluster nodes, create CIM sessions, and read physical disk reliability counters.
- Network access to S2D cluster nodes over the configured CIM/WinRM path.

## Quick start

Run against a known cluster without discovery prompts:

```powershell
.\Get-S2D-WearLevel-Reporter.ps1 -ClusterName 's2d-cluster01.contoso.com' -NonInteractive
```

Export to CSV:

```powershell
.\Get-S2D-WearLevel-Reporter.ps1 `
  -ClusterName 's2d-cluster01.contoso.com' `
  -ExportPath 'C:\Reports\s2d-wearlevel-report.csv' `
  -Force `
  -NonInteractive `
  -Confirm:$false
```

Preview CSV export without writing the file:

```powershell
.\Get-S2D-WearLevel-Reporter.ps1 -ClusterName 's2d-cluster01.contoso.com' -ExportPath 'C:\Reports\s2d-wearlevel-report.csv' -WhatIf
```

Use an example configuration file:

```powershell
Copy-Item .\examples\config.example.psd1 .\local.config.psd1
# Edit local.config.psd1 with environment-specific values.
.\examples\run-from-config.ps1 -ConfigPath .\local.config.psd1
```

## Module usage

```powershell
Import-Module .\src\S2D-WearLevel-Reporter\S2D-WearLevel-Reporter.psd1
Invoke-S2DWearLevelReporter -ClusterName 's2d-cluster01.contoso.com' -NonInteractive
```

Public functions:

- `Invoke-S2DWearLevelReporter`
- `Resolve-S2DWearInterpretation`
- `Resolve-S2DWearStatus`

## Security notes

- The tool is read-only except for optional local CSV export.
- CSV exports include disk serial numbers and unique IDs. Treat exports as internal inventory data and write them to protected locations.
- The tool does not accept or log passwords, tokens, or credentials.
- Domain discovery validates DNS-style domain names before calling cluster discovery.
- Use least-privilege service accounts that can read cluster and storage data; do not run as domain administrator unless required by local policy.
- For enterprise deployment, sign scripts/modules and enforce an execution policy compatible with your organization.

## Testing and linting

Install development dependencies if needed:

```powershell
Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck
Install-Module PSScriptAnalyzer -Scope CurrentUser -Force
```

Run tests:

```powershell
Invoke-Pester -Path .\tests -CI
```

Run linting:

```powershell
Invoke-ScriptAnalyzer -Path . -Recurse -Severity Error,Warning
```

## Documentation

- Operational runbook: [`docs/operations.md`](docs/operations.md)
- Review report: [`docs/review-report.md`](docs/review-report.md)
- Historical security review: [`SECURITY_REVIEW.md`](SECURITY_REVIEW.md)

## License

This project is source-available under the PolyForm Internal Use License 1.0.0.

You may use, copy, modify, and run this software for personal, educational,
evaluation, testing, and internal business purposes, including use inside a
company or organization for its own internal operations.

Commercial exploitation requires a separate paid commercial license.

Commercial exploitation includes resale, sublicensing, SaaS or hosted
offerings, managed service usage, consulting/customer-facing delivery,
embedding into commercial products, or using the software to provide paid
services to third parties.

See [LICENSE](./LICENSE) for the public license terms and
[COMMERCIAL-LICENSE.md](./COMMERCIAL-LICENSE.md) for commercial licensing
information.

## Known limitations

- Some devices, HBAs, RAID controllers, and firmware versions do not expose `Wear`, temperature, or error counters through `Get-StorageReliabilityCounter`.
- Wear semantics vary by vendor and controller path. Confirm replacement thresholds with vendor/OEM tooling before taking destructive maintenance actions.
- Remote CIM calls are intentionally sequential for broad Windows PowerShell compatibility and predictable observability.
