BeforeAll {
    $modulePath = Join-Path -Path $PSScriptRoot -ChildPath '../src/S2D-WearLevel-Reporter/S2D-WearLevel-Reporter.psd1'
    Import-Module -Name $modulePath -Force
}

Describe 'S2D-WearLevel-Reporter module exports' {
    It 'exports the expected public commands' {
        $commands = Get-Command -Module 'S2D-WearLevel-Reporter' | Select-Object -ExpandProperty Name
        $commands | Should -Contain 'Invoke-S2DWearLevelReporter'
        $commands | Should -Contain 'Resolve-S2DWearInterpretation'
        $commands | Should -Contain 'Resolve-S2DWearStatus'
    }
}

Describe 'Resolve-S2DWearInterpretation' {
    It 'classifies a Samsung NVMe SSD as high-confidence percent used' {
        $disk = [PSCustomObject]@{
            Manufacturer    = 'Samsung'
            Model           = 'PM983'
            FirmwareVersion = 'EDA5702Q'
            FriendlyName    = 'Samsung PM983 NVMe'
            BusType         = 'NVMe'
        }
        $counter = [PSCustomObject]@{ Wear = 12 }

        $result = Resolve-S2DWearInterpretation -Disk $disk -ReliabilityCounter $counter

        $result.WearRule | Should -Be 'Samsung NVMe SSD'
        $result.WearUnit | Should -Be 'PercentUsed'
        $result.WearConfidence | Should -Be 'High'
    }

    It 'returns NotAvailable when no Wear counter is exposed' {
        $disk = [PSCustomObject]@{
            Manufacturer    = 'Unknown'
            Model           = 'Mystery'
            FirmwareVersion = '1.0'
            FriendlyName    = 'Unknown SSD'
            BusType         = 'SATA'
        }

        $result = Resolve-S2DWearInterpretation -Disk $disk -ReliabilityCounter $null

        $result.WearRule | Should -Be 'No Wear counter'
        $result.WearUnit | Should -Be 'NotAvailable'
        $result.WearConfidence | Should -Be 'None'
    }
}

Describe 'Resolve-S2DWearStatus' {
    It 'returns OK for low high-confidence percent used wear' {
        $metadata = [PSCustomObject]@{
            WearUnit         = 'PercentUsed'
            WearConfidence   = 'High'
            StatusThresholds = $null
        }

        Resolve-S2DWearStatus -Wear 10 -WearInterpretation $metadata | Should -Be 'OK'
    }

    It 'returns warning status at the default warning threshold' {
        $metadata = [PSCustomObject]@{
            WearUnit         = 'PercentUsed'
            WearConfidence   = 'High'
            StatusThresholds = $null
        }

        Resolve-S2DWearStatus -Wear 70 -WearInterpretation $metadata | Should -Be 'Warning'
    }

    It 'does not treat unknown or missing wear as healthy' {
        Resolve-S2DWearStatus -Wear $null -WearInterpretation $null | Should -Be 'Unknown / investigate firmware visibility'
        Resolve-S2DWearStatus -Wear 'not-a-number' -WearInterpretation $null | Should -Be 'Unknown / investigate firmware visibility'
    }

    It 'returns a vendor-specific threshold status when present' {
        $metadata = [PSCustomObject]@{
            WearUnit         = 'VendorNormalizedPercent'
            WearConfidence   = 'Medium'
            StatusThresholds = @(
                [PSCustomObject]@{ Minimum = 90; Status = 'Vendor replace' }
                [PSCustomObject]@{ Minimum = 0; Status = 'Vendor OK' }
            )
        }

        Resolve-S2DWearStatus -Wear 91 -WearInterpretation $metadata | Should -Be 'Vendor replace'
    }
}
