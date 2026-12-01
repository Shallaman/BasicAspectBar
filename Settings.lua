local _, addon = ...

function addon.CreateSettings()
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Hunter Aspect Bar")

    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    help:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
    help:SetJustifyH("LEFT")
    help:SetText("Drag the handle in Edit Mode, or unlock the bar here.\nBind learned Aspects in Quick Keybind Mode or under Key Bindings.")

    local unlock = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    unlock:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 0, -16)
    local label = unlock:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", unlock, "RIGHT", 2, 0)
    label:SetText("Unlock bar")
    unlock:SetScript("OnClick", function(self) addon.SetUnlocked(self:GetChecked()) end)

    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(130, 24)
    reset:SetPoint("TOPLEFT", unlock, "BOTTOMLEFT", 0, -8)
    reset:SetText("Reset position")
    reset:SetScript("OnClick", addon.ResetPosition)

    local indicatorLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    indicatorLabel:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", 0, -20)
    indicatorLabel:SetText("Active Aspect indicator")
    local indicator = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    indicator:SetPoint("LEFT", indicatorLabel, "RIGHT", 12, 0)
    indicator:SetWidth(200)
    indicator:SetupMenu(function(_, menu)
        local function addStyle(key, text)
            menu:CreateRadio(text, function() return HunterAspectBarDB.indicator == key end, function()
                HunterAspectBarDB.indicator = key
                addon.RefreshActive()
            end)
        end
        addStyle("icon", "Active aura icon")
        addStyle("border", "Gold border")
        addStyle("gray", "Gray out inactive Aspects")
    end)

    local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetPoint("TOPLEFT", indicatorLabel, "BOTTOMLEFT", 0, -20)
    heading:SetText("Aspect order (left to right)")
    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -6)
    hint:SetText("Drag an Aspect name to reorder the bar.")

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
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "Hunter Aspect Bar"))
end
