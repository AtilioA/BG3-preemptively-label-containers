---@class PLCScanConfig
---@field alwaysRelabel boolean
---@field simulateController boolean
---@field skipProcessedChecks boolean
---@field radius number
---@field ownedContainers boolean
---@field nestedContainers boolean
---@field removeFromOpened boolean
---@field perceptionDC integer
---@field hostCharacter Guid|EntityHandle
---@field hostPerception integer?
---@field addParentheses boolean
---@field capitalize boolean
---@field shouldAppend boolean
---@field displayNumberOfItems boolean
---@field displayCountIfEmpty boolean
---@field debugLevel integer
---@field emptyLabel string

Labeling = {}

local DEBUG_LEVEL_VERBOSE = 3
local POSITION_INDEX_Z = 3
local LABEL_PAD_TARGET_WIDTH = 58
local HANDLE_RANDOM_MAX = 99999

---@type table<Guid, boolean>
local itemLootableCache = {}
---@type table<Guid, boolean>
local characterDeadCache = {}
---@type table<string, string>
local originalNameCache = {}

local UpdateLabelChannel = Ext.Net.CreateChannel(ModuleUUID, "UpdateLabel")

Labeling.EMPTY_STRING_HANDLE = "h823595e6g550fg4614gb1ddgdcd323bb4c69"
Labeling.ACTIVE_SEARCH_RADIUS = 5
Labeling.ACTIVE_SEARCH_RADIUS_SQ = Labeling.ACTIVE_SEARCH_RADIUS * Labeling.ACTIVE_SEARCH_RADIUS
Labeling.MIN_DISTANCE_PARTY_MEMBER = 8
Labeling.HANDLE_LABEL = "_PLC_labeled"
Labeling.ActiveLabels = {}

---@param userID integer|Guid
---@return nil
function Labeling.SyncActiveLabelsToUser(userID)
    if next(Labeling.ActiveLabels) == nil then return end
    UpdateLabelChannel:SendToClient({ labels = Labeling.ActiveLabels }, userID)
end

---@param object Guid|EntityHandle|nil
---@param entity EntityHandle|nil
---@return EntityHandle|nil
local function resolveEntity(object, entity)
    if entity ~= nil then return entity end
    if type(object) == "userdata" then
        ---@cast object EntityHandle
        return object
    end
    if object ~= nil then
        ---@cast object Guid
        return Ext.Entity.Get(object)
    end
    return nil
end

---@param object Guid|EntityHandle|nil
---@param resolvedEntity EntityHandle|nil
---@return Guid|nil
local function resolveGuid(object, resolvedEntity)
    if type(object) == "string" then return object end
    return resolvedEntity and resolvedEntity.Uuid and resolvedEntity.Uuid.EntityUuid
end

---@param entity EntityHandle?
---@return vec3?
local function entityPosition(entity)
    return entity and entity.Transform and entity.Transform.Transform and entity.Transform.Transform.Translate
end

---@param entity EntityHandle
---@return boolean
local function isBuriedChest(entity)
    local serverItem = entity.ServerItem
    return serverItem ~= nil
        and serverItem.Template ~= nil
        and serverItem.Template.Name:find("BuriedChest", 1, true) ~= nil
end

---@param entity EntityHandle
---@param guid Guid
---@return boolean
local function isItemLootable(entity, guid)
    local cached = itemLootableCache[guid]
    if cached ~= nil then return cached end
    local result = Osi.IsContainer(guid) == 1 and not isBuriedChest(entity)
    itemLootableCache[guid] = result
    return result
end

---@param entity EntityHandle
---@param guid Guid
---@return boolean
local function isCharacterLootable(entity, guid)
    local canBeLooted = entity.CanBeLooted
    if canBeLooted ~= nil and canBeLooted.Flags ~= 0 then return true end
    local cachedDead = characterDeadCache[guid]
    if cachedDead ~= nil then return cachedDead end
    local result = Osi.IsDead(guid) == 1
    characterDeadCache[guid] = result
    return result
end

---@param entity EntityHandle?
---@param guid Guid
---@return boolean
function Labeling.IsLootable(entity, guid)
    if not entity or not entity.InventoryOwner then return false end
    if entity.IsItem then return isItemLootable(entity, guid) end
    if entity.IsCharacter then return isCharacterLootable(entity, guid) end
    return false
end

---@return nil
function Labeling.ClearLevelCaches()
    itemLootableCache = {}
    characterDeadCache = {}
    originalNameCache = {}
