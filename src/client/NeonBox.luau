--!strict
-- Makes a box from UiStyle glow like a neon sign, for heroes and relics: a bright edge of two colours
-- that blend, the same colours half as bright inside it, light around it, and comic dots. The dots are
-- thickest in the top left corner, and those thick parts sweep across the box one after the other,
-- like waves, without a pause.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local ANGLE = 55 -- degrees, of the blend and the sweep
local SWEEP_TIME = 3 -- seconds from one wave to the next
local STEPS = 100 -- pictures in that time
local REACH = 0.8 -- how far the thick part fades out, as a share of the box
local GAP = 1.45 -- from one thick part to the next. Less than REACH * 2, so there are always some dots.
local DELAY = 0.0011 -- seconds for each pixel to the right and down, so the shine crosses a whole list
-- The same dots three times, each layer with a thicker line around them, and how strong the pattern
-- has to be there before the layer shows. Together they look like dots that grow and shrink.
local LAYERS = { { Line = 0, From = 0.04, To = 0.3 }, { Line = 0.25, From = 0.35, To = 0.6 }, { Line = 0.5, From = 0.66, To = 0.92 } }
-- The dots are letters: a dot and a space, and the other way round on every second line. Letters only
-- come in whole sizes, so this one is measured, and bigger ones are for boxes that are scaled up.
local TEXT_SIZE, LINE_HEIGHT = 5, 0.5475
local LETTER, LINE = 2.757, 2.717 -- pixels from one to the next
local START = Vector2.new(-2, -4) -- where the letters begin, from the corner of the box
local FIRST = START + Vector2.new(LETTER / 2, 3.1) -- the middle of the first letter
local MANY = 6 -- with more boxes than this on screen, only half of them change in each frame
local KEEP_IN = 1.6 -- pixels between the middle of a dot and the edge of a round corner
local INSIDE = 0.5 -- how bright the box is next to its edge, and the dots next to the box
local OFF = 0.4 -- how bright everything is with the light off
local HERO_EDGE, RELIC_EDGE, CHOSEN_EDGE = 2.5, 2.1, 0.5 -- pixels, and how much thicker a chosen one gets

-- The two colours of each rarity. Config has the soft ones, for text.
local HEROES: { [string]: { Color3 } } = {
	Rare = { Color3.fromRGB(50, 225, 255), Color3.fromRGB(35, 90, 255) },
	Epic = { Color3.fromRGB(255, 90, 235), Color3.fromRGB(125, 50, 255) },
	Legendary = { Color3.fromRGB(255, 236, 60), Color3.fromRGB(255, 125, 15) },
	Ascendant = { Color3.fromRGB(255, 125, 45), Color3.fromRGB(255, 15, 65) },
	Arcane = { Color3.fromRGB(150, 255, 100), Color3.fromRGB(0, 225, 215) },
}
local RELICS: { [string]: { Color3 } } = {
	Common = { Color3.fromRGB(226, 234, 248), Color3.fromRGB(112, 126, 160) },
	Uncommon = { Color3.fromRGB(190, 255, 70), Color3.fromRGB(20, 185, 85) },
	Rare = HEROES.Rare,
	Fabled = HEROES.Epic,
	Divine = HEROES.Legendary,
}
local PICKED = { Color3.fromRGB(255, 70, 60), Color3.fromRGB(214, 24, 34) } -- to sell

export type Neon = {
	setLit: (lit: boolean) -> (), -- off is a dark version of the same colours, without glow or shine
	setPicked: () -> (), -- plain red, until setLit
	setSelected: (selected: boolean) -> (), -- a thicker edge
	destroy: () -> (), -- back to a plain box
}

