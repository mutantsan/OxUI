-- OxUI Chat
--
-- Opinionated tab layout, built from Blizzard's own chat windows so menus,
-- settings and tab flashing keep working:
--
--   [scroll] General   everything else: say, yell, emotes, channels, loot, system
--   [swords] Combat    Blizzard's combat log
--   [tabard] Guild     guild, officer
--   [banner] Group     party, raid, raid warnings, instance
--   [letter] Whispers  whispers and Battle.net whispers
--   [book]   Logs      everything the game reports (loot, money, XP, system, NPCs),
--                      none of the people talking
--
-- Tabs show an icon instead of a name (hover for the name). Unselected tabs are
-- greyed; one with a new whisper gets its color back and pulses in the accent color until opened.
-- Windows get a dark leather-brown background that fits the gold border, and a
-- button in the bottom-left corner of the screen hides and shows the whole chat.
-- All of it is applied once per character;
-- "Rebuild chat tabs" in the settings does it again.

local _, A = ...

local ALPHA    = 0.45
local TAB_W    = 38
local ICON_SZ  = 18

local GUILD   = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" }
local GROUP   = { "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
                  "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER" }
local WHISPER = { "WHISPER", "BN_WHISPER" }

-- Windows we create, in tab order. `key` identifies them across renames.
local WINDOWS = {
	{ key = "guild",   name = "Guild",    groups = GUILD },
	{ key = "group",   name = "Group",    groups = GROUP },
	{ key = "whisper", name = "Whispers", groups = WHISPER },
}

local ICONS = {
	general = "Interface\\Icons\\INV_Scroll_03",
	combat  = "Interface\\Icons\\Ability_DualWield",
	guild   = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
	group   = "Interface\\Icons\\Spell_Holy_PrayerOfFortitude",
	whisper = "Interface\\Icons\\INV_Letter_15",
	meter   = "Interface\\Icons\\INV_Sword_04",
	logs    = "Interface\\Icons\\INV_Misc_Book_09",
	map     = "Interface\\Icons\\INV_Misc_Map_01",
	luaerrors = "Interface\\Icons\\INV_Misc_Bomb_04",   -- the bug grabber's tab (ErrorChat.lua)
}

-- Logs: everything the game reports, none of the people talking.
local LOGS = {
	"SYSTEM", "ERRORS", "IGNORED", "LOOT", "MONEY", "CURRENCY", "SKILL", "OPENING",
	"COMBAT_XP_GAIN", "COMBAT_HONOR_GAIN", "COMBAT_FACTION_CHANGE", "COMBAT_MISC_INFO",
	"ACHIEVEMENT", "GUILD_ACHIEVEMENT", "PET_INFO", "TARGETICONS", "PING",
	"BG_SYSTEM_NEUTRAL", "BG_SYSTEM_ALLIANCE", "BG_SYSTEM_HORDE",
	"MONSTER_SAY", "MONSTER_YELL", "MONSTER_EMOTE", "MONSTER_WHISPER",
	"MONSTER_BOSS_EMOTE", "MONSTER_BOSS_WHISPER", "RAID_BOSS_EMOTE", "RAID_BOSS_WHISPER",
}

---------------------------------------------------------------------------
-- Message group helpers (global functions in older clients, methods in newer)
---------------------------------------------------------------------------
local function addGroup(f, g)
	if ChatFrame_AddMessageGroup then ChatFrame_AddMessageGroup(f, g)
	elseif f.AddMessageGroup then f:AddMessageGroup(g) end
end
local function removeGroup(f, g)
	if ChatFrame_RemoveMessageGroup then ChatFrame_RemoveMessageGroup(f, g)
	elseif f.RemoveMessageGroup then f:RemoveMessageGroup(g) end
end
local function clearGroups(f)
	if ChatFrame_RemoveAllMessageGroups then ChatFrame_RemoveAllMessageGroups(f)
	elseif f.RemoveAllMessageGroups then f:RemoveAllMessageGroups() end
	if ChatFrame_RemoveAllChannels then ChatFrame_RemoveAllChannels(f)
	elseif f.RemoveAllChannels then f:RemoveAllChannels() end
end

local function isOpen(f)
	local n, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(f:GetID())
	return n and (shown or docked) and true or false
end

-- The window we made for this key, if it is still open.
local function keyedWindow(key)
	for fname, k in pairs(A.char.chatKeys) do
		local f = k == key and _G[fname]
		if f and isOpen(f) then return f end
	end
end

