local _, addon = ...
if select(2, UnitClass("player")) ~= "HUNTER" then return end

local size, gap = 34, 3
local bar = CreateFrame("Frame", nil, UIParent)
bar:SetSize(size, size)
bar:SetMovable(true)
bar:SetClampedToScreen(true)
bar:SetDontSavePosition(true)

local handle = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
handle:SetSize(150, 22)
handle:SetPoint("BOTTOM", bar, "TOP", 0, 3)
handle:SetText("Drag Basic Aspect Bar")
handle:RegisterForDrag("LeftButton")
handle:Hide()

local editing, unlocked, dragging, altDragging, quickBinding = false, false, false, false, false
local initialized, pending = false, false

local function resolveVisuals()
    local v, hub = BasicSeriesVisuals, BasicSeriesSettings
    if type(v) == "table" and v.version == 1 and type(v.IconTile) == "function" and type(v.IconTileState) == "function"
        and not (type(hub) == "table" and hub.version == 1 and type(hub.IsBasiclyEnabled) == "function" and hub.IsBasiclyEnabled() == false) then
        addon.visuals = v
    end
end

local function stopDrag()
    if not dragging then return end
    dragging = false
    altDragging = false
    bar:StopMovingOrSizing()
    local x, y = bar:GetCenter()
    local cx, cy = UIParent:GetCenter()
    HunterAspectBarDB.x, HunterAspectBarDB.y = x - cx, y - cy
end

local function beginAltDrag()
    if IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown() and not InCombatLockdown() and not quickBinding then
        bar:StartMoving()
        dragging, altDragging = true, true
    end
end
local function updateHandle()
    local movable = (editing or unlocked) and not InCombatLockdown() and not quickBinding
    if not movable and (not altDragging or InCombatLockdown() or quickBinding) then stopDrag() end
    handle:SetShown(movable)
end

handle:SetScript("OnDragStart", function()
    if not InCombatLockdown() then
        bar:StartMoving()
        dragging, altDragging = true, false
    end
end)
handle:SetScript("OnDragStop", stopDrag)

function addon.SetUnlocked(value)
    unlocked = value
    updateHandle()
end

local function applyPosition()
    bar:ClearAllPoints()
    bar:SetPoint("CENTER", UIParent, "CENTER", HunterAspectBarDB.x or 0, HunterAspectBarDB.y or -160)
end

function addon.ResetPosition()
    if InCombatLockdown() then return end
    stopDrag()
    HunterAspectBarDB.x, HunterAspectBarDB.y = nil, nil
    applyPosition()
end

local function refreshKeys()
    for _, aspect in ipairs(addon.aspects) do
        local key = GetBindingKey(aspect.command)
        local text = key and GetBindingText(key, "KEY_", 1) or ""
        aspect.button.keyText:SetText(text)
        if aspect.button.keyBacking then aspect.button.keyBacking:SetShown(text ~= "") end
    end
end

-- A separate hover surface consumes clicks while binding. Normal play always
-- goes through the secure spell button, including clicks from Bindings.xml.
local function setQuickBinding(enabled)
    quickBinding = enabled
    for _, aspect in ipairs(addon.aspects) do
        local button = aspect.button
        if enabled and not button.bindOverlay and QuickKeybindButtonTemplateMixin then
            local overlay = CreateFrame("Button", nil, button, "QuickKeybindButtonTemplate")
            overlay.commandName = aspect.command
            overlay:SetAllPoints()
            overlay:RegisterForClicks("AnyUp")
            overlay.QuickKeybindHighlightTexture:SetAllPoints()
            overlay:DoModeChange(true)
            button.bindOverlay = overlay
        end
        if button.bindOverlay then button.bindOverlay:SetShown(enabled) end
    end
    updateHandle()
end

local function createAuraMarker(button, aspect)
    local marker = CreateFrame("AuraContainer", nil, button, "CustomAuraContainerTemplate")
    marker:SetAllPoints()
    marker:EnableMouse(false)
    marker:SetEditModePreviewEnabled(false)
    local ids = {}
    for _, id in ipairs(aspect.ranks) do ids[id] = true end
    button.markerSpellIDs = ids
    marker:AddAuraSlot("aspect", "HELPFUL|PLAYER", {
        candidateFilters = { includeSpellIDs = ids },
        initializeFrame = function(slot)
            slot:SetAllPoints(marker)
            slot:EnableMouse(false)
            local icon = slot:CreateTexture(nil, "ARTWORK")
            icon:SetAllPoints()
            icon:SetTexture("Interface\\Icons\\Spell_Nature_WispSplode")
            icon:SetTexCoord(.07, .93, .07, .93)
        end,
    })
    marker:SetUnit("player")
    marker:SetEnabled(true)
    marker:SetShown(HunterAspectBarDB.indicator == "icon")
    return marker
end

