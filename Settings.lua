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

    local function refresh()
        local enabled = not InCombatLockdown()
        reset:SetEnabled(enabled)
        unlock:SetEnabled(enabled)
    end
    panel:SetScript("OnShow", refresh)
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    panel:SetScript("OnEvent", refresh)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "Hunter Aspect Bar"))
end
