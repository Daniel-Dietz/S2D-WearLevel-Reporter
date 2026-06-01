#requires -Version 5.1
<#
.SYNOPSIS
    Compatibility helper for loading SSD wear interpretation functions from the module.
.DESCRIPTION
    This file is retained for users who dot-sourced the original helper script. New automation should import
    src/S2D-WearLevel-Reporter/S2D-WearLevel-Reporter.psd1 and call Resolve-S2DWearInterpretation directly.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$modulePath = Join-Path -Path $PSScriptRoot -ChildPath 'src/S2D-WearLevel-Reporter/S2D-WearLevel-Reporter.psd1'
Import-Module -Name $modulePath -Force -ErrorAction Stop
