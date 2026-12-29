local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local app_icons = require("helpers.app_icons")

local spaces = {}

for i = 1, 10, 1 do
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

	local image_scale = 0.2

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
		local popup_requested = false
		local popup_revision = 0

		local function update_height()
			local revision = popup_revision

		sbar.exec(
			[[swift -e 'import AppKit; let screen = NSScreen.main!; print(Int(screen.frame.height * screen.backingScaleFactor))']],
			function(output)
				local pixel_height = tonumber(output)
									if not popup_requested or revision ~= popup_revision then return end
					if pixel_height then

					space_popup:set({
						background = {
							height = math.floor(pixel_height * image_scale + 4 + 0.5),
						},
					})
					end
					space:set({ popup = { drawing = true } })
				end
			)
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
		if env.BUTTON == "middle" then
				popup_requested = not popup_requested
				popup_revision = popup_revision + 1
				if popup_requested then
					space_popup:set({ background = { image = "space." .. env.SID } })
					update_height()
				else
					space:set({ popup = { drawing = false } })
				end
		else
			local op = (env.BUTTON == "right") and "--destroy" or "--focus"
			sbar.exec("yabai -m space " .. op .. " " .. env.SID)
		end
	end)

		space:subscribe("mouse.exited", function(_)
			popup_requested = false
			popup_revision = popup_revision + 1
			space:set({ popup = { drawing = false } })
	end)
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
	local icon_line = ""
	local no_app = true
	for app, count in pairs(env.INFO.apps) do
		no_app = false
		local lookup = app_icons[app]
		local icon = ((lookup == nil) and app_icons["Default"] or lookup)
		icon_line = icon_line .. icon
	end

	if no_app then
		icon_line = " —"
	end
	sbar.animate("tanh", 10, function()
		spaces[env.INFO.space]:set({ label = icon_line })
	end)
end)

spaces_indicator:subscribe("swap_menus_and_spaces", function(env)
	local currently_on = spaces_indicator:query().icon.value == icons.switch.on
	spaces_indicator:set({
		icon = currently_on and icons.switch.off or icons.switch.on,
		label = currently_on and "Menus" or "Spaces",
	})
end)

spaces_indicator:subscribe("mouse.entered", function(env)
	sbar.animate("tanh", 30, function()
		spaces_indicator:set({
			padding_left = 0,
			padding_right = 0,
			background = {
				color = colors.glass.bg,
				border_color = colors.glass.border_off,
			},
			icon = { color = colors.white },
			label = { width = "dynamic" },
		})
	end)
end)

spaces_indicator:subscribe("mouse.exited", function(env)
	sbar.animate("tanh", 30, function()
		spaces_indicator:set({
			padding_left = -3,
			padding_right = -3,
			background = {
				color = colors.with_alpha(colors.glass.bg, 0.0),
				border_color = colors.with_alpha(colors.glass.border_off, 0.0),
			},
			icon = { color = colors.lgrey },
			label = { width = 0 },
		})
	end)
end)

spaces_indicator:subscribe("mouse.clicked", function(env)
	sbar.trigger("swap_menus_and_spaces")
end)
