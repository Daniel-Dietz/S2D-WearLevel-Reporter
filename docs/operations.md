# Operations Runbook

## Purpose

Use this runbook to execute the S2D-WearLevel-Reporter report safely in an enterprise Windows environment.

## Prerequisites

1. Run from Windows PowerShell 5.1 or PowerShell 7+ on Windows.
2. Confirm `FailoverClusters` and `Storage` modules are available.
3. Confirm the account can enumerate the target cluster, connect to online nodes with CIM, and read storage reliability counters.
4. Create a protected export directory if CSV output is required.

## Safe execution patterns

### Preferred automation mode

```powershell
.\Get-S2D-WearLevel-Reporter.ps1 -ClusterName 's2d-cluster01.contoso.com' -NonInteractive -ExportPath 'C:\Reports\s2d-wearlevel-report.csv' -Force -Confirm:$false
```

### Discovery mode

```powershell
.\Get-S2D-WearLevel-Reporter.ps1 -Domain 'contoso.com'
```

Discovery may prompt when multiple S2D clusters are found. Do not use prompt-based discovery in scheduled tasks.

### Dry run for export

```powershell
.\Get-S2D-WearLevel-Reporter.ps1 -ClusterName 's2d-cluster01.contoso.com' -ExportPath 'C:\Reports\s2d-wearlevel-report.csv' -WhatIf
```

## Exit codes

- `0`: completed without an unhandled exception.
- `1`: failed with an unhandled exception. Review the PowerShell error stream and any scheduler logs.

## Troubleshooting

| Symptom | Likely cause | Action |
| --- | --- | --- |
| Missing command error | Required Windows modules are unavailable | Run on a management host with `FailoverClusters` and `Storage`. |
| NonInteractive mode discovers multiple clusters | Cluster name was not supplied | Pass `-ClusterName`. |
| ExportPath already exists | Overwrite protection is working | Use a new path or pass `-Force`. |
| No wear values | Device/controller does not expose reliability counters | Validate with vendor/OEM tooling. |
| Node skipped | CIM or storage query failed for one node | Verify node health, WinRM/CIM connectivity, and permissions. |

## Data handling

CSV exports contain serial numbers and unique IDs. Store exports in access-controlled locations, apply retention policy, and avoid attaching reports to public tickets.

## Licensing

This project is source-available under the PolyForm Internal Use License 1.0.0. Internal use inside a company or organization for its own operations is allowed under the public license. Commercial exploitation, including resale, SaaS or hosted offerings, managed service usage, consulting/customer-facing delivery, embedding into commercial products, or using the software to provide paid services to third parties, requires a separate paid commercial license. See [`../LICENSE`](../LICENSE) and [`../COMMERCIAL-LICENSE.md`](../COMMERCIAL-LICENSE.md).

## Change control

The command does not change cluster, disk, or pool state. The only write operation is optional local CSV export, guarded by path validation, overwrite protection, and `ShouldProcess` support.