-- A window with our name that nobody recorded (OxUI's saved settings were lost, the
-- game's chat windows weren't). Only taken when it shows nothing but what ours
-- would: a window of the player's own with that name is left alone.
local function orphanWindow(name, groups)
	local ours = {}
	for _, g in ipairs(groups) do ours[g] = true end
	for i = 3, (NUM_CHAT_WINDOWS or 10) do
		local f = _G["ChatFrame" .. i]
		local n = GetChatWindowInfo(i)
		if f and n and n:lower() == name:lower() and isOpen(f) and not A.char.chatKeys[f:GetName()] then
			local same = select("#", GetChatWindowChannels(i)) == 0
			for _, g in ipairs({ GetChatWindowMessages(i) }) do same = same and ours[g] end
			if same then return f end
		end
	end
end

-- Returns the frame, and whether it is newly ours (nothing set up in it yet).
local function openWindow(key, name, groups)
	local f = keyedWindow(key)
	if f then return f, false end
	f = orphanWindow(name, groups) or FCF_OpenNewWindow(name, true)
	if not f then return end
	for fname, k in pairs(A.char.chatKeys) do
		if k == key then A.char.chatKeys[fname] = nil end   -- the one that's gone
	end
	A.char.chatKeys[f:GetName()] = key
	return f, true
end

-- A tab of ours the player closes stays closed (until "Rebuild chat tabs"), and its
-- window is no longer ours: the game may hand the same frame to a window of theirs.
local watchClose = false   -- set once our windows are up, not while the game restores them
if FCF_Close then
	hooksecurefunc("FCF_Close", function(frame, fallback)
		local f = fallback or frame
		local fname = watchClose and type(f) == "table" and f.GetName and f:GetName()
		local key = fname and A.char.chatKeys and A.char.chatKeys[fname]
		if not key then return end
		A.char.chatKeys[fname] = nil
		A.char.chatClosed = A.char.chatClosed or {}
		A.char.chatClosed[key] = true
		A.UndressChatTab(f)
	end)
end

-- A docked window for something that is not chat (the damage meter, errors) or that
-- the caller fills (Logs, with these groups): icon tab, remembered by key. Returns
-- the chat frame; nil when the player closed it.
function A.EnsureChatWindow(key, name, groups)
	if not FCF_OpenNewWindow then return end
	A.char.chatKeys = A.char.chatKeys or {}
	watchClose = true
	if A.char.chatClosed and A.char.chatClosed[key] then return end
	local f, new = openWindow(key, name, groups or {})
	if not f or not new then return f end
	clearGroups(f)
	if ChatFrame1 and FCF_SelectDockFrame then FCF_SelectDockFrame(ChatFrame1) end   -- a new window opens selected
	if A.db.modules.chat ~= false then   -- the bug grabber's tab comes here with Chat off too
		A.FrameChats()
		A.StyleChatTabs()
	end
	return f
end

---------------------------------------------------------------------------
-- Colors
---------------------------------------------------------------------------
function A.ApplyChat(force)
	if A.char.chatApplied and not force then return end
	if not FCF_SetWindowColor then return end
	local u = A.C.umber
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local cf = _G["ChatFrame" .. i]
		if cf then
			FCF_SetWindowColor(cf, u[1], u[2], u[3])
			if FCF_SetWindowAlpha then FCF_SetWindowAlpha(cf, ALPHA) end
		end
	end
	A.char.chatApplied = true
end

---------------------------------------------------------------------------
-- Tab layout
---------------------------------------------------------------------------
local function openLogs()
	local logs = A.EnsureChatWindow("logs", "Logs", LOGS)
	if not logs then return end
	for _, g in ipairs(LOGS) do addGroup(logs, g) end
	removeGroup(logs, "TRADESKILLS")   -- crafting spam ("X creates Y"), dropped from Logs
end

function A.SetupChatTabs()
	if not FCF_OpenNewWindow then return end
	local general = ChatFrame1
	A.char.chatKeys = A.char.chatKeys or {}
	A.char.chatClosed = nil   -- closed ones come back
	watchClose = true

	for _, w in ipairs(WINDOWS) do
		local f = openWindow(w.key, w.name, w.groups)
		if not f then
			A.Print("no free chat window for " .. w.name .. " (close a tab, then use Rebuild chat tabs in the settings)")
		else
			clearGroups(f)
			for _, g in ipairs(w.groups) do
				addGroup(f, g)
				removeGroup(general, g)
			end
		end
	end

	-- Whispers land in the Whispers tab instead of popping out new windows.
	-- Set once per account, so a later choice in Blizzard's settings is kept.
	if not A.db.whisperModeSet and C_CVar and C_CVar.SetCVar then
		pcall(C_CVar.SetCVar, "whisperMode", "inline")
		A.db.whisperModeSet = true
	end

	openLogs()

	if general and FCF_SelectDockFrame then FCF_SelectDockFrame(general) end
	A.char.chatTabsDone = true
	A.ApplyChat(true)
	A.FrameChats()
	A.StyleChatTabs()
