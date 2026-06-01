#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })][string]$ConfigPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$config = Import-PowerShellDataFile -LiteralPath $ConfigPath
$repoRoot = Split-Path -Path $PSScriptRoot -Parent
$scriptPath = Join-Path -Path $repoRoot -ChildPath 'Get-S2D-WearLevel-Reporter.ps1'
& $scriptPath @config -WhatIf:$WhatIfPreference