-- As many dots as fit, because drawing more costs speed. Roblox can't cut them off along a round
-- corner, so the ones outside of it are left out. The size is for letters of TEXT_SIZE.
local patterns: { [string]: string } = {}
local function getPattern(size: Vector2, radius: number): string
	local key = `{size.X} {size.Y} {radius}`
	local known = patterns[key]
	if known then
		return known
	end
	local half = size / 2
	local lines: { string } = {}
	for line = 0, math.ceil((size.Y - FIRST.Y) / LINE) do
		local letters: { string } = {}
		for letter = 0, math.ceil((size.X - FIRST.X) / LETTER) do
			local place = FIRST + Vector2.new(letter * LETTER, line * LINE)
			-- How far it is past the middle of the nearest round corner.
			local past = (place - half):Abs() - half + Vector2.new(radius, radius)
			local isOutside = past.X > 0 and past.Y > 0 and past.Magnitude > radius - KEEP_IN
			table.insert(letters, if (letter + line) % 2 == 0 and not isOutside then "●" else " ")
		end
		table.insert(lines, table.concat(letters))
	end
	patterns[key] = table.concat(lines, "\n")
	return patterns[key]
end

type Dots = { Box: GuiObject, Parents: { GuiBase2d }, Fades: { UIGradient }, Step: number, Lit: boolean, Turn: number }

-- A colour from the first to the last one, with less light.
local function blend(first: Color3, last: Color3, light: number): ColorSequence
	return ColorSequence.new(Color3.new():Lerp(first, light), Color3.new():Lerp(last, light))
end

-- Covers the whole box, also under its padding. Grow is for something inside with its own scale.
local function cover(item: Frame, box: GuiObject, grow: number)
	local padding = box:FindFirstChildOfClass("UIPadding")
	local start, both = Vector2.zero, Vector2.zero
	if padding then -- buttons have some
		start = Vector2.new(padding.PaddingLeft.Offset, padding.PaddingTop.Offset)
		both = start + Vector2.new(padding.PaddingRight.Offset, padding.PaddingBottom.Offset)
	end
	item.Position = UDim2.fromOffset(-start.X, -start.Y)
	item.Size = UDim2.new(grow, both.X * grow, grow, both.Y * grow)
end

local NeonBox = {}

-- What something on screen is inside of, for isShown.
function NeonBox.getParents(item: Instance): { GuiBase2d }
	local parents: { GuiBase2d } = {}
	local above = item.Parent
	while above and above:IsA("GuiBase2d") do
		table.insert(parents, above)
		above = above.Parent
	end
	return parents
end

-- Whether the player can see any of it: nothing around it is hidden, or cuts it off.
function NeonBox.isShown(item: GuiObject, parents: { GuiBase2d }): boolean
	if not item.Visible then
		return false
	end
	local top = item.AbsolutePosition
	local bottom = top + item.AbsoluteSize
	for _, parent in parents do
		if parent:IsA("LayerCollector") then
			if not parent.Enabled then
				return false
			end
		elseif parent:IsA("GuiObject") then
			if not parent.Visible then
				return false
			elseif parent:IsA("ScrollingFrame") then
				local low = parent.AbsolutePosition
				local high = low + parent.AbsoluteSize
				if bottom.X < low.X or bottom.Y < low.Y or top.X > high.X or top.Y > high.Y then
					return false
				end
			end
		end
	end
	return true
end

-- How see-through each layer is, at every step of the sweep. Step 0 is the pattern at rest.
local sweep: { [number]: { NumberSequence } } = {}
for step = 0, STEPS - 1 do
	local moved = step / STEPS * GAP -- the last step looks the same as the first
	sweep[step] = {}
	for index, layer in LAYERS do
		local points: { NumberSequenceKeypoint } = {}
		for point = 0, 16 do
			local place = point / 16
			-- The thick part that leaves, and the next one that comes in behind it.
			local far = math.min(math.abs(place - moved), math.abs(place - moved + GAP), math.abs(place - moved - GAP))
			local strength = math.max(1 - far / REACH, 0)
			local shown = math.clamp((strength - layer.From) / (layer.To - layer.From), 0, 1)
			table.insert(points, NumberSequenceKeypoint.new(place, 1 - shown * 0.9))
		end
		sweep[step][index] = NumberSequence.new(points)
	end
