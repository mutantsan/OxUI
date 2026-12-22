-- OxUI Cast Bar: Blizzard's player cast bar is replaced by one in the
-- OxUI look, centered above the action bars.
--   * forged iron casing (gold frame in the gold style), framed spell icon on the left
--   * spell name left, time left on the right, a bright spark at the edge of the fill
--   * casts fill amber, channels drain in steel blue
--   * success flashes pale gold, interrupted/failed turns red with the reason, then fades
--   * moves with the unit frames: /ox unlock, drag, /ox lock (/ox reset puts it back)

local _, A = ...

local W, H = 260, 16
local DEFAULT = { "BOTTOM", "UIParent", "BOTTOM", 0, 205 }

local CAST    = A.C.amber
local CHANNEL = A.C.steel
local DONE    = { 1.00, 0.90, 0.55 }
local FAIL    = { 0.78, 0.20, 0.16 }

local holder, bar, spark, icon, name, timer
local state = {}   -- s, e (ms), channel, castID, fading
local preview = false
local demo             -- the running sample cast (Preview button); a real cast ends it

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
local function build()
	holder = CreateFrame("Frame", "OxUICastBar", UIParent)
	holder:SetSize(W, H)
	holder:SetFrameStrata("MEDIUM")
	holder:SetMovable(true)
	holder:SetClampedToScreen(true)
	holder:Hide()

	bar = CreateFrame("StatusBar", nil, holder)
	bar:SetAllPoints()
	bar:SetStatusBarTexture(A.BAR)
	bar:SetMinMaxValues(0, 1)

	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(A.C.slot[1], A.C.slot[2], A.C.slot[3], 1)

	spark = bar:CreateTexture(nil, "OVERLAY")
	spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
	spark:SetBlendMode("ADD")
	spark:SetSize(20, H * 2.2)

	-- text sits above the casing
	local over = CreateFrame("Frame", nil, holder)
	over:SetAllPoints()
	over:SetFrameLevel(bar:GetFrameLevel() + 6)

	name = over:CreateFontString(nil, "OVERLAY")
	name:SetFont(A.FONT_BODY, A.FS(A.Tune("cb.font")), "OUTLINE")
	name:SetPoint("LEFT", 6, 0)
	name:SetPoint("RIGHT", -44, 0)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	name:SetTextColor(1, 0.95, 0.85)

	timer = over:CreateFontString(nil, "OVERLAY")
	timer:SetFont(A.FONT_BODY, A.FS(math.max(7, A.Tune("cb.font") - 1)), "OUTLINE")
	timer:SetPoint("RIGHT", -6, 0)
	timer:SetTextColor(0.93, 0.88, 0.78)

	icon = holder:CreateTexture(nil, "ARTWORK")
	icon:SetSize(H + 8, H + 8)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	local edge
	if A.Iron() then
		edge = A.BarCase(bar, holder, H)
		icon:SetPoint("RIGHT", holder, "LEFT", -34, 0)   -- clear of the finial
	else
		edge = A.Wrap(holder, bar, 12)
		icon:SetPoint("RIGHT", holder, "LEFT", -8, 0)
	end
	edge:SetFrameLevel(bar:GetFrameLevel() + 3)
	holder.oxEdge = edge
	local ie = A.Frame(holder, 10, true)
	ie:SetPoint("TOPLEFT", icon, "TOPLEFT", -4, 4)
	ie:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 4, -4)
	ie:SetFrameLevel(bar:GetFrameLevel() + 4)
end

-- Unless dragged somewhere, the bar sits just above the action bars.
local function place()
	if not holder then return end
	holder:ClearAllPoints()
	-- built into the Cooldowns panel when that is on
	if A.castSlot then
		holder:SetPoint("CENTER", A.castSlot)
		return
	end
	local p = A.db.pos.castbar
	if p then
		holder:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
		return
	end
	local top, cx = A.ActionBarsTop and A.ActionBarsTop()
	if top and cx then
		-- the iron casing reaches ~13px past the bar, the icon frame a bit more
		holder:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", cx + 15, top + 18)
	else
		holder:SetPoint(DEFAULT[1], UIParent, DEFAULT[3], DEFAULT[4], DEFAULT[5])
	end
