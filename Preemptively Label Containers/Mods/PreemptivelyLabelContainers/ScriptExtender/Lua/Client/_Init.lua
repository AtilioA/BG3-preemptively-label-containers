Ext.Net.CreateChannel(ModuleUUID, "UpdateLabel"):SetHandler(function(data)
    local handle = data.handle
    local newLabel = data.newLabel

    Ext.Loca.UpdateTranslatedString(handle, newLabel)
end)
