Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Human-editable lookup table. Add more specific entries above generic entries; first match wins.
$Script:S2DWearInterpretationLookup = @(
    [PSCustomObject]@{
        Name       = 'Toshiba KRM5XVUG3T84 firmware B710'
        PatternType = 'Composite'
        Pattern    = 'TOSHIBA.*KRM5XVUG3T84.*B710|KRM5XVUG3T84.*B710|KRM5XVUG3T84'
        BusType    = '*'
        WearUnit   = 'VendorNormalizedPercent'
        Confidence = 'Medium'
        Meaning    = 'Treat Wear as vendor-normalized endurance consumed for this Toshiba enterprise SSD. Because the public Windows counter does not expose the raw Toshiba firmware attribute, confirm replacement decisions with Toshiba/Kioxia or OEM tools.'
        StatusThresholds = @(
            [PSCustomObject]@{ Minimum = 100; Status = 'Rated endurance consumed' }
            [PSCustomObject]@{ Minimum = 95; Status = 'Replace soon / verify with Toshiba or OEM tooling' }
            [PSCustomObject]@{ Minimum = 85; Status = 'Critical / replacement planning' }
            [PSCustomObject]@{ Minimum = 70; Status = 'Warning' }
            [PSCustomObject]@{ Minimum = 0; Status = 'OK' }
        )
    }
    [PSCustomObject]@{ Name = 'Samsung NVMe SSD'; PatternType = 'VendorAndModel'; Pattern = 'Samsung|SAMSUNG'; BusType = 'NVMe'; WearUnit = 'PercentUsed'; Confidence = 'High'; Meaning = 'Endurance consumed. 0 means no reported wear. 100 means manufacturer-rated endurance consumed. NVMe values can exceed 100.' }
    [PSCustomObject]@{ Name = 'Intel or Solidigm NVMe SSD'; PatternType = 'VendorAndModel'; Pattern = 'Intel|INTEL|Solidigm|SOLIDIGM'; BusType = 'NVMe'; WearUnit = 'PercentUsed'; Confidence = 'High'; Meaning = 'Endurance consumed. 0 means no reported wear. 100 means manufacturer-rated endurance consumed. NVMe values can exceed 100.' }
    [PSCustomObject]@{ Name = 'Micron or Crucial NVMe SSD'; PatternType = 'VendorAndModel'; Pattern = 'Micron|MICRON|Crucial|CRUCIAL'; BusType = 'NVMe'; WearUnit = 'PercentUsed'; Confidence = 'High'; Meaning = 'Endurance consumed. 0 means no reported wear. 100 means manufacturer-rated endurance consumed. NVMe values can exceed 100.' }
    [PSCustomObject]@{ Name = 'Kioxia or Toshiba NVMe SSD'; PatternType = 'VendorAndModel'; Pattern = 'Kioxia|KIOXIA|Toshiba|TOSHIBA'; BusType = 'NVMe'; WearUnit = 'PercentUsed'; Confidence = 'High'; Meaning = 'Endurance consumed. 0 means no reported wear. 100 means manufacturer-rated endurance consumed. NVMe values can exceed 100.' }
    [PSCustomObject]@{ Name = 'Western Digital or SanDisk NVMe SSD'; PatternType = 'VendorAndModel'; Pattern = 'Western Digital|WDC|WD |SanDisk|SANDISK'; BusType = 'NVMe'; WearUnit = 'PercentUsed'; Confidence = 'High'; Meaning = 'Endurance consumed. 0 means no reported wear. 100 means manufacturer-rated endurance consumed. NVMe values can exceed 100.' }
    [PSCustomObject]@{ Name = 'Seagate or Nytro NVMe SSD'; PatternType = 'VendorAndModel'; Pattern = 'Seagate|SEAGATE|Nytro|NYTRO'; BusType = 'NVMe'; WearUnit = 'PercentUsed'; Confidence = 'High'; Meaning = 'Endurance consumed. 0 means no reported wear. 100 means manufacturer-rated endurance consumed. NVMe values can exceed 100.' }
    [PSCustomObject]@{ Name = 'OEM rebranded SSD'; PatternType = 'VendorAndModel'; Pattern = 'Dell|DELL|HPE|HP |Lenovo|LENOVO|Cisco|CISCO'; BusType = '*'; WearUnit = 'VendorNormalizedPercent'; Confidence = 'Medium'; Meaning = 'Treat as endurance consumed only after confirming the OEM or controller mapping.' }
    [PSCustomObject]@{ Name = 'Generic directly visible NVMe SSD'; PatternType = 'BusType'; Pattern = 'NVMe'; BusType = 'NVMe'; WearUnit = 'PercentUsed'; Confidence = 'Medium'; Meaning = 'Likely NVMe endurance consumed. 0 means no reported wear. 100 means manufacturer-rated endurance consumed. Values can exceed 100.' }
    [PSCustomObject]@{ Name = 'Generic SATA or SAS SSD'; PatternType = 'BusType'; Pattern = 'SATA|SAS'; BusType = '*'; WearUnit = 'VendorNormalizedPercent'; Confidence = 'Medium'; Meaning = 'Usually endurance consumed for SSDs, but SATA/SAS firmware and controller mappings vary.' }
)

