SubscribedEvents = {}

--- Subscribes the mod event handlers to the Osiris and MCM events.
function SubscribedEvents.SubscribeToEvents()
    --- Runs a handler only while the mod is enabled.
    ---@param handler function
    ---@return function
    local function conditionalWrapper(handler)
        return function(...)
            if MCM.Get("mod_enabled") then
                handler(...)
            else
                PLCDebug(1, "Event handling is disabled.")
            end
        end
    end

    Ext.Osiris.RegisterListener("GainedControl", 1, "after", conditionalWrapper(EHandlers.OnGainedControl))
    Ext.Osiris.RegisterListener(
        "LevelGameplayStarted",
        2,
        "after",
        conditionalWrapper(EHandlers.OnLevelGameplayStarted)
    )
    Ext.Osiris.RegisterListener("LevelUnloading", 1, "after", EHandlers.OnLevelUnloading)

    Ext.Osiris.RegisterListener("UseStarted", 2, "after", conditionalWrapper(EHandlers.OnUseStarted))
    Ext.Osiris.RegisterListener("UseFinished", 3, "after", conditionalWrapper(EHandlers.OnUseEnded))

    Ext.Osiris.RegisterListener("RequestCanLoot", 2, "after", conditionalWrapper(EHandlers.OnRequestCanLoot))
    Ext.Osiris.RegisterListener(
        "CharacterLootedCharacter",
        2,
        "after",
        conditionalWrapper(EHandlers.OnCharacterLootedCharacter)
    )
    Ext.Osiris.RegisterListener("Died", 1, "after", conditionalWrapper(EHandlers.OnCharacterDied))
    Ext.Osiris.RegisterListener("Resurrected", 1, "after", conditionalWrapper(EHandlers.OnCharacterResurrected))
    Ext.Osiris.RegisterListener("UserConnected", 3, "after", conditionalWrapper(EHandlers.OnUserConnected))

    -- Update labels if any settings are changed
    Ext.ModEvents.BG3MCM["MCM_Setting_Saved"]:Subscribe(function(payload)
        if not payload or payload.modUUID ~= ModuleUUID or not payload.settingId then return end

        if payload.settingId == "ignored_items" then Junk.IgnoredItemsTable = MCM.List.GetEnabled("ignored_items") end

        Labeling.InvalidateScanConfigCache()
        Labeling.LabelNearbyContainers()
    end)
end

return SubscribedEvents