end

---@param character Guid
---@return nil
function Labeling.InvalidateCharacterDeadCache(character)
    local guid = VCHelpers.Format:Guid(character)
    if guid then characterDeadCache[guid] = nil end
end

---@param addParentheses boolean
---@param capitalize boolean
---@return string
local function buildEmptyLabel(addParentheses, capitalize)
    ---@type string
    local translatedString = LabelString.RemoveParentheses(Ext.Loca.GetTranslatedString(Labeling.EMPTY_STRING_HANDLE))

    if capitalize then
        translatedString = VCHelpers.String:Capitalize(translatedString)
    else
        translatedString = VCHelpers.String:Lowercase(translatedString)
    end

    if addParentheses then translatedString = LabelString.AddParentheses(translatedString) end

    return translatedString:match("^%s*(.-)%s*$") or ""
end

---@type PLCScanConfig?
local cachedBaseConfig = nil

---@param hostCharacter? Guid|EntityHandle
---@return PLCScanConfig
local function getScanConfig(hostCharacter)
    local host = hostCharacter or Osi.GetHostCharacter()
    ---@cast host Guid|EntityHandle
    if not cachedBaseConfig then
        local addParentheses = MCM.Get("add_parentheses")
        local capitalize = MCM.Get("capitalize")
        local simulateController = MCM.Get("simulate_controller")
        local radius = MCM.Get("radius")
        if simulateController then radius = math.max(radius, Labeling.ACTIVE_SEARCH_RADIUS + 1) end
        local alwaysRelabel = MCM.Get("always_relabel")

        cachedBaseConfig = {
            alwaysRelabel = alwaysRelabel,
            simulateController = simulateController,
            skipProcessedChecks = alwaysRelabel or simulateController,
            radius = radius,
            ownedContainers = MCM.Get("owned_containers"),
            nestedContainers = MCM.Get("nested_containers"),
            removeFromOpened = MCM.Get("remove_from_opened"),
            perceptionDC = MCM.Get("perception_check_dc"),
            hostCharacter = host,
            addParentheses = addParentheses,
            capitalize = capitalize,
            shouldAppend = MCM.Get("append"),
            displayNumberOfItems = MCM.Get("display_number_of_items"),
            displayCountIfEmpty = MCM.Get("if_empty"),
            debugLevel = MCM.Get("debug_level"),
            emptyLabel = buildEmptyLabel(addParentheses, capitalize),
        }
    end

    cachedBaseConfig.hostCharacter = host
    if cachedBaseConfig.perceptionDC > 0 then
        cachedBaseConfig.hostPerception = Dice.GetCharacterPerception(host)
    else
        cachedBaseConfig.hostPerception = nil
    end
    return cachedBaseConfig
end

---@return nil
function Labeling.InvalidateScanConfigCache()
    cachedBaseConfig = nil
end

---@param entity EntityHandle?
---@param cfg PLCScanConfig
---@param visited table<string, boolean>?
---@param padOrigin vec3?
---@return nil
local function processNearbyEntity(entity, cfg, visited, padOrigin)
    if not entity or not entity.InventoryOwner then return end
    local transform = entity.Transform and entity.Transform.Transform
    if not transform then return end

    local guid = entity and entity.Uuid and entity.Uuid.EntityUuid
    if not guid or (visited and visited[guid]) then return end
    if visited then visited[guid] = true end

    local shouldPad = false
    if padOrigin then
        local entityPos = transform.Translate
        local dx = padOrigin[1] - entityPos[1]
        local dz = padOrigin[POSITION_INDEX_Z] - entityPos[POSITION_INDEX_Z]
        shouldPad = (dx * dx + dz * dz) <= Labeling.ACTIVE_SEARCH_RADIUS_SQ
    end

    Labeling.ProcessContainer(guid, shouldPad, entity, cfg)
end

