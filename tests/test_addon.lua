local function NewPortrait(objectType)
    local text = { shown = false }
    function text:IsForbidden() return self.forbidden end
    function text.IsObjectType(_, kind) return kind == objectType end
    function text:IsShown() return self.shown end
    function text:Hide()
        assert(not self.rejectHide, "mock protected region")
        self.shown = false
    end

    local frame = {
        feedbackText = text,
        PlayerFrameContent = {
            PlayerFrameContentMain = { HitIndicator = { HitText = text } },
        },
    }
    setmetatable(frame, {
        __newindex = function() error("addon tried to modify a unit frame") end,
    })
    return frame
end

local function NewSession(saved, lateLoad)
    local events, chat, hooks = {}, {}, 0
    local eventHandler
    local env
    local function NativeFeedback(frame, action, flags)
        frame.feedbackText.lastAction = action
        frame.feedbackText.lastFlags = flags
        frame.feedbackText.shown = true
    end
    env = setmetatable({
        HidePortraitCombatTextDB = saved,
        PlayerFrame = not lateLoad and NewPortrait("FontString") or nil,
        CombatFeedback_OnCombatEvent = not lateLoad and NativeFeedback or nil,
        SlashCmdList = {},
        GetBuildInfo = function() return "1.60.1", "71139", "Nov 25 2026", 16001 end,
        print = function(message) chat[#chat + 1] = message end,
        CreateFrame = function(kind)
            assert(kind == "Frame", "expected a private event frame")
            return {
                RegisterEvent = function(_, event)
                    assert(event == "ADDON_LOADED" or event == "PLAYER_ENTERING_WORLD")
                    events[event] = true
                end,
                UnregisterEvent = function(_, event) events[event] = nil end,
                SetScript = function(self, script, handler)
                    assert(script == "OnEvent", "expected event-driven addon")
                    eventHandler = function(event, ...) handler(self, event, ...) end
                end,
            }
        end,
        hooksecurefunc = function(name, callback)
            assert(name == "CombatFeedback_OnCombatEvent")
            assert(hooks == 0, "addon installed more than one hook")
            hooks = hooks + 1
            local original = assert(env[name])
            env[name] = function(...)
                original(...)
                callback(...)
            end
        end,
    }, { __index = _G })

    local addon = assert(loadfile("HidePortraitCombatText.lua"))
    setfenv(addon, env)
    addon("HidePortraitCombatText")
    eventHandler("ADDON_LOADED", "AnotherAddon")
    assert(not env.SlashCmdList.HIDEPORTRAITCOMBATTEXT, "initialized before SavedVariables")
    eventHandler("ADDON_LOADED", "HidePortraitCombatText")
    assert(not events.ADDON_LOADED and events.PLAYER_ENTERING_WORLD)
    assert(env.SLASH_HIDEPORTRAITCOMBATTEXT1 == "/hpct")
    return env, chat, function()
        if lateLoad then
            env.PlayerFrame = NewPortrait("FontString")
            env.CombatFeedback_OnCombatEvent = NativeFeedback
            lateLoad = false
        end
        eventHandler("PLAYER_ENTERING_WORLD")
    end
end

local env, chat, enterWorld = NewSession()
local command = env.SlashCmdList.HIDEPORTRAITCOMBATTEXT
local player, target = env.PlayerFrame, NewPortrait("FontString")
assert(env.HidePortraitCombatTextDB.enabled, "must default to enabled")
for _, action in ipairs({ "WOUND", "HEAL", "MISS", "DODGE", "PARRY", "ABSORB", "IMMUNE", "ENERGIZE" }) do
    env.CombatFeedback_OnCombatEvent(player, action)
    assert(not player.feedbackText.shown, action .. " reached the portrait")
    assert(player.feedbackText.lastAction == action, "native feedback handler did not run")
end
env.CombatFeedback_OnCombatEvent(player, "WOUND", "CRITICAL")
assert(not player.feedbackText.shown and player.feedbackText.lastFlags == "CRITICAL")
env.CombatFeedback_OnCombatEvent(target, "WOUND")
assert(target.feedbackText.shown, "non-player feedback was hidden")

-- The same player frame can be retained by Edit Mode, and later native
-- feedback must also resolve a replaced PlayerFrame/FontString.
enterWorld()
env.PlayerFrame = NewPortrait("FontString")
player = env.PlayerFrame
env.CombatFeedback_OnCombatEvent(player, "WOUND")
assert(not player.feedbackText.shown)
command("  OFF  ")
env.CombatFeedback_OnCombatEvent(player, "WOUND")
assert(player.feedbackText.shown and env.HidePortraitCombatTextDB.enabled == false)
command("on")
assert(not player.feedbackText.shown, "enabling must clear visible feedback")
command("help")
assert(chat[#chat]:find("Usage:", 1, true))

local otherText = NewPortrait("FontString").feedbackText
player.feedbackText = otherText
env.CombatFeedback_OnCombatEvent(player, "WOUND")
assert(otherText.shown, "unrecognized feedback region was hidden")
env.PlayerFrame = NewPortrait("Frame")
env.CombatFeedback_OnCombatEvent(env.PlayerFrame, "DODGE")
assert(env.PlayerFrame.feedbackText.shown, "a non-FontString was modified")
env.PlayerFrame = NewPortrait("FontString")
env.PlayerFrame.feedbackText.forbidden = true
env.CombatFeedback_OnCombatEvent(env.PlayerFrame, "HEAL")
assert(env.PlayerFrame.feedbackText.shown, "forbidden text was modified")
env.PlayerFrame.feedbackText.forbidden = false
env.PlayerFrame.feedbackText.rejectHide = true
env.CombatFeedback_OnCombatEvent(env.PlayerFrame, "HEAL")
assert(env.PlayerFrame.feedbackText.shown)
command("debug")
assert(chat[#chat - 1]:find("build 71139, TOC 16001", 1, true))
assert(chat[#chat - 1]:find("saved setting read at load: false", 1, true))
assert(chat[#chat]:find("hide errors: 1", 1, true))
assert(chat[#chat]:find("hidden this session: 11", 1, true))

command("off")
local reloaded, reloadChat = NewSession({ enabled = env.HidePortraitCombatTextDB.enabled })
reloaded.CombatFeedback_OnCombatEvent(reloaded.PlayerFrame, "HEAL")
assert(reloaded.PlayerFrame.feedbackText.shown, "saved off preference was lost across load")
reloaded.SlashCmdList.HIDEPORTRAITCOMBATTEXT("debug")
assert(reloadChat[#reloadChat - 1]:find("saved setting read at load: true", 1, true))

local late, lateChat, lateEnter = NewSession("invalid settings", true)
late.SlashCmdList.HIDEPORTRAITCOMBATTEXT("debug")
assert(lateChat[#lateChat]:find("secure hook: false; native portrait FontString: false", 1, true))
assert(late.HidePortraitCombatTextDB.enabled, "invalid settings must be repaired")
lateEnter()
late.CombatFeedback_OnCombatEvent(late.PlayerFrame, "HEAL")
assert(not late.PlayerFrame.feedbackText.shown, "late Blizzard initialization was missed")

print("Addon tests passed")