function Get-S2DWearReporterPropertyValue {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$InputObject,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$PropertyName
    )

    if ($null -eq $InputObject) { return $null }
    $property = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Test-S2DDomainName {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Name)

    if ([string]::IsNullOrWhiteSpace($Name)) { return $false }
    return $Name -match '^(?=.{1,253}$)(?!-)(?:[A-Za-z0-9-]{1,63}\.)+[A-Za-z]{2,63}$'
}

function Resolve-S2DWearReporterExportFilePath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Path,
        [switch]$AllowOverwrite
    )

    if ([string]::IsNullOrWhiteSpace($Path)) { throw 'ExportPath cannot be empty or whitespace.' }

    $resolvedPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    if (Test-Path -LiteralPath $resolvedPath -PathType Container) {
        throw "ExportPath points to a directory. Provide a CSV file path: $resolvedPath"
    }

    $parentPath = Split-Path -Path $resolvedPath -Parent
    if (-not [string]::IsNullOrWhiteSpace($parentPath) -and -not (Test-Path -LiteralPath $parentPath -PathType Container)) {
        throw "ExportPath parent directory does not exist: $parentPath"
    }

    if ((Test-Path -LiteralPath $resolvedPath -PathType Leaf) -and -not $AllowOverwrite) {
        throw "ExportPath already exists. Use -Force to overwrite: $resolvedPath"
    }

    return $resolvedPath
}

function Test-S2DWearReporterDependency {
    [CmdletBinding()]
    param()

    $requiredCommands = @('Get-Cluster', 'Get-ClusterNode', 'New-CimSession', 'Remove-CimSession', 'Get-StoragePool', 'Get-PhysicalDisk', 'Get-StorageReliabilityCounter')
    $missingCommands = @($requiredCommands | Where-Object { -not (Get-Command -Name $_ -ErrorAction SilentlyContinue) })
    if ($missingCommands.Count -gt 0) {
        throw "Missing required PowerShell commands: $($missingCommands -join ', '). Run on Windows with FailoverClusters and Storage modules available."
    }
}

function Connect-S2DCimSession {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$ComputerName,
        [Parameter(Mandatory)][ValidateRange(5, 3600)][int]$OperationTimeoutSec
    )

    New-CimSession -ComputerName $ComputerName -OperationTimeoutSec $OperationTimeoutSec -ErrorAction Stop
}

