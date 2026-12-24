--!strict
-- Makes a box from UiStyle glow like a neon sign, for heroes and relics: two colours that blend, a
-- bright edge, light around it, and comic dots. The dots are thickest in the top left corner, and
-- those thick parts sweep across the box one after the other, like waves, without a pause.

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
local LAYERS = { { Line = 0, From = 0.04, To = 0.3 }, { Line = 0.55, From = 0.35, To = 0.6 }, { Line = 1.1, From = 0.66, To = 0.92 } }
-- The dots are letters: a dot and a space, and the other way round on every second line.
local TEXT_SIZE, LINE_HEIGHT = 6, 0.62
local LETTER, LINE = 3.285, TEXT_SIZE * LINE_HEIGHT -- pixels from one to the next, measured
local START = Vector2.new(-3, -4) -- where the letters begin, from the corner of the box
local FIRST = START + Vector2.new(LETTER / 2, 3.5) -- the middle of the first letter
local KEEP_IN = 1.6 -- pixels between the middle of a dot and the edge of a round corner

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

export type Neon = {
	setLit: (lit: boolean) -> (), -- off is a dark version of the same colours, without glow or shine
	setPicked: () -> (), -- plain red, until setLit
	setSelected: (selected: boolean) -> (), -- a white edge
	destroy: () -> (), -- back to a plain box
}

-- As many dots as fit, because drawing more costs speed. Roblox can't cut them off along a round
-- corner, so the ones outside of it are left out.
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

type Dots = { Box: GuiObject, Parents: { GuiBase2d }, Fades: { UIGradient }, Step: number, Lit: boolean }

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

local function setStep(dots: Dots, step: number)
	if dots.Step ~= step then
		dots.Step = step
		for index, fade in dots.Fades do
			fade.Transparency = sweep[step][index]
		end
	end
end

local function addDots(box: GuiObject, color: Color3): (Frame, Dots)
	local frame = Instance.new("Frame")
	frame.Name = "Dots"
	local padding = box:FindFirstChildOfClass("UIPadding")
	local left, top, right, bottom = UDim.new(), UDim.new(), UDim.new(), UDim.new()
	if padding then -- buttons have some, and the dots go under it
		left, top, right, bottom = padding.PaddingLeft, padding.PaddingTop, padding.PaddingRight, padding.PaddingBottom
	end
	frame.Position = UDim2.fromOffset(-left.Offset, -top.Offset)
	frame.Size = UDim2.new(1, left.Offset + right.Offset, 1, top.Offset + bottom.Offset)
	frame.BackgroundTransparency = 1
	frame.ClipsDescendants = true

	local fades: { UIGradient } = {}
	local labels: { TextLabel } = {}
	for _, layer in LAYERS do
		local label = Instance.new("TextLabel")
		label.Name = "Layer"
		label.Position = UDim2.fromOffset(START.X, START.Y)
		label.Size = UDim2.new(1, -2 * START.X, 1, -2 * START.Y)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Code
		label.TextSize = TEXT_SIZE
		label.LineHeight = LINE_HEIGHT
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextColor3 = color
		table.insert(labels, label)
		local fade = Instance.new("UIGradient")
		fade.Rotation = ANGLE
		if layer.Line > 0 then
			label.TextTransparency = 1 -- only the line, around the dots of the first layer
			local line = Instance.new("UIStroke")
			line.Color = color
			line.Thickness = layer.Line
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
	local function fit()
		-- The letters grow and shrink with the box when it is pressed or pops, so that doesn't count.
		local scale = 1
		for _, parent in parents do
			local resize = parent:FindFirstChildOfClass("UIScale")
			scale *= if resize then resize.Scale else 1
		end
		local size = box.AbsoluteSize / math.max(scale, 0.01)
		size = Vector2.new(math.round(size.X), math.round(size.Y))
		if size.X < 1 or size.Y < 1 or size.X > 500 or size.Y > 500 then
			return
		end
		local radius = if corner then corner.CornerRadius.Offset + corner.CornerRadius.Scale * math.min(size.X, size.Y) else 0
		local pattern = getPattern(size, radius)
		for _, label in labels do
			label.Text = pattern
		end
	end
	box:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local dots: Dots = { Box = box, Parents = parents, Fades = fades, Step = -1, Lit = true }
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
	for _, dots in allDots do
		local step = 0
		if not still and dots.Lit then
			local place = dots.Box.AbsolutePosition
			local time = (now - (place.X + place.Y) * DELAY) % SWEEP_TIME
			step = math.floor(time / SWEEP_TIME * STEPS) % STEPS
		end
		if dots.Step ~= step and NeonBox.isShown(dots.Box, dots.Parents) then
			setStep(dots, step)
		end
	end
