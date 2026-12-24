--!strict
-- The long banner with the title of a menu: a star with hollow sides, a band, and a point, with two
-- lines of ink around them. Two colours run through all of it in waves that slide to the right, like
-- light over metal. The thin line below the title bar has the same waves.
-- Roblox can't fill a curved shape, so rows of one pixel do it, and the ink hides their steps.
-- Everything is in pixels from the top left corner of the menu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))

local WAVE = 233 -- pixels from one bright place to the next
local WAVE_TIME = 3.5 -- seconds until the next one is there
local LEAN = 0.18 -- how much further left a wave is, for each pixel down
local UNDER = 0.8 -- how bright the colour between the two lines is
local PEN = 1.1 -- pixels, of the strokes that a line of ink is made of
local STEPS = 6 -- parts of a curved line

type Corner = { Vector2 } -- the outer and the inner side of the ink
local function corner(x: number, y: number, innerX: number, innerY: number): Corner
	return { Vector2.new(x, y), Vector2.new(innerX, innerY) }
end
local TIP = corner(-54.4, 12.2, -45.1, 12.6)
local SPIKE = corner(13.9, -18.75, 12.1, -14)
local LEFT, RIGHT = corner(13.4, -10.6, 11.6, -9.2), corner(303.4, -16.25, 302, -12.8)
local POINT = corner(326.25, 13.25, 321.9, 12.8)
local LOW_RIGHT, LOW_LEFT = corner(281.6, 40, 281.25, 38), corner(-1.7, 36.6, -2.5, 34.2)
local FOOT = corner(-5, 42.5, -3.9, 38)
-- The second line starts and ends as thin as a hair.
local FAR_TOP, FAR, FAR_LOW = corner(305.6, -15, 305.6, -15), corner(336.9, 13.6, 330.1, 13.55), corner(282.2, 41.6, 282.2, 41.6)
local DEEP_RIGHT, DEEP_LEFT = corner(281.6, 39.6, 281.6, 39.2), corner(-0.3, 42.9, -1, 39.3)
local DEEP, DEEP_TIP = corner(-7.6, 54.1, -6.1, 48.75), corner(-54.4, 12.2, -54.4, 12.2)

-- A line of ink from one corner to the next, clockwise. A curved one has a handle for each end, and how
-- thick it is on the way.
type Ink = { From: Corner, To: Corner, Handles: { Vector2 }?, Wide: { number }? }
local TOP: { Ink } = {
	{ From = TIP, To = SPIKE, Handles = { Vector2.new(-22, 8.9), Vector2.new(-8.5, 7.6) }, Wide = { 1.8, 2.2, 2.6, 2.6, 2.4 } },
	{ From = SPIKE, To = LEFT },
	{ From = LEFT, To = RIGHT },
}
local FIRST: { Ink } = {
	{ From = RIGHT, To = POINT, Handles = { Vector2.new(306, -3.5), Vector2.new(313, 9) }, Wide = { 3.2, 3.3, 3.2, 2.9, 2.5 } },
	{ From = POINT, To = LOW_RIGHT, Handles = { Vector2.new(309, 17), Vector2.new(291, 28) }, Wide = { 1.8, 2, 2.2, 2.4, 2.3 } },
	{ From = LOW_RIGHT, To = LOW_LEFT },
	{ From = LOW_LEFT, To = FOOT },
	{ From = FOOT, To = TIP, Handles = { Vector2.new(-9.5, 20.5), Vector2.new(-22, 15.2) }, Wide = { 2.2, 2.4, 2.5, 2.3, 2.2 } },
}
local SECOND: { Ink } = {
	{ From = FAR_TOP, To = FAR, Handles = { Vector2.new(308.3, -6.2), Vector2.new(318, 6.2) }, Wide = { 1.1, 1.9, 2.8, 3.4, 3.7 } },
	{ From = FAR, To = FAR_LOW, Handles = { Vector2.new(315, 18.5), Vector2.new(297, 27.8) }, Wide = { 3.6, 3.1, 2.9, 2.2, 1.2 } },
	{ From = DEEP_RIGHT, To = DEEP_LEFT },
	{ From = DEEP_LEFT, To = DEEP },
	{ From = DEEP, To = DEEP_TIP, Handles = { Vector2.new(-10.2, 26.4), Vector2.new(-23, 17.2) }, Wide = { 2.4, 2.5, 2.2, 1.7, 1.4 } },
}
-- The small black star is two long diamonds, from tip to tip. These are both sides of each.
local STAR = {
	{
		{ Vector2.new(-17.9, 12.5), Vector2.new(0.3, 11.2), Vector2.new(7.8, 11), Vector2.new(17.8, 12.5) },
		{ Vector2.new(-17.9, 12.5), Vector2.new(-1, 13.9), Vector2.new(6.8, 13.8), Vector2.new(17.8, 12.5) },
	},
	{
		{ Vector2.new(9.6, -7), Vector2.new(3.1, 8.3), Vector2.new(0.2, 16), Vector2.new(-2.6, 32.5) },
		{ Vector2.new(9.6, -7), Vector2.new(6.7, 8.3), Vector2.new(4.2, 15.8), Vector2.new(-2.6, 32.5) },
	},
}
-- The fine pattern fills the star, but stays away from the top of the band and from the point.
local PATTERN_END = {
	Vector2.new(12, -8.2), Vector2.new(298.75, -8.2), Vector2.new(306.25, 2.5), Vector2.new(311.9, 7.5),
	Vector2.new(318.75, 12.5), Vector2.new(262.5, 33), Vector2.new(-3, 35.5),
}
-- Where light shines out from behind: a middle, and half of the width and height.
local LIGHTS = {
	{ Vector2.new(156, 13), Vector2.new(142, 21) },
	{ Vector2.new(-1, 14), Vector2.new(13, 13) },
	{ Vector2.new(-24, 12.4), Vector2.new(4, 2.5) },
	{ Vector2.new(-6, 41), Vector2.new(1.5, 5) },
	{ Vector2.new(312, 13), Vector2.new(8, 3) },
}
local TITLE = { Left = 31, Right = 285, Middle = 12.6, Size = 27.6 }
local SHIFT = 1.15 -- pixels to the right of the menu's corner
local LINE, FADE = 0.32, 0.38 -- how bright the thin line is, and which share of it fades out on the right