end
A.PlaceCastBar = place

---------------------------------------------------------------------------
-- Running a cast
---------------------------------------------------------------------------
local function color(c) bar:SetStatusBarColor(c[1], c[2], c[3]) end

-- Some casts carry Blizzard's internal spell names ("Opening - No Text",
-- "Herb Gathering - No Text"...). Drop the tag and name the object instead:
-- it is what the world tooltip shows while you click it.
local function worldObjectName()
	if not (GameTooltip and GameTooltip:IsShown()) then return end
	local owner = GameTooltip:GetOwner()
	if owner and owner ~= UIParent and owner ~= WorldFrame then return end   -- a UI tooltip, not the world
	local line = GameTooltipTextLeft1 and GameTooltipTextLeft1:GetText()
	if line and not (issecretvalue and issecretvalue(line)) and line ~= "" then return line end
end

local function castLabel(n)
	local ok, label = pcall(function()
		local base = n:gsub("%s*%-%s*No Text$", "")
		if base == n then return n end
		local obj = worldObjectName()
		return obj and (base .. ": " .. obj) or base
	end)
	return ok and label or n
end

-- Some casts (smelting, many recipes) carry the game's placeholder: the W logo
-- or the question mark. Show the recipe's item, else the profession's icon.
local PLACEHOLDER = { [136235] = true, [134400] = true,
	["interface\\icons\\temp"] = true, ["interface\\icons\\inv_misc_questionmark"] = true }
local BY_WORD = {   -- last resort, by the first word of the spell
	Smelt = "Interface\\Icons\\Trade_Mining",
	Mining = "Interface\\Icons\\Trade_Mining",
	Disenchant = "Interface\\Icons\\INV_Enchant_Disenchant",
	Fishing = "Interface\\Icons\\Trade_Fishing",
	Skinning = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
	Herb = "Interface\\Icons\\Trade_Herbalism",
}

local function isPlaceholder(tex)
	if tex == nil then return true end
	local ok, hit = pcall(function()
		return PLACEHOLDER[type(tex) == "string" and tex:lower() or tex] == true
	end)
	return ok and hit
end

local function castIcon(tex, n, spellID, tradeSkill)
	if not isPlaceholder(tex) then return tex end
	local found
	pcall(function()
		local ts = C_TradeSkillUI
		-- the recipe's own icon (its product)
		if spellID and ts and ts.GetRecipeInfo then
			local r = ts.GetRecipeInfo(spellID)
			if r and r.icon and not isPlaceholder(r.icon) then found = r.icon return end
		end
		-- the profession it belongs to
		if spellID and ts and ts.GetTradeSkillLineForRecipe and GetProfessions then
			local line = ts.GetTradeSkillLineForRecipe(spellID)
			for _, idx in ipairs({ GetProfessions() }) do
				if idx then
					local _, icon, _, _, _, _, skillLine = GetProfessionInfo(idx)
					if skillLine and skillLine == line then found = icon return end
				end
			end
		end
		local word = type(n) == "string" and n:match("^(%a+)")
		if word and BY_WORD[word] then found = BY_WORD[word] return end
		if tradeSkill and ts and ts.GetBaseProfessionInfo then
			local info = ts.GetBaseProfessionInfo()
			if info and info.professionID and C_TradeSkillUI.GetProfessionInfoByID then
				local p = C_TradeSkillUI.GetProfessionInfoByID(info.professionID)
				if p and p.icon then found = p.icon end
			end
		end
	end)
	return found or tex
end