end

-- Thin OxUI edge (iron, or gold in the gold style) used by tabs, buttons and windows.
local function edgeFrame(parent, size)
	local b = A.Frame(parent, size <= 12 and 8 or 16, size <= 12)
	b:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)
	b:EnableMouse(false)
	return b
end

---------------------------------------------------------------------------
-- Icon tabs
---------------------------------------------------------------------------
local function keyFor(frame)
	local name = frame:GetName()
	if name == "ChatFrame1" then return "general" end
	if name == "ChatFrame2" then return "combat" end
	return A.char.chatKeys and A.char.chatKeys[name]
end

local function tabOf(frame)
	return _G[frame:GetName() .. "Tab"]
end

local function tabText(tab)
	return tab.Text or _G[tab:GetName() .. "Text"]
end

-- Blizzard's own "new whisper" mark, set until the window is shown.
local function hasNew(tab)
	return ChatFrameUtil and ChatFrameUtil.IsTabAlerting and ChatFrameUtil.IsTabAlerting(tab) or false
end

local function paintSelected(tab, selected)
	local icon = tab.oxIcon
	if not icon then return end
	local new = hasNew(tab)
	icon:SetDesaturated(not selected and not new)
	icon:SetAlpha((selected or new) and 1 or 0.65)
	tab.oxNew:SetShown(new)
	if not new then
		tab.oxNew.pulse:Stop()
	elseif not tab.oxNew.pulse:IsPlaying() then
		tab.oxNew.pulse:Play()
	end
	if tab.oxEdge then
		if selected then
			tab.oxEdge:SetBackdropBorderColor(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1)
		else
			tab.oxEdge:SetBackdropBorderColor(A.C.gold[1], A.C.gold[2], A.C.gold[3], 1)   -- plain iron
		end
	end
end

local function isSelected(frame)
	return GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow
		and FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK) == frame
end

-- Blizzard's tab art (rounded grey shapes, active/highlight pieces) goes; the
-- new-message glow stays, though our box covers most of it (see oxNew).
local function fadeTabArt(tab)
	local glow = tab.glow or _G[tab:GetName() .. "Glow"]
	for _, r in ipairs({ tab:GetRegions() }) do
		if r:IsObjectType("Texture") and not r.oxOwn and r ~= glow then r:SetAlpha(0) end
	end
end

local function styleTab(frame)
	local key = keyFor(frame)
	local tab = tabOf(frame)
	if not key or not tab or not ICONS[key] then return end

	if not tab.oxBox then
		-- a small square button: charcoal fill, iron edge (amber when selected), icon
		local box = CreateFrame("Frame", nil, tab)
		tab.oxBox = box
		box:SetPoint("CENTER", tab, "CENTER", 0, -2)
		box:EnableMouse(false)
		local bg = box:CreateTexture(nil, "BACKGROUND")
		bg:SetPoint("TOPLEFT", 2, -2)
		bg:SetPoint("BOTTOMRIGHT", -2, 2)
		bg:SetColorTexture(A.C.umber[1], A.C.umber[2], A.C.umber[3], 0.95)
		local icon = box:CreateTexture(nil, "ARTWORK")
		icon:SetPoint("TOPLEFT", 4, -4)
		icon:SetPoint("BOTTOMRIGHT", -4, 4)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		tab.oxIconTex = icon
		local new = box:CreateTexture(nil, "ARTWORK", nil, 2)   -- a new whisper: amber, breathing
		new:SetAllPoints(icon)
		new:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.6)
		new:Hide()
		new.pulse = new:CreateAnimationGroup()
		new.pulse:SetLooping("BOUNCE")
		local fade = new.pulse:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0.15)
		fade:SetDuration(0.8)
		fade:SetSmoothing("IN_OUT")
		tab.oxNew = new
		local hl = box:CreateTexture(nil, "OVERLAY")
		hl:SetAllPoints(icon)
		hl:SetColorTexture(1, 0.9, 0.7, 0.18)
		hl:Hide()
		tab.oxEdge = edgeFrame(box, 10)
		tab.oxEdge:SetAllPoints()

		tab:HookScript("OnEnter", function(self)
			hl:Show()
			GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 2)
			GameTooltip:SetText(frame.name or (GetChatWindowInfo(frame:GetID())) or "", 1, 0.82, 0.4)
			if hasNew(self) then GameTooltip:AddLine("New whisper", 1, 1, 1) end
			GameTooltip:Show()
		end)
		tab:HookScript("OnLeave", function() hl:Hide(); GameTooltip_Hide() end)
	end
	tab.oxIcon = tab.oxIconTex   -- set while the tab is ours
	tab.oxBox:Show()
	tab.oxBox:SetSize(ICON_SZ + 8, ICON_SZ + 8)   -- here, so a new size applies to tabs already made
	fadeTabArt(tab)
	tab.oxIcon:SetTexture(ICONS[key])

	local text = tabText(tab)
	if text then text:SetAlpha(0) end

	if PanelTemplates_TabResize then
		pcall(PanelTemplates_TabResize, tab, 0, TAB_W)
	end
	tab:SetWidth(TAB_W)
	if A.HoldChatTabWidth then A.HoldChatTabWidth(tab) end

	paintSelected(tab, isSelected(frame))
