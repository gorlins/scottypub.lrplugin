return {
    LrSdkVersion = 5.0,
    LrToolkitIdentifier = 'com.adobe.lightroom.sdk.scottygee',

    LrPluginName = LOC "$$$/PluginInfo/Name=ScottyGee",

    -- These appear under File > Plug-in Extras.
    LrExportMenuItems = {
        {
            title = "Setup SmugMug Collections",
            file = "SetupSmugmugCollections.lua",
        },
        {
            title = "Detect Duplicates",
            file = "DetectDuplicates.lua",
        },
        {
            title = "Report Photo Meta",
            file = "ReportPhotoMetadata.lua",
        },
    },
}
