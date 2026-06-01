#requires -Version 5.1
<#
.SYNOPSIS
    Script entry point for the S2D-WearLevel-Reporter module.
.DESCRIPTION
    Imports the repository-local S2D-WearLevel-Reporter module and invokes Invoke-S2DWearLevelReporter. The script returns
    exit code 0 on success and 1 on unhandled failures, making it suitable for scheduled tasks and automation.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [string]$Domain = $env:USERDNSDOMAIN,
    [ValidateNotNullOrEmpty()][string]$ClusterName,
    [ValidateNotNullOrEmpty()][string]$ExportPath,
    [switch]$Force,
    [switch]$IncludeSasSata,
    [switch]$Interactive,
    [switch]$NonInteractive,
    [ValidateRange(5, 3600)][int]$CimOperationTimeoutSec = 60
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

try {
    $modulePath = Join-Path -Path $PSScriptRoot -ChildPath 'src/S2D-WearLevel-Reporter/S2D-WearLevel-Reporter.psd1'
    Import-Module -Name $modulePath -Force -ErrorAction Stop

    $invokeParameters = @{
        Domain                 = $Domain
        Force                  = $Force
        IncludeSasSata          = $IncludeSasSata
        Interactive             = $Interactive
        NonInteractive          = $NonInteractive
        CimOperationTimeoutSec  = $CimOperationTimeoutSec
    }
    if ($PSBoundParameters.ContainsKey('Confirm')) { $invokeParameters.Confirm = $ConfirmPreference -ne 'None' }
    if ($PSBoundParameters.ContainsKey('WhatIf')) { $invokeParameters.WhatIf = $WhatIfPreference }
    if (-not [string]::IsNullOrWhiteSpace($ClusterName)) { $invokeParameters.ClusterName = $ClusterName }
    if (-not [string]::IsNullOrWhiteSpace($ExportPath)) { $invokeParameters.ExportPath = $ExportPath }

    Invoke-S2DWearLevelReporter @invokeParameters
    exit 0
}
catch {
    Write-Error -ErrorRecord $_
    exit 1
}
