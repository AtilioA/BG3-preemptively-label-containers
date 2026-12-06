SubscribedEvents = {}

function SubscribedEvents.SubscribeToEvents()
    local function conditionalWrapper(handler)
        return function(...)
            if MCMGet("mod_enabled") then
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

    -- Update labels if any settings are changed
    Ext.ModEvents.BG3MCM["MCM_Setting_Saved"]:Subscribe(function(payload)
        if not payload or payload.modUUID ~= ModuleUUID or not payload.settingId then return end

        if payload.settingId == "ignored_items" then Junk.IgnoredItemsTable = MCM.List.GetEnabled("ignored_items") end

        Labeling.LabelNearbyContainers()
    end)
end

return SubscribedEvents
