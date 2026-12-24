--!strict
-- The long banner with the title of a menu: two blades on top of each other, cut off at a slant, with
-- a throwing star beside the title. The shape is our own design. Two colours run through all of it in waves that slide to the right, like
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
local TIP = corner(-50, 12.5, -46.61, 12.57)
local LEFT, RIGHT = corner(6, -15.5, 6.127, -13.1), corner(318, -17.5, 313.7, -15.07)
local LOW_RIGHT, LOW_LEFT = corner(284, 39, 282.6, 36.6), corner(0, 38, 0.104, 35.6)
-- A second blade lies under it, a little to the right.
local FAR_TOP, FAR = corner(318, -17.5, 317, -15.3), corner(331, -17.5, 326, -14.7)
local DEEP_RIGHT, DEEP_LEFT = corner(293.5, 44.5, 291.9, 41.69), corner(3, 43.5, 3.086, 41.1)
local DEEP_TIP = corner(-50, 12.5, -49, 12.5)

-- A line of ink from one corner to the next, clockwise. A curved one has a handle for each end, and how
-- thick it is on the way.
type Ink = { From: Corner, To: Corner, Handles: { Vector2 }?, Wide: { number }? }
local TOP: { Ink } = {
	{ From = TIP, To = LEFT, Handles = { Vector2.new(-38, 1), Vector2.new(-14, -13.5) }, Wide = { 2.2, 2.6, 2.8, 2.7, 2.5 } },
	{ From = LEFT, To = RIGHT },
}
local FIRST: { Ink } = {
	{ From = RIGHT, To = LOW_RIGHT },
	{ From = LOW_RIGHT, To = LOW_LEFT },
	{ From = LOW_LEFT, To = TIP, Handles = { Vector2.new(-18, 36.5), Vector2.new(-38, 25) }, Wide = { 2.5, 2.7, 2.8, 2.6, 2.2 } },
}
local SECOND: { Ink } = {
	{ From = FAR_TOP, To = FAR },
	{ From = FAR, To = DEEP_RIGHT },
	{ From = DEEP_RIGHT, To = DEEP_LEFT },
	{ From = DEEP_LEFT, To = DEEP_TIP, Handles = { Vector2.new(-19, 42), Vector2.new(-40, 28) }, Wide = { 2.4, 2.4, 2.2, 1.8, 1.4 } },
}
-- The throwing star beside the title: one of its four blades, as its two sides from the middle to the
-- tip, and the round hole.
local STAR = { Middle = Vector2.new(8, 12.4), Hole = 6.2 }
local BLADE = {
	{ Vector2.new(-4.6, 0), Vector2.new(-3.4, -7.5), Vector2.new(3.4, -16) },
	{ Vector2.new(4.6, 0), Vector2.new(5, -7), Vector2.new(3.4, -16) },
}
-- The fine pattern fills the blade, but stays away from its edges.
local PATTERN_END = { Vector2.new(8, -11), Vector2.new(301, -12), Vector2.new(274, 33.5), Vector2.new(2, 34) }
-- Where light shines out from behind: a middle, and half of the width and height.
local LIGHTS = {
	{ Vector2.new(152, 13), Vector2.new(142, 21) },
	{ Vector2.new(-14, 13), Vector2.new(18, 11) },
	{ Vector2.new(303, 8), Vector2.new(10, 14) },
}
local TITLE = { Left = 37, Right = 283, Middle = 12.6, Size = 27.6 }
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
		for turn = 0, 3 do
			local function turned(point: Vector2): Vector2
				local angle = math.rad(turn * 90)
				return STAR.Middle + Vector2.new(point.X * math.cos(angle) - point.Y * math.sin(angle), point.X * math.sin(angle) + point.Y * math.cos(angle))
			end
			local count = math.ceil((BLADE[1][1] - BLADE[2][1]).Magnitude * scale / PEN / 0.5)
			for index = 0, count do
				local places = {}
				for place, point in BLADE[1] do
					places[place] = turned(point:Lerp(BLADE[2][place], index / count))
				end
				stroke(lines, places, PEN)
			end
		end
		local wide = STAR.Hole * scale
		local at = STAR.Middle * scale - Vector2.new(wide, wide) / 2
		local hole = addRow(addLayer("Hole", 5), at.X, at.X + wide, at.Y, wide, White)
		local circle = Instance.new("UICorner")
		circle.CornerRadius = UDim.new(0.5, 0)
		circle.Parent = hole
		addWave(hole, at.X, at.X + wide, at.Y + wide / 2, 1)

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
