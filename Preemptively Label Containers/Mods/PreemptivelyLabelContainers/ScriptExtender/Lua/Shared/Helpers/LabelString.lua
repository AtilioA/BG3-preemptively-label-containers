---@class LabelString
LabelString = {}

-- Character width tiers, smallest to largest.
local WIDTH_PUNCTUATION = 0.8
local WIDTH_MINIMUM = 1
local WIDTH_SLIM = 1.25
local WIDTH_STANDARD = 1.5
local WIDTH_WIDE = 1.8
local WIDTH_UPPERCASE = 2.5
local WIDTH_M = 2.8
local WIDTH_V = 2
local WIDTH_W = 2.85

-- Default width for unmapped characters
local DEFAULT_CHAR_WIDTH = WIDTH_STANDARD

-- Length of 'newString' at which extra padding becomes 0, and the maximum extra padding in spaces
local EXTRA_PADDING_FULL_LENGTH = 10
local MAX_EXTRA_PADDING_SPACES = 14

-- Character width mapping
---@type table<string, number>
local charWidths = {
    -- Punctuation
    [" "] = WIDTH_MINIMUM,
    ["-"] = WIDTH_MINIMUM,
    ["."] = WIDTH_PUNCTUATION,
    [","] = WIDTH_PUNCTUATION,
    ["!"] = WIDTH_PUNCTUATION,
    ["?"] = WIDTH_STANDARD,
    ['"'] = WIDTH_MINIMUM,
    ["'"] = WIDTH_PUNCTUATION,
    [":"] = WIDTH_PUNCTUATION,
    [";"] = WIDTH_PUNCTUATION,
    ["("] = WIDTH_MINIMUM,
    [")"] = WIDTH_MINIMUM,
    ["*"] = WIDTH_PUNCTUATION,
    -- Lowercase
    ["a"] = WIDTH_STANDARD,
    ["b"] = WIDTH_STANDARD,
    ["c"] = WIDTH_STANDARD,
    ["d"] = WIDTH_STANDARD,
    ["e"] = WIDTH_STANDARD,
    ["f"] = WIDTH_SLIM,
    ["g"] = WIDTH_STANDARD,
    ["h"] = WIDTH_STANDARD,
    ["i"] = WIDTH_MINIMUM,
    ["j"] = WIDTH_STANDARD,
    ["k"] = WIDTH_STANDARD,
    ["l"] = WIDTH_MINIMUM,
    ["m"] = WIDTH_WIDE,
    ["n"] = WIDTH_STANDARD,
    ["o"] = WIDTH_WIDE,
    ["p"] = WIDTH_STANDARD,
    ["q"] = WIDTH_STANDARD,
    ["r"] = WIDTH_SLIM,
    ["s"] = WIDTH_STANDARD,
    ["t"] = WIDTH_MINIMUM,
    ["u"] = WIDTH_STANDARD,
    ["v"] = WIDTH_STANDARD,
    ["w"] = WIDTH_WIDE,
    ["x"] = WIDTH_STANDARD,
    ["y"] = WIDTH_STANDARD,
    ["z"] = WIDTH_STANDARD,
    -- Uppercase
    ["A"] = WIDTH_UPPERCASE,
    ["B"] = WIDTH_UPPERCASE,
    ["C"] = WIDTH_UPPERCASE,
    ["D"] = WIDTH_UPPERCASE,
    ["E"] = WIDTH_UPPERCASE,
    ["F"] = WIDTH_UPPERCASE,
    ["G"] = WIDTH_UPPERCASE,
    ["H"] = WIDTH_UPPERCASE,
    ["I"] = WIDTH_STANDARD,
    ["J"] = WIDTH_UPPERCASE,
    ["K"] = WIDTH_UPPERCASE,
    ["L"] = WIDTH_UPPERCASE,
    ["M"] = WIDTH_M,
    ["N"] = WIDTH_UPPERCASE,
    ["O"] = WIDTH_UPPERCASE,
    ["P"] = WIDTH_UPPERCASE,
    ["Q"] = WIDTH_UPPERCASE,
    ["R"] = WIDTH_UPPERCASE,
    ["S"] = WIDTH_UPPERCASE,
    ["T"] = WIDTH_UPPERCASE,
    ["U"] = WIDTH_UPPERCASE,
    ["V"] = WIDTH_V,
    ["W"] = WIDTH_W,
    ["X"] = WIDTH_UPPERCASE,
    ["Y"] = WIDTH_UPPERCASE,
    ["Z"] = WIDTH_UPPERCASE,
    -- Numbers
    ["0"] = WIDTH_STANDARD,
    ["1"] = WIDTH_SLIM,
    ["2"] = WIDTH_STANDARD,
    ["3"] = WIDTH_STANDARD,
    ["4"] = WIDTH_STANDARD,
    ["5"] = WIDTH_STANDARD,
    ["6"] = WIDTH_STANDARD,
    ["7"] = WIDTH_STANDARD,
    ["8"] = WIDTH_STANDARD,
    ["9"] = WIDTH_STANDARD,
}

---@type table<integer, number>
local charWidthsByByte = {}
for ch, w in pairs(charWidths) do
    charWidthsByByte[string.byte(ch)] = w
end

-- Function to estimate string width based on character widths
---@param str string
---@return number
local function estimateStringWidth(str)
    ---@type number
    local width = 0
    for i = 1, #str do
        width = width + (charWidthsByByte[str:byte(i)] or DEFAULT_CHAR_WIDTH)
    end
    return width
end

-- Function to calculate extra padding based on the length of 'newString'
---@param newStringLength integer
---@return number
local function calculateExtraPadding(newStringLength)
    if newStringLength >= EXTRA_PADDING_FULL_LENGTH then
        return 0
    else
        -- Linearly scale the extra padding from MAX_EXTRA_PADDING_SPACES to 0
        return MAX_EXTRA_PADDING_SPACES * (1 - (newStringLength / EXTRA_PADDING_FULL_LENGTH))
    end
end

-- Function to pad a string with spaces to match a specified width
---@param str string
---@param targetWidth number
---@param newString string|nil
---@return string
function LabelString.PadString(str, targetWidth, newString)
    local strWidth = estimateStringWidth(str) / 2
    -- if strWidth >= targetWidth then
    --   return str
    -- end

    local spaceWidth = WIDTH_MINIMUM
    ---@type number
    local extraPaddingSpaces = 0
    if newString then
        local newStringWidth = estimateStringWidth(newString)
        extraPaddingSpaces = calculateExtraPadding(#newString) -- Get extra padding based on length of newString
        strWidth = strWidth + newStringWidth - (extraPaddingSpaces * spaceWidth)
    end

    local paddingSize = targetWidth - strWidth
    local padding = string.rep(" ", math.floor(paddingSize / spaceWidth))
    return padding .. str
end

--- Add parentheses around a string if it does not already have them
---@param str string
---@return string
function LabelString.AddParentheses(str)
    if string.match(str, "%(.*%)") then
        return str
    else
        return "(" .. str .. ")"
    end
end

-- Remove parentheses around a string if it has them
---@param str string
---@return string
function LabelString.RemoveParentheses(str)
    local stripped = string.gsub(str, "%s*%(%s*(.*)%s*%)", "%1")
    return stripped
end

return LabelString
