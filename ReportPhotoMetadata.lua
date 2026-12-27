-- Show the dates, names and location Lightroom has for the selected photo.

local LrApplication = import 'LrApplication'
local LrDate = import 'LrDate'
local LrDialogs = import 'LrDialogs'
local LrPathUtils = import 'LrPathUtils'
local LrTasks = import 'LrTasks'

local Utils = require 'Utils'

local DATE_FIELDS = {'dateTimeOriginal', 'dateTimeDigitized', 'dateTime'}
local RAW_FIELDS = Utils.concat(DATE_FIELDS, {
    'dateTimeOriginalISO8601', 'dateTimeDigitizedISO8601', 'dateTimeISO8601',
    'gps', 'path', 'fileFormat',
})
local FORMATTED_FIELDS = Utils.concat(DATE_FIELDS, {
    'dateCreated', 'preservedFileName', 'folderName', 'fileType',
})

local function reportPhotoMetadata()
    local catalog = LrApplication.activeCatalog()
    local photo = catalog:getTargetPhoto()

    local raw = catalog:batchGetRawMetadata({photo}, RAW_FIELDS)[photo]
    local formatted = catalog:batchGetFormattedMetadata({photo}, FORMATTED_FIELDS)[photo]

    -- Raw dates are numbers, so convert them to something readable
    for _, field in ipairs(DATE_FIELDS) do
        if raw[field] ~= nil then
            raw[field] = '(parsed) ' .. LrDate.timeToW3CDate(raw[field])
        else
            raw[field] = 'missing'
        end
    end

    raw['parent_folder_name'] = LrPathUtils.leafName(LrPathUtils.parent(raw['path']))

    local presets = LrApplication.filenamePresets()
    formatted['preset_scotty'] = photo:getNameViaPreset(presets['ScottyG'], '', 0)
    formatted['preset_iso'] = photo:getNameViaPreset(presets['ISO8601'], '', 0)

    LrDialogs.message(
        'Photo Metadata',
        Utils.tableToString(raw) .. '\n\n' .. Utils.tableToString(formatted),
        'info'
    )
end

LrTasks.startAsyncTask(reportPhotoMetadata)
