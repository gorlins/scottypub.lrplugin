-- Create one published smart collection per month, grouped by year, in SmugMug.
-- Safe to run again: existing collections are reused and their rules updated.

local LrApplication = import 'LrApplication'
local LrTasks = import 'LrTasks'

local Utils = require 'Utils'

-- Name of the publish service, and of the collection set in it to fill
local SERVICE_NAME = 'scottgorlin'
local ARCHIVE_SET_NAME = 'Archive'

local FIRST_YEAR = 2003
local LAST_YEAR = 2024

-- Rules for one month's smart collection. yearMonth looks like '2024-05'.
local function monthSearch(yearMonth)
    return {
        {
            criteria = "keywords",
            operation = "noneOf",
            value = "PRIVATE",
        },
        {
            criteria = "keywords",
            operation = "noneOf",
            value = "PROFESSIONALS",
        },
        {
            -- not rejected
            criteria = "pick",
            operation = '!=',
            value = -1,
        },
        {
            criteria = "captureTime",
            operation = "in",
            value = yearMonth .. '-01',
            value2 = yearMonth .. '-32',
        },
        {
            -- Detect Duplicates puts a color label on the copies to leave out
            criteria = "labelColor",
            operation = "==",
            value = 'none',
        },
        combine = "intersect",
    }
end

local function setupSmugmugCollections()
    local catalog = LrApplication.activeCatalog()
    local service = Utils.byName(catalog:getPublishServices(nil))[SERVICE_NAME]
    local archive = Utils.byName(service:getChildCollectionSets())[ARCHIVE_SET_NAME]

    for year = FIRST_YEAR, LAST_YEAR do
        catalog:withWriteAccessDo('create_smugmug', function()
            local yearSet = service:createPublishedCollectionSet(tostring(year), archive, true)

            for month = 1, 12 do
                local yearMonth = string.format('%d-%02d', year, month)
                local search = monthSearch(yearMonth)
                local collection = service:createPublishedSmartCollection(yearMonth, search, yearSet, true)
                -- An existing collection keeps its old rules unless they are set again
                collection:setSearchDescription(search)
            end
        end)
    end
end

LrTasks.startAsyncTask(setupSmugmugCollections)