function Get-DomainS2DCluster {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$DomainName,
        [Parameter(Mandatory)][ValidateRange(5, 3600)][int]$OperationTimeoutSec
    )

    $clusters = Get-Cluster -Domain $DomainName -ErrorAction Stop | Sort-Object Name
    foreach ($cluster in $clusters) {
        $cimSession = $null
        try {
            $nodes = @(Get-ClusterNode -Cluster $cluster.Name -ErrorAction Stop |
                Where-Object State -eq 'Up' |
                Sort-Object -Property Name |
                Select-Object -ExpandProperty Name)

            if ($nodes.Count -eq 0) {
                Write-Verbose "Skipping cluster '$($cluster.Name)': no online nodes found."
                continue
            }

            $firstNode = $nodes | Select-Object -First 1
            $cimSession = Connect-S2DCimSession -ComputerName $firstNode -OperationTimeoutSec $OperationTimeoutSec

            $storagePools = @(Get-StoragePool -CimSession $cimSession -ErrorAction Stop |
                Where-Object { $_.IsPrimordial -eq $false -and ($_.FriendlyName -like '*S2D*' -or $_.FriendlyName -like '*Cluster*' -or $_.HealthStatus) })
            $physicalDisks = @(Get-PhysicalDisk -CimSession $cimSession -ErrorAction Stop |
                Where-Object { $_.Usage -in @('Auto-Select', 'Journal', 'Retired', 'Hot Spare') -and $_.CanPool -eq $false })

            if ($storagePools.Count -gt 0 -and $physicalDisks.Count -gt 0) {
                [PSCustomObject]@{
                    Name         = $cluster.Name
                    Domain       = $DomainName
                    OnlineNode   = $firstNode
                    OnlineNodes  = $nodes
                    StoragePools = ($storagePools.FriendlyName -join ', ')
                    LikelyS2D    = $true
                }
            }
        }
        catch {
            Write-Verbose "Skipping cluster '$($cluster.Name)': unable to verify S2D storage. $($_.Exception.Message)"
        }
        finally {
            if ($null -ne $cimSession) { Remove-CimSession -CimSession $cimSession -ErrorAction SilentlyContinue }
        }
    }
}

function Select-S2DClusterInteractive {
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][object[]]$Clusters)

    if ($Clusters.Count -eq 1) {
        Write-Information "Only one S2D cluster found: $($Clusters[0].Name)" -InformationAction Continue
        return $Clusters[0].Name
    }

    Write-Information '' -InformationAction Continue
    Write-Information 'Available S2D clusters:' -InformationAction Continue
    Write-Information '' -InformationAction Continue
    for ($i = 0; $i -lt $Clusters.Count; $i++) {
        Write-Information ('{0,3}) {1}' -f ($i + 1), $Clusters[$i].Name) -InformationAction Continue
    }
    Write-Information '' -InformationAction Continue

    while ($true) {
        $selection = Read-Host 'Select cluster number'
        $index = 0
        if ([int]::TryParse($selection, [ref]$index) -and $index -ge 1 -and $index -le $Clusters.Count) {
            return $Clusters[$index - 1].Name
        }
        Write-Warning "Invalid selection. Enter a number between 1 and $($Clusters.Count)."
    }
}

function Select-S2DServerInteractive {
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][object[]]$Clusters)

    $servers = @(
        foreach ($cluster in $Clusters) {
            foreach ($node in @($cluster.OnlineNodes)) {
                [PSCustomObject]@{ Server = $node; Cluster = $cluster.Name }
            }
        }
    ) | Sort-Object -Property Server, Cluster -Unique

    if ($servers.Count -eq 0) { throw 'No online S2D cluster servers were found for interactive selection.' }
    if ($servers.Count -eq 1) {
        Write-Information "Only one S2D server found: $($servers[0].Server) in cluster $($servers[0].Cluster)" -InformationAction Continue
        return $servers[0].Cluster
    }

    Write-Information '' -InformationAction Continue
    Write-Information 'Available S2D servers:' -InformationAction Continue
    Write-Information '' -InformationAction Continue
    for ($i = 0; $i -lt $servers.Count; $i++) {
        Write-Information ('{0,3}) {1}  [{2}]' -f ($i + 1), $servers[$i].Server, $servers[$i].Cluster) -InformationAction Continue
    }
    Write-Information '' -InformationAction Continue

    while ($true) {
        $selection = Read-Host 'Select server number'
        $index = 0
        if ([int]::TryParse($selection, [ref]$index) -and $index -ge 1 -and $index -le $servers.Count) {
            $selectedServer = $servers[$index - 1]
            Write-Information "Selected server: $($selectedServer.Server)" -InformationAction Continue
            return $selectedServer.Cluster
        }
        Write-Warning "Invalid selection. Enter a number between 1 and $($servers.Count)."
    }
}

