@{
    RootModule        = 'S2D-WearLevel-Reporter.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '9c48be23-a4a7-4e69-8ecb-0e596279e2f6'
    Author            = 'Daniel Dietz'
    CompanyName       = 'Daniel Dietz'
    Copyright         = 'Copyright (c) Daniel Dietz'
    Description       = 'Reports SSD wear-level and reliability counters for Storage Spaces Direct clusters.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @('Invoke-S2DWearLevelReporter', 'Resolve-S2DWearInterpretation', 'Resolve-S2DWearStatus')
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('StorageSpacesDirect', 'S2D', 'SSD', 'WearLevelReporter', 'Storage')
            LicenseUri = 'https://polyformproject.org/licenses/internal-use/1.0.0/'
            ProjectUri = ''
        }
    }
}
