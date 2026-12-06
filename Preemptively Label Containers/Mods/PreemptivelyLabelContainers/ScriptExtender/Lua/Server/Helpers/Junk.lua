Junk = {}

local ignoredItems = MCM.List.GetEnabled("ignored_items")
local ignoredItemsCount = 0

-- Create a table for fast ignored items lookup
Junk.IgnoredItemsTable = {}
for ignoredItem, isEnabled in pairs(ignoredItems) do
    if isEnabled then
        Junk.IgnoredItemsTable[ignoredItem] = true
        ignoredItemsCount = ignoredItemsCount + 1
    end
end

PLCPrint(1, "Loaded " .. ignoredItemsCount .. " ignored items")

--- Returns the template name of an item or character entity, or an empty string.
---@param item any
---@return string
local function getItemTemplateName(item)
    local serverItem = item.ServerItem
    if serverItem and serverItem.Template then return serverItem.Template.Name end
    local serverChar = item.ServerCharacter
    if serverChar and serverChar.Template then return serverChar.Template.Name end
    return ""
end

local countEntityItems

--- Counts the non-ignored items in a container, recursing into nested containers.
---@param container any
---@param ignoredItemsTable table<string, boolean>
---@param stopAtFirst boolean
---@return integer
local function countContainerItems(container, ignoredItemsTable, stopAtFirst)
    local count = 0
    for _, itemObj in pairs(container.Items) do
        local item = itemObj.Item
        if item and item.Uuid then
            local templateName = getItemTemplateName(item)
            if not ignoredItemsTable[templateName] then
                if PLCPrinter.DebugLevel >= 2 then PLCPrint(2, "Item %s is not ignored", templateName) end
                count = count + 1
                if stopAtFirst then return count end
            elseif PLCPrinter.DebugLevel >= 2 then
                PLCPrint(2, "Item %s is ignored", templateName)
            end

            if item.InventoryOwner then
                count = count + countEntityItems(item, ignoredItemsTable, stopAtFirst)
                if stopAtFirst and count > 0 then return count end
            end
        end
    end
    return count
end

--- Counts the non-ignored items in every inventory owned by an entity.
---@param entity any
---@param ignoredItemsTable table<string, boolean>
---@param stopAtFirst boolean
---@return integer
countEntityItems = function(entity, ignoredItemsTable, stopAtFirst)
    local inventoryOwner = entity and entity.InventoryOwner
    if not inventoryOwner then return 0 end

    local count = 0
    local inventories = inventoryOwner.Inventories
    for i = 1, #inventories do
        local inv = inventories[i]
        ---@cast inv any
        local container = inv and inv.InventoryContainer
        if container then
            count = count + countContainerItems(container, ignoredItemsTable, stopAtFirst)
            if stopAtFirst and count > 0 then return count end
        end
    end

    return count
end

--- Counts the non-ignored items held by a container or character entity.
---@param object EntityHandle|Guid
---@param stopAtFirst boolean
---@return integer
function Junk.CountFilteredItems(object, stopAtFirst)
    local entity
    if type(object) == "userdata" then
        entity = object
    else
        entity = Ext.Entity.Get(object)
    end
    if not entity then return 0 end

    if PLCPrinter.DebugLevel >= 2 then
        local items = VCHelpers.Inventory:GetInventory(entity)
        PLCPrint(
            2,
            "Container %s has %d items: %s",
            VCHelpers.Loca:GetDisplayName(entity),
            #items,
            Ext.DumpExport(items)
        )
    end

    return countEntityItems(entity, Junk.IgnoredItemsTable, stopAtFirst)
end

return Junk