function Resolve-S2DWearStatus {
<#
.SYNOPSIS
    Converts a StorageReliabilityCounter Wear value into an operator-facing status.
.DESCRIPTION
    Uses the wear interpretation metadata returned by Resolve-S2DWearInterpretation. Unknown or non-numeric
    wear values intentionally return an investigation status instead of assuming the disk is healthy.
.PARAMETER Wear
    Wear value from Get-StorageReliabilityCounter.
.PARAMETER WearInterpretation
    Metadata object returned by Resolve-S2DWearInterpretation.
.EXAMPLE
    Resolve-S2DWearStatus -Wear 72 -WearInterpretation $metadata
#>
    [CmdletBinding()]
    param(
        [AllowNull()][object]$Wear,
        [AllowNull()][object]$WearInterpretation
    )

    if ($null -eq $Wear -or [string]::IsNullOrWhiteSpace([string]$Wear)) { return 'Unknown / investigate firmware visibility' }

    $wearValue = 0.0
    if (-not [double]::TryParse([string]$Wear, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$wearValue)) {
        return 'Unknown / investigate firmware visibility'
    }

    $wearUnit = Get-S2DWearReporterPropertyValue -InputObject $WearInterpretation -PropertyName 'WearUnit'
    $wearConfidence = Get-S2DWearReporterPropertyValue -InputObject $WearInterpretation -PropertyName 'WearConfidence'
    $statusThresholds = Get-S2DWearReporterPropertyValue -InputObject $WearInterpretation -PropertyName 'StatusThresholds'

    if ($wearUnit -eq 'NotAvailable' -or $wearConfidence -eq 'None') { return 'Unknown / investigate firmware visibility' }
    if ($wearUnit -eq 'UnknownNormalizedWearValue' -or $wearConfidence -eq 'Low') { return 'Unknown / verify vendor wear mapping' }

    if ($null -eq $statusThresholds) {
        $statusThresholds = @(
            [PSCustomObject]@{ Minimum = 100; Status = 'Rated endurance consumed' }
            [PSCustomObject]@{ Minimum = 95; Status = 'Replace soon' }
            [PSCustomObject]@{ Minimum = 85; Status = 'Critical / replacement planning' }
            [PSCustomObject]@{ Minimum = 70; Status = 'Warning' }
            [PSCustomObject]@{ Minimum = 0; Status = 'OK' }
        )
    }

    foreach ($threshold in @($statusThresholds | Sort-Object -Property Minimum -Descending)) {
        $minimum = Get-S2DWearReporterPropertyValue -InputObject $threshold -PropertyName 'Minimum'
        $status = Get-S2DWearReporterPropertyValue -InputObject $threshold -PropertyName 'Status'
        if ($null -eq $minimum -or [string]::IsNullOrWhiteSpace([string]$status)) { continue }

        $minimumValue = 0.0
        if (-not [double]::TryParse([string]$minimum, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$minimumValue)) { continue }
        if ($wearValue -ge $minimumValue) { return [string]$status }
    }

    return 'Unknown / verify vendor wear mapping'
}

