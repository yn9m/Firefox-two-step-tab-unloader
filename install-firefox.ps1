#Requires -Version 5.1
[CmdletBinding()]
param([string]$BrowserDir)

& (Join-Path $PSScriptRoot 'installer\install.ps1') -Browser firefox @PSBoundParameters