end)

-- Call this once the box is on screen, and before adding pictures or text to it, because the light
-- has to be behind them. Text on it is easiest to read in white.
local function light(box: GuiObject, colors: { Color3 }): Neon
	local first, last = colors[1], colors[2]
	local White, Ink = UiStyle.Colors.White, UiStyle.Colors.Outline
	local added: { Instance } = {}

	local shine = box:FindFirstChild("Shine") :: UIGradient
	local border = box:FindFirstChild("Border") :: UIStroke
	local before = { Color = shine.Color, Rotation = shine.Rotation, Thickness = border.Thickness, Edge = border.Color }
	local metal = border:FindFirstChildOfClass("UIGradient")
	if metal then
		metal.Enabled = false
	end
	box:SetAttribute("OwnRim", true)
	shine.Rotation = ANGLE
	border.Thickness = 2.5
	border.Color = White
	local tube = Instance.new("UIGradient") -- the edge is the brightest, like the tube of a neon sign
	tube.Rotation = ANGLE
	tube.Parent = border
	table.insert(added, tube)

	local halo = Instance.new("UIShadow") -- the light that shines out of the box
	halo.Name = "Glow"
	halo.Color = first:Lerp(last, 0.5)
	halo.BlurRadius = UDim.new(0, 18)
	halo.Spread = UDim2.fromOffset(6, 6)
	halo.ZIndex = -1
	table.insert(added, halo)

	local frame, dots = addDots(box, last:Lerp(Ink, 0.72))
	table.insert(added, frame)

	local function setLit(lit: boolean)
		local dark = if lit then 0.2 else 0.7
		box.BackgroundColor3 = White
		box.BackgroundTransparency = 0
		shine.Color = ColorSequence.new(first:Lerp(Ink, dark), last:Lerp(Ink, dark))
		local bright, edge = if lit then White else Ink, if lit then 0.15 else 0.45
		tube.Color = ColorSequence.new(first:Lerp(bright, edge), last:Lerp(bright, edge))
		halo.Parent = if lit then box else nil
		dots.Lit = lit
	end
	setLit(true)
	return {
		setLit = setLit,
		setPicked = function()
			setLit(false)
			shine.Color = ColorSequence.new(White)
			box.BackgroundColor3 = UiStyle.Colors.Red
		end,
		setSelected = function(selected: boolean)
			tube.Enabled = not selected
			border.Thickness = if selected then 3.5 else 2.5
		end,
		destroy = function()
			for _, item in added do
				item:Destroy()
			end
			shine.Color, shine.Rotation = before.Color, before.Rotation
			border.Color, border.Thickness = before.Edge, before.Thickness
			box:SetAttribute("OwnRim", nil)
			if metal then
				metal.Enabled = true
			end
		end,
	}
end

-- In the colours of a hero's rarity, such as "Epic".
function NeonBox.hero(box: GuiObject, rarity: string): Neon
	return light(box, HEROES[rarity] or HEROES.Rare)
end

-- In the colours of a relic's rarity, such as "Fabled".
function NeonBox.relic(box: GuiObject, rarity: string): Neon
	return light(box, RELICS[rarity] or RELICS.Common)
end

return NeonBox
