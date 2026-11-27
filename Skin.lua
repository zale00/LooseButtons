local Logic = LooseButtonsLogic
local LB = Logic.LB

-- Optional Masque skins for action buttons and the Backpack launcher.
-- A button is in member exactly while Masque, not the theme, draws it.
local Masque = LibStub and LibStub("Masque", true)
local member = {}
local groups
local hinted

-- Masque has no public getter for this. A missing db reads as enabled.
local function Enabled(group)
	local db = group.db
	return not (type(db) == "table" and db.Disabled)
end

local function Want(record)
	if not groups or type(record) ~= "table" then
		return nil
	end
	local group = groups.actions
	if record.kind == "launcher" then
		if record.chrome ~= "bag" then
			return nil
		end
		group = groups.launchers
	end
	if not Enabled(group) then
		return nil
	end
	return group
end

local function Leave(button, record)
	member[button]:RemoveButton(button)
	member[button] = nil
	if button.lbSkinPushed then
		button.lbSkinPushed:Hide()
		button.lbSkinHighlight:Hide()
	end
	button.hotkeyText:ClearAllPoints()
	LB.AnchorHotkey(button, record and LB.ScaleOf(record) or 1)
	if not hinted then
		hinted = true
		LB.Say(Logic.MASQUE_RELOAD)
	end
end

local function Join(button, group)
	LB.StripFace(button)
	if button.lbKind ~= "launcher" then
		LB.EnsureCount(button)
	end
	if not button.lbSkinPushed then
		button.lbSkinPushed = button:CreateTexture()
		button.lbSkinHighlight = button:CreateTexture()
	end
	button:SetPushedTexture(button.lbSkinPushed)
	button:SetHighlightTexture(button.lbSkinHighlight)
	member[button] = group
	group:AddButton(button, {
		Icon = button.icon,
		Cooldown = button.cooldown,
		HotKey = button.hotkeyText,
		Count = button.lbCountText,
		Pushed = button.lbSkinPushed,
		Highlight = button.lbSkinHighlight,
	}, "Action", true)
end

function LB.SkinSync(button, record)
	if not groups then
		return
	end
	if InCombatLockdown() then
		LB.pendingSkin = true
		return
	end
	local want = Want(record)
	if member[button] and member[button] ~= want then
		Leave(button, record)
	end
	if not want then
		return
	end
	-- Masque anchors the key text to the button; the click frame follows it.
	button.hotkeyText:ClearAllPoints()
	if member[button] then
		if type(want.db) == "table" then
			want:ReSkin(button)
		end
	else
		Join(button, want)
	end
	button.hotkey:ClearAllPoints()
	button.hotkey:SetAllPoints(button.hotkeyText)
end

function LB.SkinResync()
	if not groups then
		return
	end
	if InCombatLockdown() then
		LB.pendingSkin = true
		return
	end
	LB.pendingSkin = nil
	if not LB.poolReady then
		return
	end
	local pools = { LB.actions, LB.launchers }
	local p
	for p = 1, #pools do
		for _, button in pairs(pools[p]) do
			LB.SkinSync(button, LB.Find(button.lbKind or "spell", button.lbSlot))
		end
	end
	LB.RepaintPlaced()
	if LB.themeDropdown and LB.themeDropdown.SetDefaultText then
		LB.themeDropdown:SetDefaultText(LB.ThemeText(LB.CurrentTheme()))
	end
end

function LB.Skinned(button)
	return member[button] ~= nil
end

function LB.SkinActive()
	return groups ~= nil and Enabled(groups.actions)
end

function LB.SkinNote()
	if groups and (Enabled(groups.actions) or Enabled(groups.launchers)) then
		return Logic.MASQUE_TIP
	end
	return nil
end

function LB.ThemeText(theme)
	if LB.SkinActive() then
		return Logic.MASQUE_LABEL
	end
	return Logic.THEMES[Logic.NormalizeTheme(theme)].title
end

if Masque then
	local actions = Masque:Group("Loose Buttons", "Actions")
	local launchers = Masque:Group("Loose Buttons", "Launchers")
	if actions and launchers then
		groups = { actions = actions, launchers = launchers }
		actions:RegisterCallback(LB.SkinResync, "Disabled")
		launchers:RegisterCallback(LB.SkinResync, "Disabled")
	end
end
