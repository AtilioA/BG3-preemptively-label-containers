EHandlers = {}

EHandlers.LABELING_TIMER_NAME = "RenameContainers"
EHandlers._labelingTimerHandle = nil

EHandlers.all_opened_containers = {}
EHandlers.recently_closed = {}
-- We're interested in containers/corpses, but we check for objects to avoid doing checks early
EHandlers.processed_objects = {}

local function cancelLabelingTimer()
    if EHandlers._labelingTimerHandle ~= nil then
        Ext.Timer.Cancel(EHandlers._labelingTimerHandle)
        EHandlers._labelingTimerHandle = nil
    end
end

local function scheduleLabelingTimer()
    local interval = tonumber(MCM.Get("refresh_interval_ms"))
    if not interval or interval <= 0 then
        PLCPrint(1, "Skipping timer scheduling; invalid refresh interval: " .. tostring(interval))
        return
    end

    EHandlers._labelingTimerHandle = Ext.Timer.WaitFor(interval, function()
        EHandlers._labelingTimerHandle = nil
        EHandlers.OnTimerFinished()
    end)
end

function EHandlers.StartLabelingTimer()
    cancelLabelingTimer()
    Labeling.LabelNearbyContainers()
    scheduleLabelingTimer()
end

-- Initializes a timer on gaining control
---@param _character CHARACTER
function EHandlers.OnGainedControl(_character)
    EHandlers.StartLabelingTimer()
end

function EHandlers.OnLevelGameplayStarted()
    EHandlers.StartLabelingTimer()
end

function EHandlers.OnTimerFinished()
    PLCPrint(2, "Timer finished: " .. EHandlers.LABELING_TIMER_NAME)
    EHandlers.StartLabelingTimer()
end

--- Records a party member opening a lootable container.
---@param character CHARACTER
---@param item ITEM
function EHandlers.OnUseStarted(character, item)
    local host = Osi.GetHostCharacter()
    if host and Osi.IsInPartyWith(character, host) == 1 then
        local entity = Ext.Entity.Get(item)
        if entity then
            local guid = entity.Uuid.EntityUuid
            if Labeling.IsLootable(entity, guid) then
                -- if MCM.Get("debug_level") >= 2 then
                --   VCHelpers.Object:DumpObjectEntity(item, "PLC")
                -- end
                PLCPrint(2, "UseStarted: " .. character .. " " .. item)
                EHandlers.all_opened_containers[item] = true
                -- EHandlers.processed_objects[item] = nil
            end
        end
    end
end

--- Relabels a lootable container after a party member finishes using it.
---@param character CHARACTER
---@param item ITEM
---@param result integer
function EHandlers.OnUseEnded(character, item, result)
    local host = Osi.GetHostCharacter()
    if host and Osi.IsInPartyWith(character, host) == 1 then
        local entity = Ext.Entity.Get(item)
        if entity then
            local guid = entity.Uuid.EntityUuid
            if Labeling.IsLootable(entity, guid) then
                PLCPrint(2, "UseEnded: " .. character .. " " .. item .. " " .. result)
                EHandlers.recently_closed[item] = true
                EHandlers.processed_objects[item] = nil
                -- if  CountFilteredItems(item) ~= 0 then
                -- Call function so that the container is relabeled immediately
                Labeling.CheckAndRenameIfLootable(item, false, entity)
                -- end
                -- if CountFilteredItems(item) == 0 then
                --   -- Call function so that the container is relabeled immediately
                -- end
            end
        end
    end
end

--- Records a party member gaining loot access to a character.
---@param looter CHARACTER
---@param character CHARACTER
function EHandlers.OnRequestCanLoot(looter, character)
    local host = Osi.GetHostCharacter()
    if host and Osi.IsInPartyWith(looter, host) == 1 then
        local entity = Ext.Entity.Get(character)
        if entity then
            local guid = entity.Uuid.EntityUuid
            if Labeling.IsLootable(entity, guid) then
                PLCPrint(2, "OnRequestCanLoot: " .. looter .. " " .. character)
                EHandlers.all_opened_containers[character] = true
                -- EHandlers.processed_objects[character] = nil
            end
        end
    end
end

--- Relabels a looted character after a party member finishes looting it.
---@param looter CHARACTER
---@param character CHARACTER
function EHandlers.OnCharacterLootedCharacter(looter, character)
    local host = Osi.GetHostCharacter()
    if host and Osi.IsInPartyWith(looter, host) == 1 then
        local entity = Ext.Entity.Get(character)
        if entity then
            local guid = entity.Uuid.EntityUuid
            if Labeling.IsLootable(entity, guid) then
                PLCPrint(2, "OnCharacterLootedCharacter: " .. looter .. " " .. character)
                -- Utils.DumpCharacterEntity(character)
                EHandlers.recently_closed[character] = true
                EHandlers.processed_objects[character] = nil
                -- if  CountFilteredCharacters(character) ~= 0 then
                -- Call function so that the container is relabeled immediately
                Labeling.CheckAndRenameIfLootable(character, false, entity)
                -- end
                -- if CountFilteredCharacters(character) == 0 then
                --   -- Call function so that the container is relabeled immediately
                -- end
            end
        end
    end
end

--- Removes a dead character from the processed objects cache.
---@param character CHARACTER
function EHandlers.OnCharacterDied(character)
    PLCPrint(2, "OnCharacterDied: " .. character .. ". Removing from processed objects.")
    Labeling.InvalidateCharacterDeadCache(character)
    EHandlers.processed_objects[character] = nil
end

--- Removes a resurrected character from the processed objects cache.
---@param character CHARACTER
function EHandlers.OnCharacterResurrected(character)
    Labeling.InvalidateCharacterDeadCache(character)
    EHandlers.processed_objects[character] = nil
end

function EHandlers.OnLevelUnloading()
    Labeling.ClearLevelCaches()
    EHandlers.processed_objects = {}
    EHandlers.recently_closed = {}
end

--- Syncs the active labels to a newly connected user.
---@param userID integer
function EHandlers.OnUserConnected(userID)
    Labeling.SyncActiveLabelsToUser(userID)
end

return EHandlers
