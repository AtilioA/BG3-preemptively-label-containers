PLCPrinter = VolitionCabinetPrinter:New({
    Prefix = "Preemptively Label Containers",
    ApplyColor = true,
    DebugLevel = MCM.Get("debug_level"),
})

-- Update the Printer debug level when the setting is changed, since the value is only used during the object's creation
Ext.ModEvents.BG3MCM["MCM_Setting_Saved"]:Subscribe(function(payload)
    if not payload or payload.modUUID ~= ModuleUUID or not payload.settingId then return end

    if payload.settingId == "debug_level" then
        PLCDebug(0, "Setting debug level to " .. payload.value)
        PLCPrinter.DebugLevel = payload.value
    end
end)

--- Print a message at the given debug level in the print color.
---@param debugLevel integer|nil
---@param ... any
function PLCPrint(debugLevel, ...)
    if PLCPrinter.DebugLevel < (debugLevel or 0) then return end
    PLCPrinter:SetFontColor(0, 255, 255)
    PLCPrinter:Print(debugLevel, ...)
end

--- Print a test message at the given debug level in the test color.
---@param debugLevel integer|nil
---@param ... any
function PLCTest(debugLevel, ...)
    if PLCPrinter.DebugLevel < (debugLevel or 0) then return end
    PLCPrinter:SetFontColor(100, 200, 150)
    PLCPrinter:PrintTest(debugLevel, ...)
end

--- Print a debug message at the given debug level in the debug color.
---@param debugLevel integer|nil
---@param ... any
function PLCDebug(debugLevel, ...)
    if PLCPrinter.DebugLevel < (debugLevel or 0) then return end
    PLCPrinter:SetFontColor(200, 200, 0)
    PLCPrinter:PrintDebug(debugLevel, ...)
end

--- Print a warning message at the given debug level in the warning color.
---@param debugLevel integer|nil
---@param ... any
function PLCWarn(debugLevel, ...)
    if PLCPrinter.DebugLevel < (debugLevel or 0) then return end
    PLCPrinter:SetFontColor(255, 100, 50)
    PLCPrinter:PrintWarning(debugLevel, ...)
end

--- Dump a value at the given debug level in the dump color.
---@param debugLevel integer|nil
---@param ... any
function PLCDump(debugLevel, ...)
    if PLCPrinter.DebugLevel <= 0 then return end
    PLCPrinter:SetFontColor(190, 150, 225)
    PLCPrinter:Dump(debugLevel, ...)
end

--- Dump an array at the given debug level.
---@param debugLevel integer|nil
---@param ... any
function PLCDumpArray(debugLevel, ...)
    PLCPrinter:DumpArray(debugLevel, ...)
end
