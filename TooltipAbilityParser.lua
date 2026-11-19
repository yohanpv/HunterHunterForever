HunterHunterTooltipAbilityParser = {}

local HEADERS = {
    abilities = true,
    ["f\195\164higkeiten"] = true,
    faehigkeiten = true,
}

local STOP_PREFIXES = {
    "(", "cannot be tamed", "level", "stufe", "target", "ziel", "tameable", "type", "typ", "z\195\164hmbar", "zaehmbar",
}

local function Trim(text)
    return text and text:match("^%s*(.-)%s*$") or ""
end

local function StripWoWMarkup(text)
    text = (text or ""):gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return Trim(text)
end

function HunterHunterTooltipAbilityParser.Parse(lines)
    local abilities = {}
    local inAbilitySection = false
    local seen = {}

    for _, rawText in ipairs(lines or {}) do
        local icon = (rawText or ""):match("|T([^:|]+)[^|]*|t") or (rawText or ""):match("|A([^:|]+)[^|]*|a")
        local text = StripWoWMarkup(rawText)
        local lower = text:lower():gsub(":$", "")
        if HEADERS[lower] or lower:find("begleiterf", 1, true) then
            inAbilitySection = true
        elseif inAbilitySection and text ~= "" then
            local stop = false
            for _, prefix in ipairs(STOP_PREFIXES) do
                if lower:find(prefix, 1, true) == 1 then
                    stop = true
                    break
                end
            end
            if stop then
                inAbilitySection = false
            else
                local name, rank = text:match("^(.-)%s+%([Rr][Aa][Nn][GgKk]%s*(%d+)%)$")
                name = Trim(name or text)
                if name ~= "" and not seen[name:lower()] then
                    table.insert(abilities, { name = name, rank = tonumber(rank), icon = icon })
                    seen[name:lower()] = true
                end
            end
        end
    end

    return abilities
end
