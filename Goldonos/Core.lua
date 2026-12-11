-- Goldonos 0.1.2-dev: read-only diagnostic preview.
-- Complete source: https://github.com/petr-kloucek/Goldonos
-- No auction queries, protected actions, external requests or automation.
local ADDON, ns = ...
local VERSION = "0.1.2-dev"
local SOURCE = "https://github.com/petr-kloucek/Goldonos"
local eventFrame = CreateFrame("Frame")
local panel
local counterState = "not initialized"
local function available(root, member)
    return type(root) == "table" and type(root[member]) == "function"
end
local function diagnosticText()
    local version, build, _, interface = GetBuildInfo()
    local rows = {
        "Goldonos " .. VERSION,
        "Client: " .. tostring(version) .. " / " .. tostring(build),
        "Interface: " .. tostring(interface),
        "SavedVariables: " .. (type(GoldonosDB) == "table" and "loaded" or "unavailable"),
        "Load counter: " .. tostring(type(GoldonosDB) == "table" and GoldonosDB.loads or "?"),
        "Counter source: " .. counterState,
    }
    local probes = {
        {"TradeSkillUI.GetAllRecipeIDs", C_TradeSkillUI, "GetAllRecipeIDs"},
        {"Container.GetContainerNumSlots", C_Container, "GetContainerNumSlots"},
        {"Item.GetItemInfo", C_Item, "GetItemInfo"},
        {"AuctionHouse.SendSearchQuery", C_AuctionHouse, "SendSearchQuery"},
        {"AuctionHouse.ReplicateItems", C_AuctionHouse, "ReplicateItems"},
        {"GetInboxInvoiceInfo", _G, "GetInboxInvoiceInfo"},
    }
    for _, probe in ipairs(probes) do
        rows[#rows + 1] = probe[1] .. ": " ..
            (available(probe[2], probe[3]) and "present" or "missing")
    end
    rows[#rows + 1] = "Presence only; functions above are not called."
    return table.concat(rows, "\n")
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON then return end
    if GoldonosDB == nil then
        GoldonosDB = {schema = 1, loads = 0}
        counterState = "new (no previous table)"
    elseif type(GoldonosDB) == "table" and GoldonosDB.schema == 1 and type(GoldonosDB.loads) == "number" then
        counterState = "existing table"
    else
        counterState = "unknown schema; not reset"
    end
    if type(GoldonosDB) == "table" and GoldonosDB.schema == 1
        and type(GoldonosDB.loads) == "number" then
        GoldonosDB.loads = GoldonosDB.loads + 1
    end
    self:UnregisterEvent("ADDON_LOADED")
end)

local function openPanel()
    if not panel then
        panel = CreateFrame("Frame", nil, UIParent)
        panel:SetSize(480, 375)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:EnableMouse(true)
        panel:SetMovable(true)
        panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart", panel.StartMoving)
        panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
        local bg = panel:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.06, 0.07, 0.09, 0.97)
        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 18, -16)
        title:SetText("Goldonos | Diagnostics")
        local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        close:SetScript("OnClick", function() panel:Hide() end)
        local body = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        body:SetPoint("TOPLEFT", 18, -50)
        body:SetWidth(440)
        body:SetJustifyH("LEFT")
        body:SetJustifyV("TOP")
        panel.body = body
        if ns and ns.openTracker then
            local back=CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
            back:SetSize(95,25)
            back:SetPoint("BOTTOMRIGHT",-18,76)
            back:SetText("Back")
            back:SetScript("OnClick",function() panel:Hide(); ns.openTracker() end)
        end
        local label = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("BOTTOMLEFT", 18, 54)
        label:SetText("Source code / project website (copy link)")
        local link = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
        link:SetSize(426, 24)
        link:SetPoint("BOTTOMLEFT", 22, 22)
        link:SetAutoFocus(false)
        link:SetText(SOURCE)
        link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        link:SetScript("OnEditFocusLost", function(self) self:SetText(SOURCE) end)
    end
    panel.body:SetText(diagnosticText())
    panel:Show()
end

if ns then ns.closeDiagnostics=function() if panel then panel:Hide() end end end
SLASH_GOLDONOS1 = "/goldonos"
SlashCmdList["GOLDONOS"] = openPanel