local function begin(channel)
	local n, tex, s, e, castID, tradeSkill, spellID, _
	local ok = pcall(function()
		if channel then
			n, _, tex, s, e, tradeSkill, _, spellID = UnitChannelInfo("player")
		else
			n, _, tex, s, e, tradeSkill, castID, _, spellID = UnitCastingInfo("player")
		end
	end)
	if not ok or not n then return false end
	demo = nil
	if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(holder) end
	-- same cast again (pushed back, updated): keep its label, the tooltip may be gone by now
	local okS, same = pcall(function()
		return state.labelCast ~= nil and state.labelCast == (castID or n) and state.channel == channel and not state.fading
	end)
	same = okS and same
	state.s, state.e, state.channel, state.castID, state.fading = s, e, channel, castID, false
	if not same then state.label, state.labelCast = castLabel(n), castID or n end
	pcall(name.SetText, name, state.label)
	pcall(icon.SetTexture, icon, castIcon(tex, n, spellID, tradeSkill))
	color(channel and CHANNEL or CAST)
	spark:Show()
	holder:SetAlpha(1)
	holder:Show()
	return true
end

-- Finish with a flash: success (pale gold, full) or failure (red, with reason).
local function finish(success, reason)
	if not holder:IsShown() or state.fading then return end
	state.fading = true
	spark:Hide()
	timer:SetText("")
	if success then
		color(DONE)
		bar:SetValue(1)
	else
		color(FAIL)
		bar:SetValue(1)
		name:SetText(reason or INTERRUPTED or "Interrupted")
	end
	A.FadeOut(holder, success and 0.35 or 0.7)
end

local function onUpdate()
	if state.fading or preview then return end
	local ok, p, left = pcall(function()
		local now = GetTime() * 1000
		local p = (now - state.s) / (state.e - state.s)
		return state.channel and (1 - p) or p, (state.e - now) / 1000
	end)
	if not ok then bar:SetValue(1) return end
	if p > 1.02 or p < -0.02 then
		if state.channel then finish(true) else bar:SetValue(1) end
		return
	end
	p = math.max(0, math.min(1, p))
	bar:SetValue(p)
	spark:ClearAllPoints()
	spark:SetPoint("CENTER", bar, "LEFT", W * p, 0)
	timer:SetFormattedText("%.1f", math.max(0, left))
end

local function same(a, b)
	local ok, r = pcall(function() return a == b end)
	return ok and r
end

local function onEvent(_, e, unit, castID)
	if preview then return end
	if e == "UNIT_SPELLCAST_START" or e == "UNIT_SPELLCAST_DELAYED" then
		begin(false)
	elseif e == "UNIT_SPELLCAST_CHANNEL_START" or e == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
		begin(true)
	elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
		if not state.channel and same(castID, state.castID) then finish(true) end
	elseif e == "UNIT_SPELLCAST_INTERRUPTED" then
		if state.channel or same(castID, state.castID) then finish(false, INTERRUPTED) end
	elseif e == "UNIT_SPELLCAST_FAILED" then
		-- FAILED also fires for spam-clicks while another cast runs: only ours counts
		if not state.channel and same(castID, state.castID) then finish(false, FAILED) end
	elseif e == "UNIT_SPELLCAST_CHANNEL_STOP" then
		if state.channel then finish(true) end
	elseif e == "UNIT_SPELLCAST_STOP" then
		if not state.channel and same(castID, state.castID) and not state.fading then
			-- stopped without success or interrupt (e.g. moved): quietly fade
			A.FadeOut(holder, 0.3)
			state.fading = true
		end
	elseif e == "PLAYER_ENTERING_WORLD" then
		if not (begin(false) or begin(true)) then holder:Hide() end
	end
end

