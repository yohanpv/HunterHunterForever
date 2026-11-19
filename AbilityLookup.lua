HunterHunterAbilityLookup = {}

function HunterHunterAbilityLookup.Index(spells, canonicalize)
    local indexed = {}
    for _, spell in ipairs(spells or {}) do
        if spell.name then
            indexed[spell.name] = spell
            indexed[canonicalize(spell.name)] = spell
        end
    end
    return indexed
end

function HunterHunterAbilityLookup.Get(indexed, name, canonicalize)
    return indexed[name] or indexed[canonicalize(name)]
end