local function createButton(aspect)
    local button = CreateFrame("Button", aspect.buttonName, bar, "SecureActionButtonTemplate")
    aspect.button = button
    button:SetSize(size, size)
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", beginAltDrag)
    button:SetScript("OnDragStop", stopDrag)
    button:SetAttribute("type1", "spell")
    button:SetAttribute("alt-type1", "")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(.07, .93, .07, .93)
    if addon.visuals then
        button.tile = addon.visuals.IconTile(button, button.icon)
        addon.visuals.IconTileState(button.tile, "inactive", false)
    end
    button.marker = createAuraMarker(button, aspect)
    button.active = button:CreateTexture(nil, "OVERLAY")
    button.active:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    button.active:SetBlendMode("ADD")
    button.active:SetVertexColor(1, .82, .15)
    button.active:SetPoint("CENTER")
    button.active:SetSize(size * 1.65, size * 1.65)
    button.active:Hide()
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    local keyLayer = CreateFrame("Frame", nil, button)
    keyLayer:SetAllPoints()
    keyLayer:SetFrameLevel(button.marker:GetFrameLevel() + 5)
    button.keyText = keyLayer:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.keyText:SetPoint("TOPRIGHT", -1, -1)
    local font, fontSize = button.keyText:GetFont()
    if font and fontSize then button.keyText:SetFont(font, fontSize, "OUTLINE") end
    if addon.visuals and type(addon.visuals.AddTextBacking) == "function" then
        button.keyBacking = addon.visuals.AddTextBacking(button.keyText)
    end
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(self.spellID)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:Hide()
end

local function refreshSpells()
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = false
    local learned = addon.FindLearnedRanks()
    local count = 0
    for _, aspect in ipairs(addon.aspects) do
        local button, id = aspect.button, learned[aspect]
        button.spellID = id
        button:SetAttribute("spell", id)
        if id then
            if not button.markerSpellIDs[id] then
                button.markerSpellIDs[id] = true
                button.marker:SetAuraSlotCandidateFilters("aspect", { includeSpellIDs = button.markerSpellIDs })
            end
            button.icon:SetTexture(C_Spell.GetSpellTexture(id))
            button:ClearAllPoints()
            button:SetPoint("LEFT", bar, "LEFT", count * (size + gap), 0)
            count = count + 1
        end
        button:SetShown(id ~= nil)
        if id and HunterAspectBarDB.indicator == "icon" then button.marker:UpdateAllAuras() end
    end
    bar:SetWidth(math.max(size, count * (size + gap) - gap))
    addon.RefreshActive()
end

local function restoreOrder()
    local saved = HunterAspectBarDB.order
    if type(saved) ~= "table" then return end

    local remaining, ordered = {}, {}
    for _, aspect in ipairs(addon.aspects) do remaining[aspect.key] = aspect end
    for _, key in ipairs(saved) do
        if remaining[key] then
            ordered[#ordered + 1] = remaining[key]
            remaining[key] = nil
        end
    end
    for _, aspect in ipairs(addon.aspects) do
        if remaining[aspect.key] then ordered[#ordered + 1] = aspect end
    end
    addon.aspects = ordered
end

function addon.MoveAspect(index, offset)
    if InCombatLockdown() then return end
    local aspects, target = addon.aspects, index + offset
    if index == target or not aspects[index] or not aspects[target] then return end
    table.insert(aspects, target, table.remove(aspects, index))
    local order = {}
    for i, aspect in ipairs(aspects) do order[i] = aspect.key end
    HunterAspectBarDB.order = order
    refreshSpells()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
local function initialize()
    if InCombatLockdown() then return end
    HunterAspectBarDB = type(HunterAspectBarDB) == "table" and HunterAspectBarDB or {}
    if HunterAspectBarDB.indicator ~= "border" and HunterAspectBarDB.indicator ~= "gray" then
        HunterAspectBarDB.indicator = "icon"
    end
    restoreOrder()
    applyPosition()
    resolveVisuals()
    for _, aspect in ipairs(addon.aspects) do createButton(aspect) end
    EventRegistry:RegisterCallback("EditMode.Enter", function() editing = true; updateHandle() end, bar)
    EventRegistry:RegisterCallback("EditMode.Exit", function() editing = false; updateHandle() end, bar)
    EventRegistry:RegisterCallback("QuickKeybindFrame.QuickKeybindModeEnabled", function() setQuickBinding(true) end, bar)
    EventRegistry:RegisterCallback("QuickKeybindFrame.QuickKeybindModeDisabled", function() setQuickBinding(false) end, bar)
    events:RegisterUnitEvent("UNIT_AURA", "player")
    for _, event in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_BINDINGS", "SPELLS_CHANGED",
        "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED" }) do
        events:RegisterEvent(event)
    end
    initialized = true
    addon.CreateSettings()
    refreshSpells()
    refreshKeys()
end

events:SetScript("OnEvent", function(_, event)
    if not initialized then
        initialize()
    elseif event == "UNIT_AURA" or event == "UPDATE_SHAPESHIFT_FORM" then
        addon.RefreshActive()
    elseif event == "UPDATE_BINDINGS" then
        refreshKeys()
    elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
        updateHandle()
        if pending and event == "PLAYER_REGEN_ENABLED" then refreshSpells() end
    else
        refreshSpells()
    end
end)