function Resolve-S2DWearInterpretation {
<#
.SYNOPSIS
    Classifies the meaning of an SSD wear counter for S2D reporting.
.DESCRIPTION
    Inspects disk vendor, model, firmware, friendly name, bus type, and reliability counter data to explain how the
    Windows Wear value should be interpreted. The function does not query remote systems.
.PARAMETER Disk
    Physical disk-like object with Manufacturer, Model, FirmwareVersion, FriendlyName, and BusType properties.
.PARAMETER ReliabilityCounter
    Optional reliability counter-like object with a Wear property.
.EXAMPLE
    Resolve-S2DWearInterpretation -Disk $disk -ReliabilityCounter $counter
#>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateNotNull()][object]$Disk,
        [AllowNull()][object]$ReliabilityCounter
    )

    $manufacturer = [string](Get-S2DWearReporterPropertyValue -InputObject $Disk -PropertyName 'Manufacturer')
    $model = [string](Get-S2DWearReporterPropertyValue -InputObject $Disk -PropertyName 'Model')
    $firmwareVersion = [string](Get-S2DWearReporterPropertyValue -InputObject $Disk -PropertyName 'FirmwareVersion')
    $friendlyName = [string](Get-S2DWearReporterPropertyValue -InputObject $Disk -PropertyName 'FriendlyName')
    $busType = [string](Get-S2DWearReporterPropertyValue -InputObject $Disk -PropertyName 'BusType')
    $wear = Get-S2DWearReporterPropertyValue -InputObject $ReliabilityCounter -PropertyName 'Wear'

    if ($null -eq $wear) {
        return [PSCustomObject]@{
            Manufacturer = if ([string]::IsNullOrWhiteSpace($manufacturer)) { $null } else { $manufacturer }
            Model = if ([string]::IsNullOrWhiteSpace($model)) { $null } else { $model }
            FirmwareVersion = if ([string]::IsNullOrWhiteSpace($firmwareVersion)) { $null } else { $firmwareVersion }
            WearRule = 'No Wear counter'
            WearUnit = 'NotAvailable'
            WearConfidence = 'None'
            WearMeaning = 'No Wear value was exposed by the device, firmware, controller, or Windows storage stack.'
            StatusThresholds = $null
        }
    }

    foreach ($rule in $Script:S2DWearInterpretationLookup) {
        if ($rule.BusType -ne '*' -and $busType -ne $rule.BusType) { continue }
        $matchText = switch ($rule.PatternType) {
            'Vendor' { "$manufacturer $friendlyName" }
            'Model' { "$model $friendlyName" }
            'Firmware' { $firmwareVersion }
            'VendorAndModel' { "$manufacturer $model $friendlyName" }
            'BusType' { $busType }
            'Composite' { "$manufacturer $model $friendlyName $firmwareVersion $busType" }
            default { "$manufacturer $model $friendlyName $firmwareVersion $busType" }
        }

        if ($matchText -match $rule.Pattern) {
            return [PSCustomObject]@{
                Manufacturer = if ([string]::IsNullOrWhiteSpace($manufacturer)) { $null } else { $manufacturer }
                Model = if ([string]::IsNullOrWhiteSpace($model)) { $null } else { $model }
                FirmwareVersion = if ([string]::IsNullOrWhiteSpace($firmwareVersion)) { $null } else { $firmwareVersion }
                WearRule = $rule.Name
                WearUnit = $rule.WearUnit
                WearConfidence = $rule.Confidence
                WearMeaning = $rule.Meaning
                StatusThresholds = Get-S2DWearReporterPropertyValue -InputObject $rule -PropertyName 'StatusThresholds'
            }
        }
    }

    [PSCustomObject]@{
        Manufacturer = if ([string]::IsNullOrWhiteSpace($manufacturer)) { $null } else { $manufacturer }
        Model = if ([string]::IsNullOrWhiteSpace($model)) { $null } else { $model }
        FirmwareVersion = if ([string]::IsNullOrWhiteSpace($firmwareVersion)) { $null } else { $firmwareVersion }
        WearRule = 'Fallback unknown source'
        WearUnit = 'UnknownNormalizedWearValue'
        WearConfidence = 'Low'
        WearMeaning = 'Windows returned a Wear value, but the underlying firmware source could not be classified.'
        StatusThresholds = $null
    }
}