end

-- A tab that is no longer ours: Blizzard's look again, for whatever window comes next.
function A.UndressChatTab(frame)
	local tab = tabOf(frame)
	if not tab or not tab.oxIcon then return end
	tab.oxIcon = nil
	tab.oxBox:Hide()
	for _, r in ipairs({ tab:GetRegions() }) do
		if r:IsObjectType("Texture") then r:SetAlpha(1) end
	end
	local text = tabText(tab)
	if text then text:SetAlpha(1) end
end

function A.StyleChatTabs()
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local f = _G["ChatFrame" .. i]
		if f then styleTab(f) end
	end
	if GENERAL_CHAT_DOCK and FCF_DockUpdate then FCF_DockUpdate() end
end

---------------------------------------------------------------------------
-- Borders: a gold frame around every chat window, and the input box gets its
-- own umber panel with a gold edge, dropped a little lower so the two frames
-- do not overlap.
---------------------------------------------------------------------------

local BG_ALPHA = 0.9

-- Blizzard's background is a different size from our frame and fades in and
-- out; it is emptied and replaced by one that fits the border exactly.
local function clearBlizzardBackground(cf)
	local name = cf:GetName()
	for _, suffix in ipairs(CHAT_FRAME_TEXTURES or { "Background", "TopLeftTexture", "BottomLeftTexture",
		"TopRightTexture", "BottomRightTexture", "LeftTexture", "RightTexture", "BottomTexture",
		"TopTexture", "ButtonFrameBackground" }) do
		local t = _G[name .. suffix]
		if t and t.SetTexture then t:SetTexture(nil) end
	end
	if cf.Background and cf.Background.SetTexture then cf.Background:SetTexture(nil) end
end

-- Scroll bar: a thin thumb just inside the panel's right edge, no arrows,
-- with the scroll-to-bottom button right under it.
local SB_W, BOTTOM_BTN = 5, 24   -- the button keeps the 24px side-button skin
local function styleScroll(cf)
	local sb = cf.ScrollBar
	if not sb or sb.oxStyled then return end
	sb.oxStyled = true
	for _, k in ipairs({ "Back", "Forward" }) do
		local arrow = sb[k]
		if arrow then arrow:SetAlpha(0); arrow:EnableMouse(false) end
	end
	local function place()
		sb:ClearAllPoints()
		sb:SetPoint("TOPRIGHT", cf, "TOPRIGHT", 2, cf.oxScrollTop or -2)   -- lower under a corner button
		sb:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 2, BOTTOM_BTN + 6)
		sb:SetWidth(SB_W)
		if sb.Track and sb.Track.Thumb then sb.Track.Thumb:SetWidth(SB_W) end
	end
	sb.oxPlace = place
	place()
	local track = sb.Track
	if track then
		track:ClearAllPoints()
		track:SetAllPoints(sb)
		for _, r in ipairs({ track:GetRegions() }) do
			if r.SetAlpha then r:SetAlpha(0) end
		end
		local rail = track:CreateTexture(nil, "BACKGROUND")
		rail:SetPoint("TOP"); rail:SetPoint("BOTTOM")
		rail:SetWidth(1)
		rail:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.35)
		local thumb = track.Thumb
		if thumb then
			for _, r in ipairs({ thumb:GetRegions() }) do
				if r.SetAlpha then r:SetAlpha(0) end
			end
			thumb:SetWidth(SB_W)
			local face = thumb:CreateTexture(nil, "ARTWORK")
			face:SetAllPoints()
			face:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.9)
			thumb:HookScript("OnEnter", function() face:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 1) end)
			thumb:HookScript("OnLeave", function() face:SetColorTexture(A.C.bronze[1], A.C.bronze[2], A.C.bronze[3], 0.9) end)
		end
	end
	local btn = cf.ScrollToBottomButton or _G[cf:GetName() .. "ButtonFrameBottomButton"]
	if btn then
		btn:SetSize(BOTTOM_BTN, BOTTOM_BTN)
		btn:ClearAllPoints()
		btn:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 4, 0)
	end
