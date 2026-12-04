local addonName = ...
local db
local hookInstalled = false
local savedSettingLoaded
local hiddenCount = 0
local hideErrors = 0

local function Say(message)
    print("HidePortraitCombatText: " .. message)
end

local function GetPortraitText()
    local player = PlayerFrame
    local content = player and player.PlayerFrameContent
    local main = content and content.PlayerFrameContentMain
    local indicator = main and main.HitIndicator
    local text = indicator and indicator.HitText

    -- Confirm this is the exact FontString bound by CombatFeedback_Initialize.
    if text and text == player.feedbackText and not text:IsForbidden() and text:IsObjectType("FontString") then
        return text
    end
end

local function HidePortraitText()
    local text = GetPortraitText()
    if text and text:IsShown() then
        -- Leave the secure player frame and native feedback handler alone.
        if pcall(text.Hide, text) then
            hiddenCount = hiddenCount + 1
        else
            hideErrors = hideErrors + 1
        end
    end
end

local function AfterCombatFeedback(frame)
    if db.enabled and frame == PlayerFrame then
        HidePortraitText()
    end
end

local function Apply()
    if not hookInstalled and type(CombatFeedback_OnCombatEvent) == "function" and type(hooksecurefunc) == "function" then
        hookInstalled = pcall(hooksecurefunc, "CombatFeedback_OnCombatEvent", AfterCombatFeedback)
    end

    if hookInstalled and db.enabled then
        HidePortraitText()
    end
end

local function Debug()
    local version, build, _, interface = GetBuildInfo()
    Say(("version %s, build %s, TOC %s; enabled: %s; saved setting read at load: %s")
        :format(version, build, interface, tostring(db.enabled), tostring(savedSettingLoaded)))
    Say(("secure hook: %s; native portrait FontString: %s; hidden this session: %d; hide errors: %d")
        :format(tostring(hookInstalled), tostring(GetPortraitText() ~= nil), hiddenCount, hideErrors))
end

local function HandleCommand(input)
    local command = input:match("^%s*(.-)%s*$"):lower()
    if command == "on" or command == "off" then
        db.enabled = command == "on"
        Apply()
        Say(db.enabled and "Portrait combat text suppression enabled." or "Native portrait combat text restored for new hits.")
    elseif command == "debug" then
        Debug()
    else
        Say("Usage: /hpct on | off | debug")
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= addonName then
            return
        end

        self:UnregisterEvent("ADDON_LOADED")
        db = type(HidePortraitCombatTextDB) == "table" and HidePortraitCombatTextDB or {}
        savedSettingLoaded = type(db.enabled) == "boolean"
        if not savedSettingLoaded then
            db.enabled = true
        end
        HidePortraitCombatTextDB = db

        SLASH_HIDEPORTRAITCOMBATTEXT1 = "/hpct"
        SlashCmdList.HIDEPORTRAITCOMBATTEXT = HandleCommand
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
    end

    Apply()
end)