end

local allDots: { [Frame]: Dots } = {}
local frames, shown, nextTurn = 0, 0, 0

local function setStep(dots: Dots, step: number)
	if dots.Step ~= step then
		dots.Step = step
		for index, fade in dots.Fades do
			fade.Transparency = sweep[step][index]
		end
	end
end

local function addDots(box: GuiObject): (Frame, Dots)
	local frame = Instance.new("Frame")
	frame.Name = "Dots"
	frame.BackgroundTransparency = 1
	frame.ClipsDescendants = true

	local fades: { UIGradient } = {}
	local labels: { TextLabel } = {}
	for _, layer in LAYERS do
		local label = Instance.new("TextLabel")
		label.Name = "Layer"
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Code
		label.LineHeight = LINE_HEIGHT
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextColor3 = UiStyle.Colors.White -- the gradient has the colour
		table.insert(labels, label)
		local fade = Instance.new("UIGradient")
		fade.Rotation = ANGLE
		if layer.Line > 0 then
			label.TextTransparency = 1 -- only the line, around the dots of the first layer
			local line = Instance.new("UIStroke")
			line.Color = UiStyle.Colors.White
			line.Parent = label
			fade.Parent = line
		else
			fade.Parent = label
		end
		table.insert(fades, fade)
		label.Parent = frame
	end
	frame.Parent = box
	local parents = NeonBox.getParents(frame)
	local corner = box:FindFirstChildOfClass("UICorner")
	-- Undoes the scale of a menu for the letters, which would be rounded down to a smaller size.
	local undo = Instance.new("UIScale")
	undo.Parent = frame
	local function fit()
		-- The letters do grow and shrink with a box that is pressed or pops, so that part doesn't count.
		local lasting, passing = 1, 1
		for _, parent in parents do
			local resize = parent:FindFirstChildOfClass("UIScale")
			if resize and resize.Name == "PopScale" then
				local rest = parent:GetAttribute("RestSize")
				local size = if type(rest) == "number" then rest else 1
				lasting *= size
				passing *= resize.Scale / size
			elseif resize then
				lasting *= resize.Scale
			end
		end
		if lasting < 0.01 or passing < 0.01 then
			return
		end
		local letters = math.max(math.floor(TEXT_SIZE * lasting + 0.01), TEXT_SIZE)
		local zoom = letters / TEXT_SIZE
		local size = box.AbsoluteSize / passing / zoom
		size = Vector2.new(math.round(size.X), math.round(size.Y))
		if size.X < 1 or size.Y < 1 or size.X > 500 or size.Y > 500 then
			return
		end
		undo.Scale = 1 / lasting
		cover(frame, box, lasting)
		local radius = if corner
			then corner.CornerRadius.Offset * lasting / zoom + corner.CornerRadius.Scale * math.min(size.X, size.Y)
			else 0
		local pattern = getPattern(size, radius)
		for index, label in labels do
			label.Position = UDim2.fromOffset(START.X * zoom, START.Y * zoom)
			label.Size = UDim2.new(1, -2 * START.X * zoom, 1, -2 * START.Y * zoom)
			label.TextSize = letters + 0.05 -- or a tiny bit too little becomes a whole size less
			label.Text = pattern
			local line = label:FindFirstChildOfClass("UIStroke")
			if line then
				line.Thickness = LAYERS[index].Line * zoom
			end
		end
	end
	box:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	nextTurn = 1 - nextTurn
	local dots: Dots = { Box = box, Parents = parents, Fades = fades, Step = -1, Lit = true, Turn = nextTurn }
	setStep(dots, 0)
	allDots[frame] = dots
	frame.Destroying:Connect(function()
		allDots[frame] = nil
	end)
	return frame, dots
end

