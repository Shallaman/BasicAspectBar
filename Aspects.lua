local _, addon = ...

-- Ordered by rank within each family. Match localized spell names as well so
-- that a newly added rank in the spellbook can inherit its family's button.
addon.aspects = {
    { key = "Monkey", ranks = { 13163 } },
    { key = "Hawk", ranks = { 13165, 14318, 14319, 14320, 14321, 14322, 25296 } },
    { key = "Cheetah", ranks = { 5118 } },
    { key = "Beast", ranks = { 13161, 1299445, 1299446, 1299447 } },
    { key = "Pack", ranks = { 13159 } },
    { key = "Wild", ranks = { 20043, 20190 } },
}

for _, aspect in ipairs(addon.aspects) do
    aspect.buttonName = "HunterAspectBar" .. aspect.key
    aspect.command = "CLICK " .. aspect.buttonName .. ":LeftButton"
    _G["BINDING_NAME_" .. aspect.command] = C_Spell.GetSpellName(aspect.ranks[1]) or aspect.key
end

function addon.FindLearnedRanks()
    local byName, byID, priority, learned = {}, {}, {}, {}
    for _, aspect in ipairs(addon.aspects) do
        local name = C_Spell.GetSpellName(aspect.ranks[1])
        if name then byName[name] = aspect end
        for rank, id in ipairs(aspect.ranks) do
            byID[id], priority[id] = aspect, rank
        end
    end
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
        if info then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local entry = C_SpellBook.GetSpellBookItemInfo(slot, Enum.SpellBookSpellBank.Player)
                if entry and entry.itemType == Enum.SpellBookItemType.Spell and not entry.isOffSpec then
                    local id = entry.spellID
                    local aspect = byID[id] or byName[entry.name]
                    if id and aspect then
                        local previous = learned[aspect]
                        if not previous or (priority[id] or math.huge) >= (priority[previous] or math.huge) then
                            learned[aspect] = id
                        end
                    end
                end
            end
        end
    end
    return learned
end

local function hasOwnAura(id)
    local aura = C_UnitAuras.GetPlayerAuraBySpellID(id)
    return not issecretvalue(aura) and aura and not issecretvalue(aura.sourceUnit) and aura.sourceUnit == "player"
end

function addon.RefreshActive()
    if HunterAspectBarDB.indicator == "icon" then return end -- Blizzard drives the marker's aura slot.
    local form = GetShapeshiftForm()
    local formName
    if form and form > 0 then
        local _, _, _, id = GetShapeshiftFormInfo(form)
        if id then formName = C_Spell.GetSpellName(id) end
    end
    for _, aspect in ipairs(addon.aspects) do
        local button = aspect.button
        if button and button.spellID then
            local active = formName == C_Spell.GetSpellName(button.spellID) and formName ~= nil
            active = active or hasOwnAura(button.spellID)
            if not active then
                for _, id in ipairs(aspect.ranks) do
                    if id ~= button.spellID and hasOwnAura(id) then
                        active = true
                        break
                    end
                end
            end
            local style = HunterAspectBarDB.indicator
            if addon.visuals then
                button.active:Hide()
                addon.visuals.IconTileState(button.tile, active and "active" or "inactive", style == "gray" and not active)
            else
                button.active:SetShown(style == "border" and not not active)
                button.icon:SetDesaturated(style == "gray" and not active)
            end
        end
    end
end

function addon.SetIndicator(style)
    HunterAspectBarDB.indicator = style
    for _, aspect in ipairs(addon.aspects) do
        local button = aspect.button
        button.marker:SetShown(style == "icon")
        button.active:Hide()
        button.icon:SetDesaturated(false)
        if addon.visuals and style == "icon" then
            addon.visuals.IconTileState(button.tile, "inactive", false)
        end
    end
    addon.RefreshActive()
end
