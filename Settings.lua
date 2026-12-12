local _, addon = ...

function addon.CreateSettings()
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Basic Aspect Bar")

    local unlock = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    unlock:SetPoint("TOPRIGHT", -110, -12)
    local label = unlock:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", unlock, "RIGHT", 2, 0)
    label:SetText("Unlock bar")
    unlock:SetScript("OnClick", function(self) addon.SetUnlocked(self:GetChecked()) end)

    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(130, 24)
    reset:SetPoint("TOPLEFT", 16, -220)
    reset:SetText("Reset position")
    reset:SetScript("OnClick", addon.ResetPosition)
    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", 0, -8)
    help:SetText("Bind Aspects using Quick Keybind or the Key Bindings screen.")

    local display = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    display:SetPoint("TOPLEFT", 16, -54)
    display:SetText("Display")
    local indicatorLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    indicatorLabel:SetPoint("TOPLEFT", 16, -84)
    indicatorLabel:SetText("Active Aspect indicator")
    local indicator = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    indicator:SetPoint("TOPLEFT", 16, -104)
    indicator:SetWidth(200)
    local sample = CreateFrame("Frame", nil, panel)
    sample:SetSize(34, 34)
    sample:SetPoint("TOPLEFT", 20, -140)
    local sampleIcon = sample:CreateTexture(nil, "ARTWORK")
    sampleIcon:SetAllPoints()
    local sampleAura = sample:CreateTexture(nil, "ARTWORK", nil, 1)
    sampleAura:SetAllPoints()
    sampleAura:SetTexture("Interface\\Icons\\Spell_Nature_WispSplode")
    sampleAura:SetTexCoord(.07, .93, .07, .93)
    local sampleBorder = sample:CreateTexture(nil, "OVERLAY")
    sampleBorder:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    sampleBorder:SetBlendMode("ADD")
    sampleBorder:SetVertexColor(1, .82, .15)
    sampleBorder:SetPoint("CENTER")
    sampleBorder:SetSize(56, 56)
    local inactive = sample:CreateTexture(nil, "ARTWORK")
    inactive:SetSize(34, 34)
    inactive:SetPoint("LEFT", sample, "RIGHT", 8, 0)
    local function refreshSample()
        local texture = C_Spell.GetSpellTexture(addon.aspects[1].ranks[1])
        sampleIcon:SetTexture(texture)
        inactive:SetTexture(texture)
        sampleAura:SetShown(HunterAspectBarDB.indicator == "icon")
        sampleBorder:SetShown(HunterAspectBarDB.indicator == "border")
        inactive:SetDesaturated(HunterAspectBarDB.indicator == "gray")
    end
    indicator:SetupMenu(function(_, menu)
        local function addStyle(key, text)
            menu:CreateRadio(text, function() return HunterAspectBarDB.indicator == key end, function()
                addon.SetIndicator(key)
                refreshSample()
            end)
        end
        addStyle("icon", "Active aura icon")
        addStyle("border", "Gold border")
        addStyle("gray", "Gray out inactive Aspects")
    end)

    local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetPoint("TOPLEFT", 16, -270)
    heading:SetText("Aspect order")
    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    hint:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -6)
    hint:SetText("Drag an Aspect to change its left-to-right order.")

    local rows = {}
    local draggedIndex
    local marker = panel:CreateTexture(nil, "OVERLAY")
    marker:SetColorTexture(1, .82, 0)
    marker:SetSize(204, 2)
    marker:Hide()

    local function hoveredRow()
        for i, row in ipairs(rows) do
            if row.frame:IsMouseOver() then return i end
        end
    end

    local function updateMarker()
        local target = hoveredRow()
        if not target or target == draggedIndex then
            marker:Hide()
            return
        end
        local edge = target < draggedIndex and "TOPLEFT" or "BOTTOMLEFT"
        marker:ClearAllPoints()
        marker:SetPoint("LEFT", rows[target].frame, edge)
        marker:Show()
    end

    local function cancelDrag()
        if draggedIndex then rows[draggedIndex].frame:SetAlpha(1) end
        draggedIndex = nil
        panel:SetScript("OnUpdate", nil)
        marker:Hide()
    end

    local function refresh()
        local enabled = not InCombatLockdown()
        if not enabled then cancelDrag() end
        reset:SetEnabled(enabled)
        unlock:SetEnabled(enabled)
        refreshSample()
        for i, row in ipairs(rows) do
            local aspect = addon.aspects[i]
            row.icon:SetTexture(C_Spell.GetSpellTexture(aspect.ranks[1]))
            row.name:SetText(C_Spell.GetSpellName(aspect.ranks[1]) or aspect.key)
            row.up:SetEnabled(enabled and i > 1)
            row.down:SetEnabled(enabled and i < #rows)
        end
    end

    local function orderButton(index, offset, text)
        local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        button:SetSize(55, 22)
        button:SetText(text)
        button:SetScript("OnClick", function()
            addon.MoveAspect(index, offset)
            refresh()
        end)
        return button
    end

    for i = 1, #addon.aspects do
        local frame = CreateFrame("Frame", nil, panel)
        frame:SetSize(204, 26)
        frame:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -6 - (i - 1) * 26)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        local icon = frame:CreateTexture(nil, "ARTWORK")
        icon:SetSize(20, 20)
        icon:SetPoint("LEFT", 2, 0)
        icon:SetTexCoord(.07, .93, .07, .93)
        local name = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        name:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        frame:SetScript("OnDragStart", function()
            if InCombatLockdown() then return end
            draggedIndex = i
            frame:SetAlpha(.5)
            panel:SetScript("OnUpdate", updateMarker)
        end)
        frame:SetScript("OnDragStop", function()
            if draggedIndex ~= i then return end
            local target = hoveredRow()
            cancelDrag()
            if target then
                addon.MoveAspect(i, target - i)
                refresh()
            end
        end)
        local up = orderButton(i, -1, "Up")
        up:SetPoint("LEFT", frame, "RIGHT", 8, 0)
        local down = orderButton(i, 1, "Down")
        down:SetPoint("LEFT", up, "RIGHT", 4, 0)
        rows[i] = { frame = frame, icon = icon, name = name, up = up, down = down }
    end
    panel:SetScript("OnShow", refresh)
    panel:SetScript("OnHide", cancelDrag)
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    panel:SetScript("OnEvent", refresh)
    local hub = BasicSeriesSettings
    if not (type(hub) == "table" and hub.version == 1 and type(hub.RegisterPanel) == "function"
        and hub.RegisterPanel("HunterAspectBar", panel, "Basic Aspect Bar")) then
        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "Basic Aspect Bar"))
    end
end
