# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2026-06-01

### Added

- Module-based PowerShell project structure under `src/S2D-WearLevel-Reporter`.
- Compatibility script entry point with automation-friendly exit codes.
- `-NonInteractive` support for scheduled tasks and CI-friendly execution.
- `ShouldProcess` support for CSV export, enabling `-WhatIf` and `-Confirm`.
- Example configuration and run-from-config helper.
- Pester tests for security-sensitive wear interpretation and status logic.
- GitHub Actions workflow for Pester and PSScriptAnalyzer validation.
- README, operations runbook, review report, `.gitignore`, source-available internal-use license, and commercial licensing information.

### Changed

- Reusable script logic moved from standalone helper scripts into the `S2D-WearLevel-Reporter` module.
- Documentation expanded with prerequisites, safe execution patterns, troubleshooting, and known limitations.

### Security

- Documented sensitive nature of exported disk inventory identifiers.
- Preserved safe export path validation and overwrite protection.
