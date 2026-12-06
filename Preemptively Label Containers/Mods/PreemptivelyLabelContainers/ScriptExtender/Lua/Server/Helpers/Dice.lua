Dice = {}

local PERCEPTION_SKILL_INDEX = 17
local D20_SIDES = 20
local DEBUG_LEVEL_VERBOSE = 3

-- Very haphazardly put together because I couldn't find reference and this feature is simple anyways
---@param character Guid|EntityHandle
---@return integer
function Dice.GetCharacterPerception(character)
    local charEntity = Ext.Entity.Get(character)
    if not charEntity or not charEntity.Stats then return 0 end
    return charEntity.Stats.Skills[PERCEPTION_SKILL_INDEX]
end

---@param character Guid|EntityHandle
---@param DC integer
---@param cachedPerception integer?
---@return boolean
function Dice.RollPerception(character, DC, cachedPerception)
    local perception = cachedPerception or Dice.GetCharacterPerception(character)

    local roll = math.random(1, D20_SIDES)
    if PLCPrinter.DebugLevel >= DEBUG_LEVEL_VERBOSE then
        PLCPrint(DEBUG_LEVEL_VERBOSE, "Roll: %d Perception: %d DC: %d", roll, perception, DC)
    end
    if roll == D20_SIDES then
        return true
    elseif roll == 1 then
        return false
    else
        return perception + roll >= DC
    end
end

return Dice