---------------------------------------------------------------------------
-- Move mode: joins the unit frames' /ox unlock | lock | reset
---------------------------------------------------------------------------
-- Move mode (Core): a preview cast while unlocked; built into the class panel
-- when that is on, and then it moves with the panel.
local function previewOn()
	preview = true
	name:SetText("Cast bar")
	timer:SetText("")
	pcall(icon.SetTexture, icon, "Interface\\Icons\\INV_Misc_Gem_Topaz_02")
	color(CAST)
	bar:SetValue(0.6)
	spark:Hide()
	holder:SetAlpha(1)
	holder:Show()
end
local function previewOff()
	preview = false
	if not (begin(false) or begin(true)) then holder:Hide() end
end

-- Preview button: a cast that succeeds, a channel, a cast that is interrupted.
function A.PreviewCastBar()
	if not holder or preview or demo then return end
	if holder:IsShown() and not state.fading then return end   -- busy with a real cast
	local me = {}
	demo = me
	local function run(label, tex, secs, channel, stopAfter, success)
		if demo ~= me or preview then return end
		if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(holder) end
		local now = GetTime() * 1000
		state.s, state.e, state.channel, state.fading = now, now + secs * 1000, channel, false
		state.castID, state.label, state.labelCast = nil, label, nil
		name:SetText(label)
		icon:SetTexture("Interface\\Icons\\" .. tex)
		color(channel and CHANNEL or CAST)
		spark:Show()
		holder:SetAlpha(1)
		holder:Show()
		C_Timer.After(stopAfter, function()
			if demo == me and not preview then finish(success, INTERRUPTED) end
		end)
	end
	run("Fireball", "Spell_Fire_FlameBolt", 2.5, false, 2.5, true)
	C_Timer.After(3.2, function() run("Blizzard", "Spell_Frost_IceStorm", 3, true, 3, true) end)
	C_Timer.After(6.9, function() run("Hearthstone", "INV_Misc_Rune_01", 3, false, 1.5, false) end)
	C_Timer.After(9.4, function() if demo == me then demo = nil end end)
end

-- width, height and text size apply at once (the iron casing is redrawn for the height)
local function resize()
	if not holder then return end   -- a plain frame: fine in combat too
	W, H = A.Tune("cb.w"), A.Tune("cb.h")
	holder:SetSize(W, H)
	spark:SetSize(20, H * 2.2)
	icon:SetSize(H + 8, H + 8)
	if holder.oxEdge and holder.oxEdge.SetBarHeight then holder.oxEdge.SetBarHeight(H) end
	name:SetFont(A.FONT_BODY, A.FS(A.Tune("cb.font")), "OUTLINE")
	timer:SetFont(A.FONT_BODY, A.FS(math.max(7, A.Tune("cb.font") - 1)), "OUTLINE")
	if A.PlaceCastSlot then A.PlaceCastSlot() end   -- inside the cooldown panel: stay centered
	place()
end
A.Tunable("Cast bar", "cb.w", "Width", 260, 140, 500, 4, { fmt = A.PX, live = resize })
A.Tunable("Cast bar", "cb.h", "Height", 16, 8, 36, 1, { fmt = A.PX, live = resize })
A.Tunable("Cast bar", "cb.font", "Text size", 11, 7, 18, 1, { live = resize })

A.Module("castbar", function()
	W, H = A.Tune("cb.w"), A.Tune("cb.h")
	for _, f in ipairs({ PlayerCastingBarFrame, OverlayPlayerCastingBarFrame, CastingBarFrame }) do
		if f then
			f:UnregisterAllEvents()
			A.Retire(f)
		end
	end
	build()
	place()
	holder:SetScript("OnUpdate", onUpdate)

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
	                     "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_SUCCEEDED",
	                     "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
	                     "UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
		pcall(ev.RegisterUnitEvent, ev, e, "player")
	end
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", onEvent)

	A.RegisterMover({
		key = "castbar", label = "Cast bar", target = holder, place = place,
		enabled = function() return not A.castSlot end,
		onUnlock = previewOn, onLock = previewOff,
	})
end)