function Get-S2DWearLevelReporter {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$TargetClusterName,
        [switch]$IncludeSasSata,
        [Parameter(Mandatory)][ValidateRange(5, 3600)][int]$OperationTimeoutSec
    )

    $nodes = @(Get-ClusterNode -Cluster $TargetClusterName -ErrorAction Stop |
        Where-Object { $_.State -eq 'Up' } |
        Sort-Object -Property Name |
        Select-Object -ExpandProperty Name)

    if ($nodes.Count -eq 0) {
        Write-Warning "No online nodes were found in cluster '$TargetClusterName'."
        return
    }

    foreach ($node in $nodes) {
        $cimSession = $null
        try {
            Write-Verbose "Opening CIM session to node '$node'."
            $cimSession = Connect-S2DCimSession -ComputerName $node -OperationTimeoutSec $OperationTimeoutSec
            $physicalDisks = @(Get-PhysicalDisk -CimSession $cimSession -ErrorAction Stop |
                Where-Object { $_.MediaType -eq 'SSD' -or $_.BusType -eq 'NVMe' -or ($IncludeSasSata -and $_.BusType -in @('SATA', 'SAS')) })

            foreach ($disk in $physicalDisks) {
                $diskFriendlyName = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'FriendlyName'
                $reliability = $null
                try {
                    $reliability = $disk | Get-StorageReliabilityCounter -CimSession $cimSession -ErrorAction Stop
                }
                catch {
                    Write-Verbose "No reliability counter available for disk '$diskFriendlyName' on node '$node'. $($_.Exception.Message)"
                }

                $wearInterpretation = Resolve-S2DWearInterpretation -Disk $disk -ReliabilityCounter $reliability
                $wearValue = Get-S2DWearReporterPropertyValue -InputObject $reliability -PropertyName 'Wear'
                $diskSize = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'Size'
                [PSCustomObject]@{
                    Cluster            = $TargetClusterName
                    Node               = $node
                    FriendlyName       = $diskFriendlyName
                    SerialNumber       = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'SerialNumber'
                    UniqueId           = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'UniqueId'
                    Manufacturer       = $wearInterpretation.Manufacturer
                    Model              = $wearInterpretation.Model
                    FirmwareVersion    = $wearInterpretation.FirmwareVersion
                    MediaType          = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'MediaType'
                    BusType            = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'BusType'
                    HealthStatus       = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'HealthStatus'
                    OperationalStatus  = ((Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'OperationalStatus') -join ', ')
                    Usage              = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'Usage'
                    CanPool            = Get-S2DWearReporterPropertyValue -InputObject $disk -PropertyName 'CanPool'
                    SizeGB             = if ($null -ne $diskSize) { [math]::Round($diskSize / 1GB, 2) } else { $null }
                    Wear               = $wearValue
                    WearStatus         = Resolve-S2DWearStatus -Wear $wearValue -WearInterpretation $wearInterpretation
                    WearRule           = $wearInterpretation.WearRule
                    WearUnit           = $wearInterpretation.WearUnit
                    WearConfidence     = $wearInterpretation.WearConfidence
                    WearMeaning        = $wearInterpretation.WearMeaning
                    TemperatureCelsius = Get-S2DWearReporterPropertyValue -InputObject $reliability -PropertyName 'Temperature'
                    PowerOnHours       = Get-S2DWearReporterPropertyValue -InputObject $reliability -PropertyName 'PowerOnHours'
                    ReadErrorsTotal    = Get-S2DWearReporterPropertyValue -InputObject $reliability -PropertyName 'ReadErrorsTotal'
                    WriteErrorsTotal   = Get-S2DWearReporterPropertyValue -InputObject $reliability -PropertyName 'WriteErrorsTotal'
                }
            }
        }
        catch {
            Write-Warning "Skipping node '$node': $($_.Exception.Message)"
        }
        finally {
            if ($null -ne $cimSession) { Remove-CimSession -CimSession $cimSession -ErrorAction SilentlyContinue }
        }
    }
}

