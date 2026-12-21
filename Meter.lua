-- OxUI Damage Meter: the client's built-in meter ("Damage Done") moves into
-- the chat as the last tab (sword icon). It shows while that tab is selected,
-- on the chat's own background and inside its gold frame, and is out of the
-- way otherwise. Nothing is drawn behind it any more, so a collapsed meter
-- leaves no empty box.
--
-- The meter's frame names are not documented for this client, so it is found
-- at runtime: a top-level frame whose name contains "DamageMeter", preferring
-- one that looks like a window. /ox meter <FrameName> picks one by hand.

local _, A = ...

local meter, host
local anchoring = false

local function candidates()
	local list = {}
	for name, obj in pairs(_G) do
		if type(name) == "string" and type(obj) == "table" and name:find("DamageMeter")
			and not name:find("^OxUI") and type(obj.IsObjectType) == "function" then
			local ok, isFrame = pcall(obj.IsObjectType, obj, "Frame")
			if ok and isFrame and obj:GetParent() == UIParent then
				local w, h = obj:GetSize()
				if w and w >= 80 and w <= 1200 and h and h >= 16 then
					list[#list + 1] = { frame = obj, name = name }
				end
			end
		end
	end
	table.sort(list, function(a, b)
		local aw = a.name:find("Window") or a.name:find("Session")
		local bw = b.name:find("Window") or b.name:find("Session")
		if (aw ~= nil) ~= (bw ~= nil) then return aw ~= nil end
		return a.name < b.name
	end)
	return list
end

local function anchor()
	if not meter or not host or anchoring then return end
	anchoring = true
	meter:SetParent(host)
	meter:ClearAllPoints()
	meter:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
	meter:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
	meter:SetFrameLevel(host:GetFrameLevel() + 3)
	anchoring = false
end

local function embed()
	if meter and host then anchor() return end
	if not (A.db.modules.chat ~= false and A.EnsureChatWindow) then return end

	local pick = A.db.meterFrame and _G[A.db.meterFrame]
	if not pick then
		local list = candidates()
		pick = list[1] and list[1].frame
	end
	if not pick then return end

	host = A.EnsureChatWindow("meter", "Meter")
	if not host then return end
	meter = pick
	anchor()
	-- the meter (or Edit Mode) may try to put itself back; keep it in the tab
	hooksecurefunc(meter, "SetPoint", function() if not anchoring then C_Timer.After(0, anchor) end end)
	hooksecurefunc(meter, "SetParent", function(_, p) if p ~= host and not anchoring then C_Timer.After(0, anchor) end end)
end

function A.SetMeterFrame(name)
	A.db.meterFrame = name
	A.Print("damage meter frame set to " .. name .. " (takes effect after /reload)")
end

A.Module("meter", function()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("ADDON_LOADED")
	ev:SetScript("OnEvent", function(_, event, name)
		if event == "ADDON_LOADED" and not (name and name:find("DamageMeter")) then return end
		-- after the chat module has restored its windows (it waits 1s)
		C_Timer.After(2, embed)
		C_Timer.After(6, embed)
	end)
end)