---@param character Guid|EntityHandle
---@param cfg? PLCScanConfig
---@param visited? table<string, boolean>
---@return nil
function Labeling.LabelContainersNearbyCharacter(character, cfg, visited)
    ---@type EntityHandle?
    local sourceEntity
    if type(character) == "userdata" then
        ---@cast character EntityHandle
        sourceEntity = character
    else
        sourceEntity = Ext.Entity.Get(character)
    end

    if sourceEntity and sourceEntity.CampPresence ~= nil then
        PLCDebug(DEBUG_LEVEL_VERBOSE, "Character is in camp, skipping labeling")
        return
    end
    local pos = entityPosition(sourceEntity)
    if not pos then return end

    cfg = cfg or getScanConfig()

    local nearbyEntities = Ext.Entity.GetEntitiesAroundPosition(pos, cfg.radius, true, true)
    if PLCPrinter.DebugLevel >= DEBUG_LEVEL_VERBOSE then
        PLCPrint(DEBUG_LEVEL_VERBOSE, "Nearby items: %d", #nearbyEntities)
    end

    ---@type vec3?
    local padOrigin = nil
    if cfg.simulateController then padOrigin = pos end

    for _, entity in ipairs(nearbyEntities) do
        processNearbyEntity(entity, cfg, visited, padOrigin)
    end
end

---@param cfg? PLCScanConfig
---@return nil
function Labeling.LabelNearbyContainersForAllPartyMembers(cfg)
    local partyMembers = VCHelpers.Party:GetPartyMembers()
    local hostCharacter = (cfg and cfg.hostCharacter) or Osi.GetHostCharacter()
    ---@cast hostCharacter Guid
    local hostGuid = VCHelpers.Format:Guid(hostCharacter)
    cfg = cfg or getScanConfig(hostCharacter)

    local minDistance = math.max(Labeling.MIN_DISTANCE_PARTY_MEMBER, cfg.radius)
    local minDistanceSq = minDistance * minDistance
    local hostEntity = Ext.Entity.Get(hostCharacter)
    local hostPos = entityPosition(hostEntity)

    ---@type table<string, boolean>
    local visited = {}
    if hostEntity then Labeling.LabelContainersNearbyCharacter(hostEntity, cfg, visited) end
    if not hostPos then return end

    local hx, hy, hz = hostPos[1], hostPos[2], hostPos[POSITION_INDEX_Z]
    for _, partyMember in ipairs(partyMembers) do
        if partyMember ~= hostGuid then
            local memberEntity = Ext.Entity.Get(partyMember)
            local memberPos = entityPosition(memberEntity)
            if memberPos then
                local dx = memberPos[1] - hx
                local dy = memberPos[2] - hy
                local dz = memberPos[POSITION_INDEX_Z] - hz
                if (dx * dx + dy * dy + dz * dz) >= minDistanceSq then
                    ---@cast memberEntity EntityHandle
                    Labeling.LabelContainersNearbyCharacter(memberEntity, cfg, visited)
                end
            end
        end
    end
end

---@return nil
function Labeling.LabelNearbyContainers()
    local shouldLabelAllPartyMembers = MCM.Get("also_check_for_party_members")
    local hostCharacter = Osi.GetHostCharacter()
    ---@cast hostCharacter Guid
    local cfg = getScanConfig(hostCharacter)

    if shouldLabelAllPartyMembers then
        Labeling.LabelNearbyContainersForAllPartyMembers(cfg)
    else
        Labeling.LabelContainersNearbyCharacter(hostCharacter, cfg)
    end
end

---@param guid Guid
---@param shouldPadLabel boolean
---@param entity EntityHandle?
---@param cfg? PLCScanConfig
---@return nil
function Labeling.ProcessContainer(guid, shouldPadLabel, entity, cfg)
    cfg = cfg or getScanConfig()
    local processed = EHandlers.processed_objects[guid]
    local recentlyClosed = EHandlers.recently_closed[guid]
    local isNewOrReopened = not processed or recentlyClosed

    if cfg.skipProcessedChecks or isNewOrReopened then
        if PLCPrinter.DebugLevel >= DEBUG_LEVEL_VERBOSE then
            PLCPrint(DEBUG_LEVEL_VERBOSE, "Processing object: %s", guid)
        end
        Labeling.CheckAndRenameIfLootable(guid, shouldPadLabel, entity, cfg)
        EHandlers.processed_objects[guid] = true
        EHandlers.recently_closed[guid] = nil
    else
        if PLCPrinter.DebugLevel >= DEBUG_LEVEL_VERBOSE then
            PLCPrint(DEBUG_LEVEL_VERBOSE, "Object already processed: %s", guid)
        end
    end
end

-- Function to check if the object is owned
---@param entity EntityHandle?
---@return boolean
local function isOwnedObject(entity)
    return entity ~= nil and entity.OwneeCurrent ~= nil and entity.OwneeCurrent.Ownee ~= nil
end

---@param resolvedEntity EntityHandle
---@param guid Guid
---@param cfg PLCScanConfig
---@return boolean
local function isEligibleForLabeling(resolvedEntity, guid, cfg)
    if not cfg.nestedContainers and resolvedEntity.InventoryMember ~= nil then return false end
    if not cfg.ownedContainers and isOwnedObject(resolvedEntity) then return false end
    if not Labeling.IsLootable(resolvedEntity, guid) then return false end
    return true
end

-- Function to check if the container is empty and change its name
---@param object Guid|EntityHandle|nil
---@param shouldPadLabel boolean
---@param entity? EntityHandle
---@param cfg? PLCScanConfig
---@return nil
function Labeling.CheckAndRenameIfLootable(object, shouldPadLabel, entity, cfg)
    local resolvedEntity = resolveEntity(object, entity)
    local guid = resolveGuid(object, resolvedEntity)
    if not resolvedEntity or not guid then return end

    cfg = cfg or getScanConfig()

    if not isEligibleForLabeling(resolvedEntity, guid, cfg) then
        if PLCPrinter.DebugLevel >= DEBUG_LEVEL_VERBOSE then PLCPrint(DEBUG_LEVEL_VERBOSE, "Not labeling: %s", guid) end
        return
    end

    if cfg.perceptionDC > 0 and not Dice.RollPerception(cfg.hostCharacter, cfg.perceptionDC, cfg.hostPerception) then
        if PLCPrinter.DebugLevel >= 2 then PLCPrint(2, "Failed perception check for: %s", guid) end
        return
    end

    -- This will also remove numeric labels (i.e., not only Empty labels)
    ---@type boolean?
    local isOpened = EHandlers.all_opened_containers[guid]
    if cfg.removeFromOpened and isOpened then
        if PLCPrinter.DebugLevel >= 2 then PLCPrint(2, "Removing label for: %s", guid) end
        RemoveLabel(resolvedEntity)
    else
        if PLCPrinter.DebugLevel >= DEBUG_LEVEL_VERBOSE then
            PLCPrint(DEBUG_LEVEL_VERBOSE, "Setting label for: %s", guid)
        end
        SetNewLabel(guid, shouldPadLabel, resolvedEntity, cfg)
    end
end

-- Function to create a label based on the item count
---@param count integer
---@param cfg PLCScanConfig
---@return string
local function CreateLabel(count, cfg)
    if cfg.displayNumberOfItems and (count > 0 or cfg.displayCountIfEmpty) then
        return "(" .. count .. ")"
    elseif count == 0 then
        return cfg.emptyLabel
    elseif cfg.debugLevel >= DEBUG_LEVEL_VERBOSE then
        return "NO_LABEL"
    else
        return ""
    end
end

--- Add the Labeling.HANDLE_LABEL to the stringHandle with a random number
---@param entity EntityHandle
---@return string
function CreateLabeledHandle(entity)
    local displayName = entity.DisplayName
    local uuid = entity.Uuid and entity.Uuid.EntityUuid
    if not displayName or not uuid then return "" end
    local randomNumber = math.random(0, HANDLE_RANDOM_MAX)
    return displayName.NameKey.Handle.Handle .. Labeling.HANDLE_LABEL .. "_" .. randomNumber .. "_" .. uuid
end

--- Remove the Labeling.HANDLE_LABEL from the stringHandle and everything after it (uuid)
---@param stringHandle string
---@return string
function RemoveLabelFromHandle(stringHandle)
    local labelIndex = stringHandle:find(Labeling.HANDLE_LABEL, 1, true)
    if labelIndex then
        -- Remove the label and the uuid
        return stringHandle:sub(1, labelIndex - 1)
    else
        return stringHandle
    end
end

--- Return the handle if it has the Labeling.HANDLE_LABEL, otherwise return call CreateLabeledHandle
---@param entity EntityHandle
---@return string
function GetLabeledHandle(entity)
    local displayName = entity.DisplayName
    if displayName and displayName.NameKey.Handle.Handle:find(Labeling.HANDLE_LABEL, 1, true) then
        return displayName.NameKey.Handle.Handle
    else
        return CreateLabeledHandle(entity)
    end
end

---@param resolvedEntity EntityHandle
---@param displayName any
---@param objectNameHandle string
---@param labelIndex integer?
---@param newDisplayName string
---@return nil
local function applyDisplayNameLabel(resolvedEntity, displayName, objectNameHandle, labelIndex, newDisplayName)
    if labelIndex ~= nil and Labeling.ActiveLabels[objectNameHandle] == newDisplayName then return end

    local labeledHandle
    if labelIndex then
        labeledHandle = objectNameHandle
    else
        labeledHandle = CreateLabeledHandle(resolvedEntity)
    end
    local textChanged = Ext.Loca.GetTranslatedString(labeledHandle) ~= newDisplayName
    local handleChanged = objectNameHandle ~= labeledHandle

    if textChanged then
        Ext.Loca.UpdateTranslatedString(labeledHandle, newDisplayName)
        Labeling.ActiveLabels[labeledHandle] = newDisplayName
        -- Send to clients so that they can also update the label (won't work on multiplayer otherwise)
        UpdateLabelChannel:Broadcast({ handle = labeledHandle, newLabel = newDisplayName })
        if PLCPrinter.DebugLevel >= 2 then
            PLCPrint(
                2,
                "Updated translated string for handle: %s (%s) for container with items: %s",
                labeledHandle,
                newDisplayName,
                Ext.DumpExport(VCHelpers.Inventory:GetInventory(resolvedEntity))
            )
        end
    elseif Labeling.ActiveLabels[labeledHandle] ~= newDisplayName then
        Labeling.ActiveLabels[labeledHandle] = newDisplayName
    end

    if displayName and handleChanged then displayName.NameKey.Handle.Handle = labeledHandle end
    if textChanged or handleChanged then resolvedEntity:Replicate("DisplayName") end
end

-- Function to set the container's name as empty or with item count
---@param container EntityHandle|Guid
---@param shouldPadLabel boolean
---@param entity EntityHandle?
---@param cfg PLCScanConfig?
---@return nil
function SetNewLabel(container, shouldPadLabel, entity, cfg)
    local resolvedEntity = resolveEntity(container, entity)
    if resolvedEntity == nil then
        if PLCPrinter.DebugLevel >= 2 then PLCPrint(2, "Entity is nil") end
        return
    end

    cfg = cfg or getScanConfig()

    local displayName = resolvedEntity.DisplayName
    if not displayName then return end
    local objectNameHandle = displayName.NameKey.Handle.Handle
    local labelIndex = objectNameHandle:find(Labeling.HANDLE_LABEL, 1, true)
    local itemCount = Junk.CountFilteredItems(resolvedEntity, not cfg.displayNumberOfItems)

    local label = CreateLabel(itemCount, cfg)

    if PLCPrinter.DebugLevel >= DEBUG_LEVEL_VERBOSE then PLCPrint(DEBUG_LEVEL_VERBOSE, "Label: %s", label) end

    if label == "" then
        if not labelIndex then return end
        Labeling.ActiveLabels[objectNameHandle] = nil
        displayName.NameKey.Handle.Handle = objectNameHandle:sub(1, labelIndex - 1)
        resolvedEntity:Replicate("DisplayName")
        return
    end

    local originalHandle
    if labelIndex then
        originalHandle = objectNameHandle:sub(1, labelIndex - 1)
    else
        originalHandle = objectNameHandle
    end
    local originalName = originalNameCache[originalHandle]
    if not originalName then
        originalName = Ext.Loca.GetTranslatedString(originalHandle)
        originalNameCache[originalHandle] = originalName
    end

    if shouldPadLabel then
        label = LabelString.PadString(label, LABEL_PAD_TARGET_WIDTH, originalName)
        label = label:match("^%s*(.-)%s*$") or ""
    end

    local newDisplayName
    if cfg.shouldAppend or shouldPadLabel then
        newDisplayName = originalName .. " " .. label
    else
        newDisplayName = label .. " " .. originalName
    end
    applyDisplayNameLabel(resolvedEntity, displayName, objectNameHandle, labelIndex, newDisplayName)
end

--- After player opens a container, remove the label.
---@param entityHandle EntityHandle|Guid
---@return nil
function RemoveLabel(entityHandle)
    ---@type EntityHandle?
    local entity
    if type(entityHandle) == "userdata" then
        ---@cast entityHandle EntityHandle
        entity = entityHandle
    else
        entity = Ext.Entity.Get(entityHandle)
    end
    local displayName = entity and entity.DisplayName
    if entity and displayName then
        local currentHandle = displayName.NameKey.Handle.Handle
        local originalHandle = RemoveLabelFromHandle(currentHandle)
        if originalHandle ~= currentHandle then
            Labeling.ActiveLabels[currentHandle] = nil
            displayName.NameKey.Handle.Handle = originalHandle
            entity:Replicate("DisplayName")
        end
    end
end

return Labeling
