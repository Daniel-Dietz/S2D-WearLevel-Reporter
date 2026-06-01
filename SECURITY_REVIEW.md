# Security Review

This review summarizes security-sensitive behavior in the current S2D-WearLevel-Reporter repository. A broader implementation review is available in [`docs/review-report.md`](docs/review-report.md).

## Security posture

- The tool is read-only against S2D infrastructure. It queries cluster, storage, physical disk, and reliability counter data.
- The only write operation is optional CSV export to a caller-provided local path.
- The tool does not accept credentials, passwords, tokens, or secrets as parameters.
- CSV output can contain sensitive internal inventory identifiers such as disk serial numbers and unique IDs.

## Findings and controls

| Severity | Area | Finding | Control implemented |
| --- | --- | --- | --- |
| Medium | Input validation | Domain discovery targets can cause unintended enterprise discovery if values are malformed. | DNS-style domain validation is performed before discovery when `-ClusterName` is not supplied. |
| Medium | File output | CSV export can overwrite reports or write to unexpected provider paths. | Export paths are resolved through PowerShell provider path handling, directories are rejected, missing parent directories fail, and existing files require `-Force`. |
| Medium | Automation safety | Prompt-based discovery can hang scheduled tasks. | `-NonInteractive` fails fast unless `-ClusterName` is supplied or discovery returns exactly one cluster. |
| Medium | Change control | Report export writes a local file. | `Invoke-S2DWearLevelReporter` supports `ShouldProcess`, enabling `-WhatIf` and `-Confirm` for CSV export. |
| Low | Data exposure | Disk serial numbers and unique IDs may be internal inventory data. | Documentation instructs operators to store exports in protected locations and apply retention controls. |
| Low | Privilege | Storage and cluster queries often run from privileged administration hosts. | Documentation recommends least-privilege read access and script/module signing for enterprise deployment. |
| Low | Logging | Operational messages could accidentally expose sensitive values if secrets were added later. | Current parameters contain no secrets; documentation prohibits logging tokens, passwords, credentials, or secrets. |

## Secure operation recommendations

1. Prefer `-ClusterName` and `-NonInteractive` in scheduled tasks.
2. Write CSV exports only to access-controlled directories.
3. Treat exported reports as internal inventory data.
4. Run with the least-privilege account that can query cluster and storage reliability information.
5. Sign scripts and modules before enterprise deployment.
6. Validate vendor/OEM wear semantics before using this report to trigger hardware replacement.

## Known residual risks

- Windows storage reliability counter semantics vary by hardware, firmware, and controller path.
- A compromised management host or PowerShell session can still access report data visible to the caller.
- The project is source-available under the PolyForm Internal Use License 1.0.0; commercial exploitation requires a separate paid commercial license.
