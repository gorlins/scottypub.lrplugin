-- Helpers shared by the menu scripts. Load with: local Utils = require 'Utils'
-- Nothing in here may call Lightroom, so that it can run outside of it.

local Utils = {}

-- Return a new list holding the values of a followed by the values of b.
function Utils.concat(a, b)
    local result = {}
    for _, v in ipairs(a) do
        table.insert(result, v)
    end
    for _, v in ipairs(b) do
        table.insert(result, v)
    end
    return result
end

-- Return a new list holding the items for which predicate(item) is true.
function Utils.filter(predicate, items)
    local result = {}
    for _, v in ipairs(items) do
        if predicate(v) then
            table.insert(result, v)
        end
    end
    return result
end

function Utils.startsWith(s, prefix)
    return string.sub(s, 1, string.len(prefix)) == prefix
end

-- Index a list of Lightroom objects (folders, collections...) by their name.
function Utils.byName(items)
    local result = {}
    for _, item in pairs(items) do
        result[item:getName()] = item
    end
    return result
end

-- Format a table as readable, indented text.
function Utils.tableToString(tt, indent, done)
    done = done or {}
    indent = indent or 0
    if type(tt) ~= "table" then
        return tt .. "\n"
    end

    local padding = string.rep(" ", indent)
    local sb = {}
    for key, value in pairs(tt) do
        table.insert(sb, padding)
        if type(value) == "table" and not done[value] then
            done[value] = true
            table.insert(sb, "{\n")
            table.insert(sb, Utils.tableToString(value, indent + 2, done))
            table.insert(sb, padding)
            table.insert(sb, "}\n")
        elseif type(key) == "number" then
            table.insert(sb, string.format("\"%s\"\n", tostring(value)))
        else
            table.insert(sb, string.format("%s = \"%s\"\n", tostring(key), tostring(value)))
        end
    end
    return table.concat(sb)
end

return Utils
