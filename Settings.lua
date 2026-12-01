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

    local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", 0, -20)
    heading:SetText("Aspect order (left to right)")

    local rows = {}
    local function refresh()
        local enabled = not InCombatLockdown()
        reset:SetEnabled(enabled)
        unlock:SetEnabled(enabled)
        for i, row in ipairs(rows) do
            local aspect = addon.aspects[i]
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
        local name = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        name:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -14 - (i - 1) * 26)
        local up = orderButton(i, -1, "Up")
        up:SetPoint("LEFT", name, "LEFT", 210, 0)
        local down = orderButton(i, 1, "Down")
        down:SetPoint("LEFT", up, "RIGHT", 4, 0)
        rows[i] = { name = name, up = up, down = down }
    end
    panel:SetScript("OnShow", refresh)
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    panel:SetScript("OnEvent", refresh)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "Hunter Aspect Bar"))
end