function Invoke-S2DWearLevelReporter {
<#
.SYNOPSIS
    Reports SSD wear-level and reliability information for Storage Spaces Direct cluster disks.
.DESCRIPTION
    Discovers or accepts a target Storage Spaces Direct cluster, queries online cluster nodes through CIM sessions,
    collects SSD/NVMe/SAS/SATA physical disk information, and enriches output with storage reliability counters.
    The command is read-only except for optional CSV export.
.PARAMETER CimOperationTimeoutSec
    Per-operation timeout, in seconds, applied to CIM sessions opened against cluster nodes.
.PARAMETER Domain
    DNS domain name used for automatic cluster discovery when ClusterName is not supplied.
.PARAMETER ClusterName
    Name of the S2D cluster to query. When omitted, the command discovers S2D-enabled clusters in the domain.
.PARAMETER ExportPath
    Optional CSV output path. The path must point to a file, not a directory, and the parent directory must exist.
.PARAMETER Force
    Allows an existing CSV file at ExportPath to be overwritten.
.PARAMETER IncludeSasSata
    Includes SAS and SATA disks even when MediaType is not SSD.
.PARAMETER Interactive
    Shows discovered S2D cluster nodes as selectable domain servers instead of cluster names.
.PARAMETER NonInteractive
    Disables prompts. Use with ClusterName or a domain that discovers exactly one S2D cluster.
.EXAMPLE
    Invoke-S2DWearLevelReporter -ClusterName 's2d-cluster01'
.EXAMPLE
    Invoke-S2DWearLevelReporter -ClusterName 's2d-cluster01' -ExportPath 'C:\Reports\s2d-wearlevel-report.csv' -Force -Confirm:$false
.EXAMPLE
    Invoke-S2DWearLevelReporter -Domain 'contoso.com' -NonInteractive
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

    Test-S2DWearReporterDependency

    if (-not [string]::IsNullOrWhiteSpace($ClusterName)) { $ClusterName = $ClusterName.Trim() }
    $requiresDomainDiscovery = [string]::IsNullOrWhiteSpace($ClusterName)
    if ($requiresDomainDiscovery -and -not (Test-S2DDomainName -Name $Domain)) {
        throw "Invalid or empty domain name. Use -Domain '<domain.tld>' when ClusterName is not supplied."
    }

    $resolvedExportPath = $null
    if (-not [string]::IsNullOrWhiteSpace($ExportPath)) {
        $resolvedExportPath = Resolve-S2DWearReporterExportFilePath -Path $ExportPath -AllowOverwrite:$Force
    }

    if ($requiresDomainDiscovery) {
        Write-Information "Searching for S2D clusters in domain '$Domain'..." -InformationAction Continue
        $clusters = @(Get-DomainS2DCluster -DomainName $Domain -OperationTimeoutSec $CimOperationTimeoutSec)
        if ($clusters.Count -eq 0) { throw "No Storage Spaces Direct clusters were found in domain '$Domain'." }

        if ($NonInteractive) {
            if ($clusters.Count -ne 1) {
                throw "NonInteractive mode discovered $($clusters.Count) clusters. Specify -ClusterName to avoid prompts."
            }
            $ClusterName = $clusters[0].Name
        }
        elseif ($Interactive) {
            $ClusterName = Select-S2DServerInteractive -Clusters $clusters
        }
        else {
            $ClusterName = Select-S2DClusterInteractive -Clusters $clusters
        }
    }

    Write-Information '' -InformationAction Continue
    Write-Information "Selected cluster: $ClusterName" -InformationAction Continue
    Write-Information '' -InformationAction Continue

    $results = @(Get-S2DWearLevelReporter -TargetClusterName $ClusterName -IncludeSasSata:$IncludeSasSata -OperationTimeoutSec $CimOperationTimeoutSec)
    if ($results.Count -eq 0) {
        if ($IncludeSasSata) { Write-Warning 'No SSD/NVMe/SAS/SATA physical disks were found or queried successfully.' }
        else { Write-Warning 'No SSD or NVMe physical disks were found or queried successfully. Use -IncludeSasSata only if SAS/SATA SSDs are misreported by the storage stack.' }
        return
    }

    $sortedResults = $results | Sort-Object -Property Node, FriendlyName, SerialNumber
    Write-Information 'SSD wear and reliability counters:' -InformationAction Continue
    $sortedResults |
        Select-Object Cluster, Node, FriendlyName, SerialNumber, @{
            Name = 'Wear'
            Expression = { if ($null -ne $_.Wear -and $_.WearUnit -like '*Percent*') { '{0}%' -f $_.Wear } else { $_.Wear } }
        }, WearStatus, WearUnit, WearConfidence, TemperatureCelsius, PowerOnHours, ReadErrorsTotal, WriteErrorsTotal |
        Format-List | Out-Host

    if ($resolvedExportPath) {
        if ($PSCmdlet.ShouldProcess($resolvedExportPath, 'Export S2D-WearLevel-Reporter CSV')) {
            $sortedResults | Export-Csv -LiteralPath $resolvedExportPath -NoTypeInformation -Encoding UTF8 -Force:$Force
            Write-Information '' -InformationAction Continue
            Write-Information "Exported results to: $resolvedExportPath" -InformationAction Continue
        }
    }

    return $sortedResults
}

Export-ModuleMember -Function Invoke-S2DWearLevelReporter, Resolve-S2DWearInterpretation, Resolve-S2DWearStatus