RunService.RenderStepped:Connect(function()
	local still = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	local now = os.clock()
	frames += 1
	local isMany = shown > MANY
	shown = 0
	for _, dots in allDots do
		if not NeonBox.isShown(dots.Box, dots.Parents) then
			continue
		end
		shown += 1
		if isMany and dots.Turn ~= frames % 2 then
			continue
		end
		local step = 0
		if not still and dots.Lit then
			local place = dots.Box.AbsolutePosition
			local time = (now - (place.X + place.Y) * DELAY) % SWEEP_TIME
			step = math.floor(time / SWEEP_TIME * STEPS) % STEPS
		end
		setStep(dots, step)
	end
end)

-- Call this once the box is on screen, and before adding pictures or text to it, because the light
-- has to be behind them. Text on it is easiest to read in white.
local function light(box: GuiObject, colors: { Color3 }, thickness: number): Neon
	local first, last = colors[1], colors[2]
	local White = UiStyle.Colors.White
	local added: { Instance } = {}

	local shine = box:FindFirstChild("Shine") :: UIGradient
	local border = box:FindFirstChild("Border") :: UIStroke
	local before = { Color = shine.Color, Rotation = shine.Rotation }
	box:SetAttribute("OwnRim", true)
	box.BackgroundColor3 = White
	box.BackgroundTransparency = 0
	shine.Rotation = ANGLE

	local halo = Instance.new("UIShadow") -- the light that shines out of the box
	halo.Name = "Glow"
	halo.Color = first:Lerp(last, 0.5)
	halo.Transparency = 0.35
	halo.BlurRadius = UDim.new(0, 16)
	halo.Spread = UDim2.fromOffset(4, 4)
	halo.ZIndex = -2 -- behind the thin line of ink around the box
	table.insert(added, halo)

	local frame, dots = addDots(box)
	table.insert(added, frame)

	-- The edge is the brightest, like the tube of a neon sign. It is on top of the dots, so it cuts them
	-- off, and the box's own border is hidden.
	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundTransparency = 1
	cover(rim, box, 1)
	local corner = box:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = rim
	end
	local line = border:Clone()
	line:ClearAllChildren()
	line.Color = White
	line.Thickness = thickness
	line.Parent = rim
	local tube = Instance.new("UIGradient")
	tube.Rotation = ANGLE
	tube.Parent = line
	rim.Parent = box
	table.insert(added, rim)
	border.Enabled = false

	local function paint(from: Color3, to: Color3, light: number)
		tube.Color = blend(from, to, light)
		shine.Color = blend(from, to, light * INSIDE)
		for _, fade in dots.Fades do
			fade.Color = blend(from, to, light * INSIDE * INSIDE)
		end
	end
	local function setLit(on: boolean)
		paint(first, last, if on then 1 else OFF)
		halo.Parent = if on then box else nil
		dots.Lit = on
	end
	setLit(true)
	return {
		setLit = setLit,
		setPicked = function()
			setLit(false)
			paint(PICKED[1], PICKED[2], 1)
		end,
		setSelected = function(on: boolean)
			line.Thickness = if on then thickness + CHOSEN_EDGE else thickness
		end,
		destroy = function()
			for _, item in added do
				item:Destroy()
			end
			shine.Color, shine.Rotation = before.Color, before.Rotation
			border.Enabled = true
			box:SetAttribute("OwnRim", nil)
		end,
	}
end

-- The deeper one of the two colours of a rarity, for a hero or a relic.
function NeonBox.getColor(rarity: string, isRelic: boolean): Color3
	return ((if isRelic then RELICS else HEROES)[rarity] or HEROES.Rare)[2]
end

-- In the colours of a hero's rarity, such as "Epic".
function NeonBox.hero(box: GuiObject, rarity: string): Neon
	return light(box, HEROES[rarity] or HEROES.Rare, HERO_EDGE)
end

-- In the colours of a relic's rarity, such as "Fabled".
function NeonBox.relic(box: GuiObject, rarity: string): Neon
	return light(box, RELICS[rarity] or RELICS.Common, RELIC_EDGE)
end

return NeonBox
