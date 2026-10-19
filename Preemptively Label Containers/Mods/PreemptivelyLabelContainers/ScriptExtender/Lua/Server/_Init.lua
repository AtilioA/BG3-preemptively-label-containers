RequireFiles("Server/", {
    "Helpers/_Init",
    "SubscribedEvents",
    "EventHandlers",
})

local MODVERSION = Ext.Mod.GetMod(ModuleUUID).Info.ModVersion
if MODVERSION == nil then
    PLCWarn(0, "Volitio's Preemptively Label Containers loaded (version unknown)")
else
    -- Remove the last element (build/revision number) from the MODVERSION table
    table.remove(MODVERSION)

    local versionNumber = table.concat(MODVERSION, ".")
    PLCPrint(0, "Volitio's Preemptively Label Containers version " .. versionNumber .. " loaded")
end

SubscribedEvents.SubscribeToEvents()
