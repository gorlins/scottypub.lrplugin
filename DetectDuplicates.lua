-- Find photos under "Originals" that were taken at the same moment, add them to
-- a new collection in the "Duplicates" set, and color label the copies.
--
-- The copy to keep ends up with no label. The other labels say why a copy lost:
--   yellow  smaller than the largest copy
--   blue    no GPS, and another copy has it
--   purple  not HEIC, and another copy is
--   red     not in the folder for its date, and another copy is
--   green   not named by the ScottyG preset, or identical to the one kept

local LrApplication = import 'LrApplication'
local LrDate = import 'LrDate'
local LrPathUtils = import 'LrPathUtils'
local LrProgressScope = import 'LrProgressScope'
local LrTasks = import 'LrTasks'

local Utils = require 'Utils'

local ORIGINALS_FOLDER = 'Originals'
local COLLECTION_SET_NAME = 'Duplicates'

-- A group this large likely means the date is wrong, not that they are copies
local MAX_GROUP_SIZE = 9

local RAW_FIELDS = {
    'gps', 'pickStatus', 'path', 'fileFormat', 'dimensions', 'isVirtualCopy',
    'isVideo', 'dateTimeDigitized', 'dateTimeDigitizedISO8601',
}
local FORMATTED_FIELDS = {'dateCreated', 'folderName'}

local function isEstimatedTime(time)
    if time == nil then
        return true
    end
    local _, _, _, _, minute, second = LrDate.timestampToComponents(time)
    -- if minute and second are 0, assume it was entered by hand
    return minute == 0 and second == 0
end

local function isBlank(s)
    return s == nil or s == ''
end

-- If the predicate is true for any of the photos, label the others with color
-- and return only those that match. If it is true for none, return them all.
local function labelLosers(predicate, photos, color)
    local winners = Utils.filter(predicate, photos)
    if #winners == 0 then
        return photos
    end
    for _, photo in ipairs(photos) do
        if not predicate(photo) then
            photo:setRawMetadata('colorNameForLabel', color)
        end
    end
    return winners
end

local function detectDuplicates(context)
    local catalog = LrApplication.activeCatalog()
    local presets = LrApplication.filenamePresets()
    local isoPreset = presets['ISO8601']
    local scottyPreset = presets['ScottyG']

    local originals = Utils.byName(catalog:getFolders())[ORIGINALS_FOLDER]
    local photos = originals:getPhotos(true)

    local collectionSet = catalog:createCollectionSet(COLLECTION_SET_NAME, nil, true)
    local collection = catalog:createCollection(LrDate.timeToW3CDate(LrDate.currentTime()), collectionSet)

    local progress = LrProgressScope({title = "Detecting Duplicates"})
    local indexProgress = LrProgressScope({
        caption = "Creating index", title = "creating index", parent = progress, parentEndRange = 0.5,
    })
    progress:attachToFunctionContext(context)
    progress:setCancelable(true)
    indexProgress:setCancelable(true)

    local rawMetadata = catalog:batchGetRawMetadata(photos, RAW_FIELDS)
    local formattedMetadata = catalog:batchGetFormattedMetadata(photos, FORMATTED_FIELDS)

    local function pixelCount(photo)
        local d = rawMetadata[photo]['dimensions']
        return d['width'] * d['height']
    end

    local function hasGps(photo)
        local gps = rawMetadata[photo]['gps']
        return gps ~= nil and gps['latitude'] ~= nil
    end

    local function isHeic(photo)
        return rawMetadata[photo]['fileFormat'] == 'HEIC'
    end

    local function hasExpectedName(photo)
        local fileName = LrPathUtils.leafName(rawMetadata[photo]['path'])
        return LrPathUtils.removeExtension(fileName) == photo:getNameViaPreset(scottyPreset, '', 0)
    end

    -- Text identifying the moment a photo was taken
    local function timeKey(photo)
        -- dateCreated comes first because it sometimes has milliseconds
        local created = formattedMetadata[photo]['dateCreated']
        if not isBlank(created) then
            return created
        end
        -- Movies etc. Use ISO because the raw values may be unstable
        local digitized = rawMetadata[photo]['dateTimeDigitizedISO8601']
        if not isBlank(digitized) then
            return digitized
        end
        -- Not in the metadata, but Lightroom may still know it
        return photo:getNameViaPreset(isoPreset, '', 0)
    end

    -- Step 1: group the photos by the time they were taken
    local groups = {}
    local groupCount = 0
    for i, photo in ipairs(photos) do
        if indexProgress:isCanceled() then
            break
        end
        indexProgress:setPortionComplete(i - 1, #photos)
        progress:setCaption("Deduping " .. tostring(i) .. " of " .. tostring(#photos))

        local meta = rawMetadata[photo]
        -- Skip rejected photos and virtual copies
        if meta['pickStatus'] >= 0 and not meta['isVirtualCopy'] then
            local time = timeKey(photo)
            -- Skip DNG: cameras shoot fast enough for false matches, and those
            -- files are more likely to have been imported correctly
            if meta['fileFormat'] ~= 'DNG' and not isEstimatedTime(meta['dateTimeDigitized']) and time ~= nil then
                local key = time .. tostring(meta['isVideo'])
                if not groups[key] then
                    groups[key] = {}
                    groupCount = groupCount + 1
                end
                table.insert(groups[key], photo)
            end
        end
    end
    indexProgress:done()

    -- Step 2: in each group, pick the copy to keep and label the rest
    local labelProgress = LrProgressScope({caption = "Creating dupes collection", parent = progress})
    local groupsDone = 0
    for key, group in pairs(groups) do
        if progress:isCanceled() then
            break
        end
        progress:setCaption('Processing ' .. tostring(groupsDone) .. " of " .. tostring(groupCount) .. ' uniques')
        labelProgress:setPortionComplete(groupsDone, groupCount)

        if #group > 1 and #group <= MAX_GROUP_SIZE then
            -- Largest first
            table.sort(group, function(a, b) return pixelCount(a) > pixelCount(b) end)
            local largest = pixelCount(group[1])

            local function isLargest(photo)
                return pixelCount(photo) == largest
            end

            local function isInDateFolder(photo)
                -- The first 10 characters are the date: YYYY-mm-dd
                return Utils.startsWith(formattedMetadata[photo]['folderName'], string.sub(key, 1, 10))
            end

            local remaining = labelLosers(isLargest, group, 'yellow')
            remaining = labelLosers(hasGps, remaining, 'blue')
            remaining = labelLosers(isHeic, remaining, 'purple')
            remaining = labelLosers(isInDateFolder, remaining, 'red')
            remaining = labelLosers(hasExpectedName, remaining, 'green')

            -- Any still tied are equally good, so keep the first
            for i, photo in ipairs(remaining) do
                photo:setRawMetadata('colorNameForLabel', i == 1 and 'none' or 'green')
            end

            collection:addPhotos(group)
        end
        groupsDone = groupsDone + 1
    end
end

LrTasks.startAsyncTask(function()
    LrApplication.activeCatalog():withWriteAccessDo('reorganize_by_timestamp', detectDuplicates)
end)
