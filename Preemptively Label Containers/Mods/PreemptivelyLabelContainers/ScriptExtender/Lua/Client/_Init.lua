Ext.Net.CreateChannel(ModuleUUID, "UpdateLabel"):SetHandler(function(data)
    if data.labels then
        for handle, newLabel in pairs(data.labels) do
            if Ext.Loca.GetTranslatedString(handle) ~= newLabel then
                Ext.Loca.UpdateTranslatedString(handle, newLabel)
            end
        end
        return
    end

    local handle = data.handle
    local newLabel = data.newLabel

    if Ext.Loca.GetTranslatedString(handle) ~= newLabel then Ext.Loca.UpdateTranslatedString(handle, newLabel) end
end)