end

local function frameChat(cf)
	if not cf or cf.oxBorder then return end
	styleScroll(cf)
	local b = edgeFrame(cf, 20)
	-- the combat log has a filter bar above its text
	local top = (cf == ChatFrame2 and CombatLogQuickButtonFrame_Custom) or cf
	b:SetPoint("TOPLEFT", top, "TOPLEFT", -7, 5)
	b:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 7, -5)
	b:SetFrameLevel(cf:GetFrameLevel() + 4)
	cf.oxBorder = b

	clearBlizzardBackground(cf)
	local bg = A.Panel(cf, BG_ALPHA)
	cf.oxBg = bg
	bg:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
	bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)

	local eb = cf.editBox or _G[cf:GetName() .. "EditBox"]
	if eb and not eb.oxBorder then
		local name = eb:GetName()
		for _, part in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do
			local r = _G[name .. part] or eb[part] or eb[part:sub(1, 1):lower() .. part:sub(2)]
			if r and r.SetAlpha then r:SetAlpha(0) end
		end
		local bg = eb:CreateTexture(nil, "BACKGROUND", nil, -8)
		bg:SetPoint("TOPLEFT", 4, -3)
		bg:SetPoint("BOTTOMRIGHT", -4, 3)
		bg:SetColorTexture(A.C.umber[1], A.C.umber[2], A.C.umber[3], 0.9)
		local e = edgeFrame(eb, 12)
		e:SetPoint("TOPLEFT", 0, 1)
		e:SetPoint("BOTTOMRIGHT", 0, -1)
		eb.oxBorder = e

		local function drop()
			eb:ClearAllPoints()
			eb:SetPoint("TOPLEFT", cf, "BOTTOMLEFT", -9, -12)
			eb:SetPoint("TOPRIGHT", cf, "BOTTOMRIGHT", 9, -12)
		end
		drop()
		eb.oxDrop = drop
	end
end

function A.FrameChats()
	for i = 1, (NUM_CHAT_WINDOWS or 10) do frameChat(_G["ChatFrame" .. i]) end
end

-- Tabs sit clear of the gold border and stay visible instead of fading to almost nothing.
function A.RaiseDock()
	local dock = GENERAL_CHAT_DOCK or GeneralDockManager
	if not dock or not ChatFrame1 then return end
	dock:ClearAllPoints()
	dock:SetPoint("BOTTOMLEFT", ChatFrame1, "TOPLEFT", -2, 2)
	dock:SetPoint("BOTTOMRIGHT", ChatFrame1, "TOPRIGHT", 0, 2)
end

local function steadyTabs()
	CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA = 1
	CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA = 1
	CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA   = 0.75
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local tab = _G["ChatFrame" .. i .. "Tab"]
		if tab and tab:IsShown() then tab:SetAlpha(tab.oxIcon and 1 or 0.75) end
	end
end

---------------------------------------------------------------------------
-- Hide / show the whole chat. A whisper while hidden makes the button glow.
-- Opening the input box (Enter, /) brings the chat back.
---------------------------------------------------------------------------
local toggle
local hiddenByUs = {}

