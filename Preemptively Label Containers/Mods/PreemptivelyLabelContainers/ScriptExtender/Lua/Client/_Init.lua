Ext.Net.CreateChannel(ModuleUUID, "UpdateLabel"):SetHandler(function(data)
    local handle = data.handle
    local newLabel = data.newLabel

    if Ext.Loca.GetTranslatedString(handle) ~= newLabel then Ext.Loca.UpdateTranslatedString(handle, newLabel) end
end)