-- A place in the middle of a line, and the direction it goes in there.
local function getMiddle(ink: Ink, t: number): (Vector2, Vector2)
	local from, to = ink.From[1]:Lerp(ink.From[2], 0.5), ink.To[1]:Lerp(ink.To[2], 0.5)
	local handles = ink.Handles or { from:Lerp(to, 1 / 3), from:Lerp(to, 2 / 3) }
	local first, middle, last = from:Lerp(handles[1], t), handles[1]:Lerp(handles[2], t), handles[2]:Lerp(to, t)
	local before, after = first:Lerp(middle, t), middle:Lerp(last, t)
	return before:Lerp(after, t), (after - before).Unit
end

-- The middle of the ink, as many short lines around a shape.
local function getOutline(...: { Ink }): { Vector2 }
	local shape: { Vector2 } = {}
	for _, lines in { ... } do
		for _, ink in lines do
			local steps = if ink.Handles then 14 else 1
			for step = 0, steps do
				table.insert(shape, (getMiddle(ink, step / steps)))
			end
		end
	end
	return shape
end

-- Calls found with the start and end of every part of the shape, for each row of pixels.
local function eachRow(shape: { Vector2 }, scale: number, found: (y: number, from: number, to: number) -> ())
	local top, bottom = math.huge, -math.huge
	for _, point in shape do
		top = math.min(top, point.Y * scale)
		bottom = math.max(bottom, point.Y * scale)
	end
	for y = math.floor(top), math.ceil(bottom) - 1 do
		local height = (y + 0.5) / scale
		local crossings: { number } = {}
		for index, from in shape do
			local to = shape[index % #shape + 1]
			if (from.Y <= height) ~= (to.Y <= height) then
				table.insert(crossings, (from.X + (to.X - from.X) * (height - from.Y) / (to.Y - from.Y)) * scale)
			end
		end
		table.sort(crossings)
		for index = 1, #crossings - 1, 2 do
			found(y, crossings[index], crossings[index + 1])
		end
	end
end

export type Banner = {
	Title: TextLabel,
	setTheme: (theme: UiStyle.Theme) -> (), -- the dark and the bright colour of the waves
	-- Draws all of it, if this is new. The line goes from its place to the right end of its size.
	draw: (scale: number, line: { Position: Vector2, Size: Vector2 }) -> (),
	shine: (time: number) -> (), -- call it in every frame
}

local Banner = {}

-- The menu must stand on whole pixels, or the fine pattern looks uneven.
function Banner.create(menu: GuiObject, title: string): Banner
	local White, InkColor = UiStyle.Colors.White, UiStyle.Colors.Outline
	local frame = Instance.new("Frame")
	frame.Name = "Banner"
	frame.BackgroundTransparency = 1
	frame.ZIndex = 5
	frame.Parent = menu

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextScaled = true
	label.ZIndex = 5
	UiStyle.text(label, 3)
	label.Text = title
	local limit = Instance.new("UITextSizeConstraint")
	limit.Parent = label
	UiStyle.fadeLetters(label)
	label.Parent = frame

	type Wave = { Gradient: UIGradient, Shade: number, Start: number, Size: number }
	local waves: { Wave } = {}
	local art: Frame? = nil
	local shownScale = 0
	local shownWidth = 0
	local dark, bright = UiStyle.Themes.Gold.Dark, UiStyle.Themes.Gold.Bright
	local lastTime = 0

	local function shine(time: number)
		lastTime = time
		for _, wave in waves do
			wave.Gradient.Offset = Vector2.new(wave.Size * ((wave.Start + time / WAVE_TIME) % 1) - 0.5, 0)
		end
	end

	local function paint()
		for _, wave in waves do
			local low, high = InkColor:Lerp(dark, wave.Shade), InkColor:Lerp(bright, wave.Shade)
			wave.Gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, low),
				ColorSequenceKeypoint.new(0.5, high),
				ColorSequenceKeypoint.new(1, low),
			})
		end
	end

	local function draw(scale: number, line: { Position: Vector2, Size: Vector2 })
		if art then
			art:Destroy()
		end
		table.clear(waves)
		local new = Instance.new("Frame")
		new.Name = "Art"
		new.BackgroundTransparency = 1
		art = new

		local function addLayer(name: string, order: number): Frame
			local layer = Instance.new("Frame")
			layer.Name = name
			layer.BackgroundTransparency = 1
			layer.ZIndex = order
			layer.Parent = new
			return layer
		end
		local function addRow(layer: Frame, x: number, toX: number, y: number, height: number, color: Color3): Frame
			local row = Instance.new("Frame")
			row.Name = "Row"
			row.Position = UDim2.fromOffset(x, y)
			row.Size = UDim2.fromOffset(toX - x, height)
			row.BackgroundColor3 = color
			row.BorderSizePixel = 0
			row.Parent = layer
			return row
		end
		-- Colours something from x to toX with the waves.
		local function addWave(parent: Instance, x: number, toX: number, y: number, shade: number)
			local size = WAVE * scale
			local gradient = Instance.new("UIGradient")
			gradient.TileMode = Enum.GradientTileMode.Repeat
			gradient.Scale = size / (toX - x)
			gradient.Parent = parent
			table.insert(waves, { Gradient = gradient, Shade = shade, Start = 0.5 - (x + y * LEAN) / size, Size = gradient.Scale })
		end
		-- A line through some places. It is smooth with the direction that it goes in at each of them.
		local function stroke(layer: Frame, places: { Vector2 }, thickness: number, ways: { Vector2 }?)
			local points = {}
			for index, place in places do
				local before, after = places[index - 1], places[index + 1]
				local back, on = Vector2.zero, Vector2.zero
				if ways then
					back = if before then ways[index] * (before - place).Magnitude * scale / -3 else back
					on = if after then ways[index] * (after - place).Magnitude * scale / 3 else on
				end
				points[index] = Path2DControlPoint.new(
					UDim2.fromOffset(place.X * scale, place.Y * scale),
					UDim2.fromOffset(back.X, back.Y),
					UDim2.fromOffset(on.X, on.Y)
				)
			end
			local line = Instance.new("Path2D")
			line.Color3, line.Thickness = InkColor, thickness
			line:SetControlPoints(points)
			line.Parent = layer
		end

		-- The light behind it, and the line below the title bar.
		local back = addLayer("Light", 0)
		local shift = Vector2.new(math.round(SHIFT * scale), 0)
		frame.Position = UDim2.fromOffset(shift.X, 0)
		local start, size = line.Position - shift, line.Size
		addWave(addRow(back, start.X, start.X + size.X, start.Y, size.Y, White), start.X, start.X + size.X, start.Y, LINE)
		local fadeOut = addRow(back, start.X + size.X * (1 - FADE), start.X + size.X, start.Y, size.Y, InkColor)
		local cover = Instance.new("UIGradient")
		cover.Transparency = NumberSequence.new(1, 0)
		cover.Parent = fadeOut
		for _, light in LIGHTS do
			local from, half = (light[1] - light[2]) * scale, light[2] * scale
			local box = addRow(back, from.X, from.X + half.X * 2, from.Y, half.Y * 2, dark)
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0, math.min(half.X, half.Y, 12))
			round.Parent = box
			local glow = Instance.new("UIShadow")
			glow.Color = White
			glow.Transparency = 0.35
			glow.BlurRadius = UDim.new(0, 18 * scale)
			glow.Spread = UDim2.fromOffset(6 * scale, 6 * scale)
			addWave(glow, from.X, from.X + half.X * 2, from.Y + half.Y, 1)
			glow.Parent = box
		end

		-- The colour, up to the middle of the ink.
		for order, lines in { SECOND, FIRST } do
			local layer = addLayer("Color", order)
			eachRow(getOutline(TOP, lines), scale, function(y, from, to)
				addWave(addRow(layer, from, to, y, 1.5, White), from, to, y, if order == 1 then UNDER else 1)
			end)
		end

		-- A fine checkerboard.
		local pattern = addLayer("Pattern", 3)
		local shape = getOutline({ FIRST[#FIRST], TOP[1] })
		table.move(PATTERN_END, 1, #PATTERN_END, #shape + 1, shape)
		eachRow(shape, scale, function(y, from, to)
			local x, toX = math.ceil(from), math.floor(to)
			if toX - x >= 2 then
				UiStyle.addChecker(pattern, x, toX, y, 0.2)
			end
		end)

		-- Each line of ink is some strokes beside each other, from its outer edge to its inner one.
		local lines = addLayer("Ink", 4)
		for _, part in { TOP, FIRST, SECOND } do
			for _, ink in part do
				local from, to, wide = ink.From, ink.To, ink.Wide
				local widest = if wide then math.max(table.unpack(wide)) else math.max((from[1] - from[2]).Magnitude, (to[1] - to[2]).Magnitude) * 0.9
				local count = math.max(math.ceil((widest * scale / PEN - 1) / 0.5), 1)
				for index = 0, count do
					local share = index / count
					local function getEnd(sides: Corner): Vector2
						local inset = math.min(PEN / 2 / math.max((sides[1] - sides[2]).Magnitude * scale, 0.01), 0.5)
						return sides[1]:Lerp(sides[2], inset + share * (1 - inset * 2))
					end
					local places, ways = { getEnd(from) }, {}
					if wide then
						for step = 1, STEPS - 1 do
							local place, way = getMiddle(ink, step / STEPS)
							places[step + 1] = place + Vector2.new(way.Y, -way.X) * (0.5 - share) * math.max(wide[step] - PEN / scale, 0)
							ways[step + 1] = way
						end
					end
					table.insert(places, getEnd(to))
					ways[1], ways[#places] = select(2, getMiddle(ink, 0)), select(2, getMiddle(ink, 1))
					stroke(lines, places, if index == 0 or index == count then PEN else PEN * 1.4, ways)
				end
			end
		end
		for _, sides in STAR do
			local count = math.ceil((sides[1][2] - sides[2][2]).Magnitude * scale / PEN / 0.5)
			for index = 0, count do
				local places = {}
				for place, point in sides[1] do
					places[place] = point:Lerp(sides[2][place], index / count)
				end
				stroke(lines, places, PEN)
			end
		end

		label.Position = UDim2.fromOffset(TITLE.Left * scale, TITLE.Middle * scale)
		label.Size = UDim2.fromOffset((TITLE.Right - TITLE.Left) * scale, TITLE.Size * 1.2 * scale)
		limit.MaxTextSize = math.floor(TITLE.Size * scale)
		new.Parent = frame
		paint()
		shine(lastTime)
	end

	return {
		Title = label,
		setTheme = function(theme: UiStyle.Theme)
			dark, bright = theme.Dark, theme.Bright
			paint()
		end,
		draw = function(scale: number, line: { Position: Vector2, Size: Vector2 })
			if scale ~= shownScale or line.Size.X ~= shownWidth then
				shownScale, shownWidth = scale, line.Size.X
				draw(scale, line)
			end
		end,
		shine = shine,
	}
end

return Banner
