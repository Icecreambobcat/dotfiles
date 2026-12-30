local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local app_icons = require("helpers.app_icons")

local spaces = {}

local image_scale = 0.2
local screen_height = [[swift -e 'import AppKit; let screen = NSScreen.main!; print(Int(screen.frame.height * screen.backingScaleFactor))']]

for i = 1, 10 do
	local space = sbar.add("space", "space." .. i, {
		space = i,
		icon = {
			font = { family = settings.font.numbers },
			string = i,
			padding_left = 15,
			padding_right = 8,
			color = colors.white,
			highlight_color = colors.red,
		},
		label = {
			padding_right = 20,
			color = colors.lgrey,
			highlight_color = colors.white,
			font = "sketchybar-app-font:Regular:16.0",
			y_offset = -1,
		},
		padding_right = 1,
		padding_left = 1,
		background = {
			color = colors.glass.bg,
			height = 26,
		},
		popup = {
			background = {
				border_width = 1,
				border_color = colors.popup.border,
				corner_radius = 12,
			},
		},
	})

	spaces[i] = space

	-- Liquid glass outer rim
	local space_bracket = sbar.add("bracket", { space.name }, {
		background = {
			color = colors.transparent,
			border_color = colors.glass.border_off,
			height = 28,
			border_width = 1,
			corner_radius = 12,
		},
	})

	-- Padding space
	sbar.add("space", "space.padding." .. i, {
		space = i,
		script = "",
		width = settings.group_paddings,
	})

	local space_popup = sbar.add("item", {
		position = "popup." .. space.name,
		padding = 4,
		background = {
			drawing = true,
			image = {
				corner_radius = 10,
				scale = image_scale,
			},
		},
	})

	-- Ignore late Swift callbacks after a preview is closed or reopened.
	local preview
	local function hide_preview()
		if not preview then return end
		preview = nil
		space:set({ popup = { drawing = false } })
	end

	local function toggle_preview(sid)
		if preview then return hide_preview() end
		local request = {}
		preview = request
		space_popup:set({ background = { image = "space." .. sid } })
		sbar.exec(screen_height, function(output)
			if preview ~= request then return end
			local height = tonumber(output)
			if height then
				space_popup:set({ background = { height = math.floor(height * image_scale + 0.5) + 4 } })
			end
			space:set({ popup = { drawing = true } })
		end)
	end

	space:subscribe("space_change", function(env)
		local selected = env.SELECTED == "true"
		space:set({
			icon = { highlight = selected },
			label = { highlight = selected },
			background = {
				color = selected and colors.glass.bg_alt or colors.glass.bg,
			},
		})
		space_bracket:set({
			background = {
				border_color = selected and colors.glass.border_on or colors.glass.border_off,
			},
		})
	end)

	space:subscribe("mouse.clicked", function(env)
		if env.BUTTON == "middle" then return toggle_preview(env.SID) end
		local op = env.BUTTON == "right" and "--destroy" or "--focus"
		sbar.exec("yabai -m space " .. op .. " " .. env.SID)
	end)

	space:subscribe("mouse.exited", hide_preview)
end

local space_window_observer = sbar.add("item", {
	drawing = false,
	updates = true,
})

local spaces_indicator = sbar.add("item", {
	padding_left = -3,
	padding_right = -3,
	icon = {
		padding_left = 8,
		padding_right = 9,
		color = colors.lgrey,
		string = icons.switch.on,
	},
	label = {
		width = 0,
		padding_left = 0,
		padding_right = 8,
		string = "Spaces",
		color = colors.white,
	},
	background = {
		color = colors.with_alpha(colors.glass.bg, 0.0),
		border_color = colors.with_alpha(colors.glass.border_off, 0.0),
		border_width = 1,
	},
})

space_window_observer:subscribe("space_windows_change", function(env)
	local space = spaces[env.INFO.space]
	if not space then return end

	local labels = {}
	for app in pairs(env.INFO.apps) do
		labels[#labels + 1] = app_icons[app] or app_icons.Default
	end
	local label = #labels > 0 and table.concat(labels) or " —"
	sbar.animate("tanh", 10, function()
		space:set({ label = label })
	end)
end)

spaces_indicator:subscribe("swap_menus_and_spaces", function()
	local currently_on = spaces_indicator:query().icon.value == icons.switch.on
	spaces_indicator:set({
		icon = currently_on and icons.switch.off or icons.switch.on,
		label = currently_on and "Menus" or "Spaces",
	})
end)

local function set_hover(active)
	local padding = active and 0 or -3
	sbar.animate("tanh", 30, function()
		spaces_indicator:set({
			padding_left = padding,
			padding_right = padding,
			background = {
				color = active and colors.glass.bg or colors.with_alpha(colors.glass.bg, 0),
				border_color = active and colors.glass.border_off or colors.with_alpha(colors.glass.border_off, 0),
			},
			icon = { color = active and colors.white or colors.lgrey },
			label = { width = active and "dynamic" or 0 },
		})
	end)
end

spaces_indicator:subscribe("mouse.entered", function() set_hover(true) end)
spaces_indicator:subscribe("mouse.exited", function() set_hover(false) end)
spaces_indicator:subscribe("mouse.clicked", function()
	sbar.trigger("swap_menus_and_spaces")
end)