local function chatParts()
	local parts = { GENERAL_CHAT_DOCK or GeneralDockManager, ChatFrameMenuButton, ChatFrameChannelButton,
		QuickJoinToastButton, ChatFrameToggleVoiceDeafenButton, ChatFrameToggleVoiceMuteButton }
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local cf = _G["ChatFrame" .. i]
		if cf then
			parts[#parts + 1] = cf
			parts[#parts + 1] = cf.buttonFrame or _G["ChatFrame" .. i .. "ButtonFrame"]
			parts[#parts + 1] = _G["ChatFrame" .. i .. "Tab"]
		end
	end
	return parts
end

local function applyHidden()
	if not A.char.chatHidden then return end
	for _, f in ipairs(chatParts()) do
		if f and f:IsShown() then
			hiddenByUs[f] = true
			f:Hide()
		end
	end
end

local function setChatHidden(hide)
	A.char.chatHidden = hide and true or false
	if hide then
		applyHidden()
	else
		for f in pairs(hiddenByUs) do f:Show() end
		wipe(hiddenByUs)
		if FCF_DockUpdate then FCF_DockUpdate() end
		toggle.glow:Hide()
	end
	toggle.icon:SetDesaturated(hide)
end

function A.SetChatHidden(hide)
	if toggle then setChatHidden(hide) else A.char.chatHidden = hide and true or false end
end

local function buildToggle()
	toggle = CreateFrame("Button", "OxUIChatToggle", UIParent)
	toggle:SetSize(24, 24)
	toggle:SetFrameStrata("MEDIUM")
	-- bottom-left corner of the screen, under the chat; it stays put when the chat is hidden
	toggle:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 4, 4)
	toggle.icon = toggle:CreateTexture(nil, "ARTWORK")
	toggle.icon:SetPoint("TOPLEFT", 3, -3)
	toggle.icon:SetPoint("BOTTOMRIGHT", -3, 3)
	toggle.icon:SetTexture(ICONS.general)
	toggle.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local e = edgeFrame(toggle, 10)
	e:SetAllPoints()
	toggle.glow = toggle:CreateTexture(nil, "OVERLAY")
	toggle.glow:SetAllPoints(toggle.icon)
	toggle.glow:SetColorTexture(A.C.amber[1], A.C.amber[2], A.C.amber[3], 0.55)
	toggle.glow:Hide()
	local hl = toggle:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(toggle.icon)
	hl:SetColorTexture(1, 1, 1, 0.2)
	toggle:SetScript("OnClick", function() setChatHidden(not A.char.chatHidden) end)
	toggle:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(A.char.chatHidden and "Show chat" or "Hide chat", 1, 0.82, 0.4)
		if self.glow:IsShown() then GameTooltip:AddLine("New whisper", 1, 1, 1) end
		GameTooltip:Show()
	end)
	toggle:SetScript("OnLeave", GameTooltip_Hide)

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("CHAT_MSG_WHISPER")
	ev:RegisterEvent("CHAT_MSG_BN_WHISPER")
	ev:SetScript("OnEvent", function() if A.char.chatHidden then toggle.glow:Show() end end)

	-- Blizzard re-shows the selected window on dock updates; keep it hidden.
	if FCF_DockUpdate then hooksecurefunc("FCF_DockUpdate", function() if A.char.chatHidden then applyHidden() end end) end
	-- (OpenChat, not ActivateChat: Blizzard also activates a box for a moment when settings load)
	local util = ChatFrameUtil
	if util and util.OpenChat then
		hooksecurefunc(util, "OpenChat", function()
			if not A.char.chatHidden then return end
			local eb = util.GetActiveWindow and util.GetActiveWindow()
			if not eb then return end   -- another window's box took the text
			setChatHidden(false)
			-- it couldn't take the keyboard while its chat window was hidden
			if not eb:HasFocus() then eb:SetFocus() end
		end)
	end
	setChatHidden(A.char.chatHidden)
end

---------------------------------------------------------------------------
-- Chat side buttons (menu, channels, friends, voice, jump to bottom) get the
-- same look as the hide toggle: charcoal square, thin iron edge, square icon.
-- Blizzard's round art is faded out (not removed), so its state code still runs.
---------------------------------------------------------------------------
local SIDE = {
	{ "ChatFrameMenuButton",               "Interface\\Icons\\INV_Misc_Note_01" },          -- emotes, languages
	{ "ChatFrameChannelButton",            "Interface\\Icons\\Spell_Holy_PrayerOfSpirit" }, -- channels
	{ "QuickJoinToastButton",              "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend" },
	{ "ChatFrameToggleVoiceDeafenButton",  nil },   -- voice: keep Blizzard's state icons, just framed
	{ "ChatFrameToggleVoiceMuteButton",    nil },
}

local function fadeArt(btn)
	for _, r in ipairs({ btn:GetRegions() }) do
		if r:IsObjectType("Texture") and not r.oxOwn then r:SetAlpha(0) end
	end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
		local t = btn[get] and btn[get](btn)
		if t and not t.oxOwn then t:SetAlpha(0) end
	end
end

local function own(t) t.oxOwn = true return t end

local function skinSideButton(btn, iconPath, atlas)
	if not btn or btn.oxSkinned then return end
	btn.oxSkinned = true
	local keepArt = not iconPath and not atlas
	if not keepArt then fadeArt(btn) end
	pcall(btn.SetSize, btn, 24, 24)

	local bg = own(btn:CreateTexture(nil, "BACKGROUND", nil, -7))
	bg:SetPoint("TOPLEFT", 2, -2)
	bg:SetPoint("BOTTOMRIGHT", -2, 2)
	bg:SetColorTexture(A.C.umber[1], A.C.umber[2], A.C.umber[3], 0.95)

	if not keepArt then
		local ic = own(btn:CreateTexture(nil, "ARTWORK", nil, 7))
		ic:SetPoint("TOPLEFT", 3, -3)
		ic:SetPoint("BOTTOMRIGHT", -3, 3)
		if atlas then
			local ok = pcall(ic.SetAtlas, ic, atlas) and ic:GetAtlas()
			if not ok then ic:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollEnd-Up") end
			ic:SetVertexColor(1, 0.86, 0.55)
		else
			ic:SetTexture(iconPath); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		end
		btn.oxIcon = ic
		btn:HookScript("OnMouseDown", function() ic:SetPoint("TOPLEFT", 4, -4); ic:SetPoint("BOTTOMRIGHT", -2, 2) end)
		btn:HookScript("OnMouseUp", function() ic:SetPoint("TOPLEFT", 3, -3); ic:SetPoint("BOTTOMRIGHT", -3, 3) end)
		-- Blizzard swaps art on state changes (voice, friends online); keep it faded
		btn:HookScript("OnShow", fadeArt)
		for _, m in ipairs({ "SetNormalAtlas", "SetNormalTexture", "SetPushedAtlas", "SetPushedTexture" }) do
			if btn[m] then hooksecurefunc(btn, m, fadeArt) end
		end
	end
	local hl = own(btn:CreateTexture(nil, "HIGHLIGHT"))
	hl:SetPoint("TOPLEFT", 3, -3)
	hl:SetPoint("BOTTOMRIGHT", -3, 3)
	hl:SetColorTexture(1, 0.9, 0.7, 0.2)

	local e = edgeFrame(btn, 10)
	e:SetAllPoints()
	e:SetFrameLevel(btn:GetFrameLevel() + 2)

	-- the friends count stays readable on top
	local count = btn.FriendCount
	if count and count.SetFont then
		count:SetFont(A.FONT_BODY, A.FS(10), "OUTLINE")
		count:SetParent(e)
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", -2, 2)
	end
end

function A.SkinChatButtons()
	for _, d in ipairs(SIDE) do skinSideButton(_G[d[1]], d[2]) end
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local cf = _G["ChatFrame" .. i]
		local b = cf and (cf.ScrollToBottomButton or _G["ChatFrame" .. i .. "ButtonFrameBottomButton"])
		if b then skinSideButton(b, nil, "minimal-scrollbar-arrow-bottom") end
	end
end

local P = "Chat"
A.Tunable(P, "chat.bg",    "Background opacity", 90, 0, 100, 5, { fmt = A.PCT, live = function(v)
	BG_ALPHA = v / 100
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local cf = _G["ChatFrame" .. i]
		if cf and cf.oxBg then cf.oxBg:SetAlpha(BG_ALPHA) end
	end
end })
local chatOn   -- the part is running (the live sliders leave Blizzard's chat alone otherwise)
local function liveTabs()
	ICON_SZ = A.Tune("chat.icon")
	if chatOn then A.StyleChatTabs() end
end
A.Tunable(P, "chat.icon",  "Tab icon size", 18, 12, 28, 1, { fmt = A.PX, live = liveTabs })
A.Tunable(P, "chat.sb",    "Scroll bar width", 5, 2, 12, 1, { fmt = A.PX, live = function(v)
	SB_W = v
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local cf = _G["ChatFrame" .. i]
		if cf and cf.ScrollBar and cf.ScrollBar.oxPlace then cf.ScrollBar.oxPlace() end
	end
end })

A.Module("chat", function()
	chatOn = true
	BG_ALPHA = A.Tune("chat.bg") / 100
	ICON_SZ, SB_W = A.Tune("chat.icon"), A.Tune("chat.sb")
	A.FrameChats()
	-- moved in move mode: our spot wins over Edit Mode's; reset hands it back
	A.PinMover("chat", "Chat", ChatFrame1, {
		cover = function() return ChatFrame1.oxBorder or ChatFrame1 end,
	})
	if FCF_OpenTemporaryWindow then
		hooksecurefunc("FCF_OpenTemporaryWindow", function() A.FrameChats()
			for _, name in ipairs(CHAT_FRAMES or {}) do frameChat(_G[name]) end
		end)
	end
	-- Blizzard re-anchors the input box when the dock changes or chat style is set.
	local function dropBoxes()
		for i = 1, (NUM_CHAT_WINDOWS or 10) do
			local cf = _G["ChatFrame" .. i]
			local eb = cf and (cf.editBox or _G[cf:GetName() .. "EditBox"])
			if eb and eb.oxDrop and not InCombatLockdown() then eb.oxDrop() end
		end
		A.RaiseDock()
	end
	if FCF_DockUpdate then hooksecurefunc("FCF_DockUpdate", dropBoxes) end
	for _, fn in ipairs({ "DeactivateChat", "ActivateChat" }) do
		if ChatFrameUtil and ChatFrameUtil[fn] then hooksecurefunc(ChatFrameUtil, fn, dropBoxes) end
	end

	-- The dock sizes tabs for their text and then scrolls to the selected one; our
	-- icon tabs are narrower, so that scroll pushed them out of sight. Keep the
	-- row at its start and the tabs at icon width.
	local function pinDock()
		local dock = GENERAL_CHAT_DOCK or GeneralDockManager
		if not dock then return end
		for i = 1, (NUM_CHAT_WINDOWS or 10) do
			local tab = _G["ChatFrame" .. i .. "Tab"]
			if tab and tab.oxIcon then tab:SetWidth(TAB_W); fadeTabArt(tab) end
		end
		local sf = dock.scrollFrame
		if sf and sf.SetHorizontalScroll then sf:SetHorizontalScroll(0) end
		if dock.overflowButton then dock.overflowButton:Hide() end
		-- Both of these run until the row has scrolled to the selected tab, which it never
		-- does here: they would go on every frame for good. The dock sets them again when needed.
		if sf then sf:SetScript("OnUpdate", nil) end
		if not dock.isDirty then dock:SetScript("OnUpdate", nil) end
	end
	for _, fn in ipairs({ "FCFDock_UpdateTabs", "FCFDock_ScrollToSelectedTab", "FCF_SelectDockFrame" }) do
		if _G[fn] then hooksecurefunc(fn, pinDock) end
	end
	-- Blizzard can scroll the row or re-size a tab over several frames (a smooth
	-- scroll toward the selected tab once the row seems too long for it): put each
	-- one back the moment it happens, so the tabs never jiggle.
	local dock = GENERAL_CHAT_DOCK or GeneralDockManager
	local sf = dock and dock.scrollFrame
	if sf and sf.SetHorizontalScroll then
		local busy
		hooksecurefunc(sf, "SetHorizontalScroll", function(self, v)
			if busy or v == 0 then return end
			busy = true; self:SetHorizontalScroll(0); busy = false
		end)
	end
	local function holdWidth(tab)
		if not tab or tab.oxWidthHeld then return end
		tab.oxWidthHeld = true
		local busy
		hooksecurefunc(tab, "SetWidth", function(self, w)
			if busy or not self.oxIcon or w == TAB_W then return end
			busy = true; self:SetWidth(TAB_W); busy = false
		end)
	end
	for i = 1, (NUM_CHAT_WINDOWS or 10) do holdWidth(_G["ChatFrame" .. i .. "Tab"]) end
	A.HoldChatTabWidth = holdWidth

	-- Blizzard re-sizes a tab when it names it, and recolors it on selection.
	if FCF_SetWindowName then
		hooksecurefunc("FCF_SetWindowName", function(frame) styleTab(frame) end)
	end
	if FCFTab_UpdateColors then
		hooksecurefunc("FCFTab_UpdateColors", function(tab, selected) paintSelected(tab, selected) end)
	end
	-- A whisper arrived on a window that isn't showing, or that window was opened.
	for _, fn in ipairs({ "FCF_StartAlertFlash", "FCF_StopAlertFlash" }) do
		if _G[fn] then
			hooksecurefunc(fn, function(frame)
				local tab = tabOf(frame)
				if tab then paintSelected(tab, isSelected(frame)) end
			end)
		end
	end

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		-- Give Blizzard a moment to restore saved windows before we touch them.
		C_Timer.After(1, function()
			if not A.char.chatTabsDone then
				A.SetupChatTabs()
			else
				A.ApplyChat(false)
				A.StyleChatTabs()
				openLogs()
			end
			buildToggle()
			A.SkinChatButtons()
			steadyTabs()
			A.RaiseDock()
		end)
	end)
end)
