--!strict
-- The frame of the Raging Fox on its card after a delivery. It burns: cartoon flames lick around it,
-- a light runs along its gold edge, rays turn behind the fox, foxfire circles the card, and its name
-- is on a ribbon. FoxScene hands it to HeroReveal.
--
-- Everything is drawn with plain frames, so there are no pictures that have to load. A flame is a
-- circle with a pointed tip, and a gradient cuts that tip out of a square. All flames share their
-- layers (first all the ink, then all the red, and so on), so together they look like one fire with one
-- outline. Places and sizes are shares of the card, from its top left corner.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local V2 = Vector2.new
local rgb = Color3.fromRGB
local PI = math.pi
local sin, cos = math.sin, math.cos

local INK, WHITE = UiStyle.Colors.Outline, UiStyle.Colors.White
local GOLD, CREAM = rgb(255, 208, 64), rgb(255, 246, 206)
local RED, ORANGE, YELLOW = rgb(255, 46, 74), rgb(255, 126, 34), rgb(255, 222, 84)
local OUTLINE = 0.026 -- how thick the ink around the flames is

-- What covers what. The card itself is 1.
local GLOW, FIRE, BEHIND, GLINT, FRONT, RIBBON, TOP = -9, -8, -3, 2, 3, 6, 9

-- Flames: where they start, how much they lean over, and how big they are.
type Flame = { X: number, Y: number, Lean: number, Size: number }
local FLAMES: { Flame } = {
	{ X = 0.07, Y = 0.86, Lean = -46, Size = 0.12 },
	{ X = 0.03, Y = 0.67, Lean = -34, Size = 0.14 },
	{ X = 0.03, Y = 0.45, Lean = -27, Size = 0.12 },
	{ X = 0.03, Y = 0.25, Lean = -21, Size = 0.14 },
	{ X = 0.1, Y = 0.08, Lean = -15, Size = 0.14 },
	{ X = 0.3, Y = 0.05, Lean = -7, Size = 0.11 },
	{ X = 0.5, Y = 0.05, Lean = 0, Size = 0.14 },
	{ X = 0.7, Y = 0.05, Lean = 7, Size = 0.11 },
	{ X = 0.9, Y = 0.08, Lean = 15, Size = 0.14 },
	{ X = 0.97, Y = 0.25, Lean = 21, Size = 0.14 },
	{ X = 0.97, Y = 0.45, Lean = 27, Size = 0.12 },
	{ X = 0.97, Y = 0.67, Lean = 34, Size = 0.14 },
	{ X = 0.93, Y = 0.86, Lean = 46, Size = 0.12 },
}
local SPARKS = 6 -- little flames that let go and float up
local WISPS = 3 -- balls of foxfire that circle the card
local STARS = { V2(-0.1, 0.42), V2(1.1, 0.08), V2(1.1, 0.6), V2(-0.05, 0.76), V2(0.62, -0.2) } -- where it twinkles

local function draw(parent: Instance, name: string, middle: Vector2, size: Vector2, color: Color3, order: number): Frame
	local item = Instance.new("Frame")
	item.Name = name
	item.AnchorPoint = V2(0.5, 0.5)
	item.Position = UDim2.fromScale(middle.X, middle.Y)
	item.Size = UDim2.fromScale(size.X, size.Y)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.ZIndex = order
	item.Parent = parent
	return item
end

-- An empty square that moves or turns what is inside. It stays square when the card flips over.
local function createHolder(parent: Instance, name: string, middle: Vector2, size: number): Frame
	local holder = draw(parent, name, middle, V2(size, size), INK, 1)
	holder.BackgroundTransparency = 1
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	return holder
end

local function round(item: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = item
end
local CIRCLE = UDim.new(0.5, 0)

local function outline(item: GuiObject, thickness: number, color: Color3): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = item
	return stroke
end

local function addGradient(parent: Instance, kind: Enum.GradientType, colors: { { any } }?, clear: { { number } }?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Type = kind
	if colors then
		local points = {}
		for _, point in colors do
			table.insert(points, ColorSequenceKeypoint.new(point[1], point[2]))
		end
		gradient.Color = ColorSequence.new(points)
	end
	if clear then
		local points = {}
		for _, point in clear do
			table.insert(points, NumberSequenceKeypoint.new(point[1], point[2]))
		end
		gradient.Transparency = NumberSequence.new(points)
	end
	gradient.Parent = parent
	return gradient
end

-- Cuts a triangle out of a frame. It starts in the middle of the side that faces away from way (in
-- degrees, 90 is down), and half is half of its angle there.
local function cutTip(item: Frame, way: number, half: number)
	local cut = addGradient(item, Enum.GradientType.Conical, nil, { { 0, 1 }, { 0.16, 1 }, { 0.17, 0 }, { 0.83, 0 }, { 0.84, 1 }, { 1, 1 } })
	cut.Scale = half * 2 / 0.66 / 360
	cut.Rotation = way - 180 * cut.Scale
	cut.Offset = V2(math.round(-cos(math.rad(way))), math.round(-sin(math.rad(way)))) / 2
end

-- A drop, with its tip up. A radius of 1 fits the holder. reach is how far away the tip is.
local function addDrop(holder: Frame, radius: number, reach: number, color: Color3, order: number)
	round(draw(holder, "Drop", V2(0.5, 0.5), V2(radius, radius) * 2, color, order), CIRCLE)
	local half = math.asin(1 / reach)
	local tall = radius * (reach - 1 / reach)
	local tip = draw(holder, "Tip", V2(0.5, 0.5 - radius / reach - tall / 2), V2(radius * 2 * cos(half), tall), color, order)
	cutTip(tip, 90, math.deg(half))
end

-- The layers of a flame, from the ink to the hot middle.
local function addFlame(holder: Frame, size: number, reach: number, order: number)
	addDrop(holder, 1 + OUTLINE / size, reach, INK, order)
	addDrop(holder, 1, reach, RED, order + 1)
	addDrop(holder, 0.72, reach, ORANGE, order + 2)
	addDrop(holder, 0.44, reach, YELLOW, order + 3)
end

-- A star with four thin points.
local function addStar(holder: Frame, color: Color3, order: number)
	for way = 0, 270, 90 do
		local along = V2(cos(math.rad(way)), sin(math.rad(way)))
		local isTall = way % 180 == 90
		local tip = draw(holder, "Point", V2(0.5, 0.5) + along * 0.25, if isTall then V2(0.2, 0.5) else V2(0.5, 0.2), color, order)
		cutTip(tip, way + 180, 11.3)
	end
end

-- 0 before a, 1 after b, and in between it shoots a little too far, like something that snaps open.
local function snap(t: number, a: number, b: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

local FoxCard = {}

-- box is the empty box of a card, and all of this goes away together with it. RevealScenes explains
-- what this returns.
function FoxCard.dress(box: Frame)
	local random = Random.new()
	local pixels = box.AbsoluteSize.Y / 170 -- how much smaller or bigger than usual the lines are
	box.BackgroundColor3 = INK
	box.BackgroundTransparency = 0
	local shine = box:FindFirstChild("Shine")
	if shine then
		shine:Destroy()
	end
	local border = box:FindFirstChild("Border")
	if border and border:IsA("UIStroke") then
		border.Color, border.Thickness = INK, 3 * pixels
	end

	----------------------------------------------------------------------
	-- Behind the card: a glow, flames, little flames that let go, and a ring that bursts out
	----------------------------------------------------------------------
	local ember = draw(box, "Glow", V2(0.5, 0.5), V2(0.9, 0.9), RED, GLOW)
	round(ember, UDim.new(0.2, 0))
	local glow = Instance.new("UIShadow")
	glow.Color = rgb(255, 60, 30)
	glow.BlurRadius = UDim.new(0.34, 0)
	glow.Spread = UDim2.fromScale(0.16, 0.16)
	glow.Parent = ember

	local flames: { { Holder: Frame, Look: Flame, Shift: number } } = {}
	for _, look in FLAMES do
		local holder = createHolder(box, "Flame", V2(look.X, look.Y), look.Size)
		addFlame(holder, look.Size, 2.5, FIRE)
		table.insert(flames, { Holder = holder, Look = look, Shift = random:NextNumber(0, 2 * PI) })
	end

	local sparks: { { Holder: Frame, X: number, Y: number, Shift: number, Life: number } } = {}
	for index = 1, SPARKS do
		local holder = createHolder(box, "Spark", V2(0.5, 0.5), 0.05)
		addFlame(holder, 0.05, 2.2, FIRE)
		table.insert(sparks, { Holder = holder, X = 0, Y = 0, Shift = index / SPARKS, Life = -1 })
	end

	local burst = createHolder(box, "Burst", V2(0.5, 0.5), 1)
	round(burst, CIRCLE)
	burst.ZIndex = GLOW
	local ring = outline(burst, 0, GOLD)

	----------------------------------------------------------------------
	-- The card: a gold edge with a light that runs around it, and turning rays
	----------------------------------------------------------------------
	local edge = draw(box, "Edge", V2(0.5, 0.5), V2(0.965, 0.965), WHITE, 1)
	round(edge, UDim.new(0.07, 0))
	local running = addGradient(edge, Enum.GradientType.Conical, { { 0, GOLD }, { 0.3, ORANGE }, { 0.46, GOLD }, { 0.5, WHITE }, { 0.54, GOLD }, { 1, GOLD } })
	local inside = draw(box, "Inside", V2(0.5, 0.5), V2(0.88, 0.88), WHITE, 1)
	round(inside, UDim.new(0.05, 0))
	outline(inside, 2 * pixels, INK)
	local DARK, BRIGHT = rgb(70, 20, 96), rgb(128, 26, 104)
	local rays = addGradient(inside, Enum.GradientType.Conical, { { 0, DARK }, { 0.495, DARK }, { 0.505, BRIGHT }, { 0.99, BRIGHT }, { 1, DARK } })
	rays.TileMode = Enum.GradientTileMode.Repeat
	rays.Scale = 1 / 9
	local heart = draw(box, "Heart", V2(0.5, 0.46), V2(0.88, 0.8), rgb(255, 74, 70), 1)
	addGradient(heart, Enum.GradientType.Radial, nil, { { 0, 0 }, { 0.35, 0.25 }, { 1, 1 } })
	local light = draw(box, "Light", V2(0.5, 0.5), V2(0.88, 0.88), rgb(255, 236, 170), 1)
	round(light, UDim.new(0.05, 0))
	light.BackgroundTransparency = 1

	-- A stripe of light that slides over everything now and then.
	local glint = draw(box, "Glint", V2(0.5, 0.5), V2(0.965, 0.965), WHITE, GLINT)
	round(glint, UDim.new(0.07, 0))
	local stripe = addGradient(glint, Enum.GradientType.Linear, nil, { { 0, 1 }, { 0.4, 1 }, { 0.41, 0.45 }, { 0.5, 0.45 }, { 0.51, 1 }, { 0.54, 1 }, { 0.55, 0.45 }, { 0.58, 0.45 }, { 0.59, 1 }, { 1, 1 } })
	stripe.Rotation = 25
	stripe.Offset = V2(-1.2, 0)

	----------------------------------------------------------------------
	-- In front: foxfire that circles the card, and stars. They come when it has flipped over.
	----------------------------------------------------------------------
	local wisps: { { Holder: Frame, IsFront: boolean } } = {}
	for index = 1, WISPS do
		local holder = createHolder(box, "Wisp", V2(0.5, 0.5), 0.06)
		addDrop(holder, 1.4, 3.4, INK, BEHIND)
		addDrop(holder, 1, 3.4, ORANGE, BEHIND + 1)
		addDrop(holder, 0.6, 3.4, CREAM, BEHIND + 2)
		holder.Visible = false
		wisps[index] = { Holder = holder, IsFront = false }
	end
	local stars: { { Holder: Frame, Shift: number } } = {}
	for index, place in STARS do
		local holder = createHolder(box, "Star", place, 0.2)
		addStar(holder, CREAM, TOP)
		holder.Visible = false
		stars[index] = { Holder = holder, Shift = index * 0.37 }
	end

	----------------------------------------------------------------------
	-- Movement
	----------------------------------------------------------------------
	local now, heat, hot = 0, 0, 0
	local shownAt: number? = nil
	local ribbon: Frame? = nil
	local badge: Frame? = nil
	local kind: TextLabel? = nil
	local shimmer: UIGradient? = nil

	local function setSpark(spark: any, time: number)
		local life = (time * 0.8 + spark.Shift) % 1
		if life < spark.Life or spark.Life < 0 then
			-- A new one, from somewhere along the top or the sides.
			local place = random:NextNumber(-1, 1)
			spark.X = 0.5 + math.clamp(place * 0.75, -0.52, 0.52)
			spark.Y = if math.abs(place) > 0.7 then random:NextNumber(0.1, 0.8) else 0
		end
		spark.Life = life
		local size = 0.05 * (1 - life) * math.min(life * 8, 1) * (1 + hot)
		spark.Holder.Size = UDim2.fromScale(size, size)
		spark.Holder.Position = UDim2.fromScale(spark.X + sin(life * 9 + spark.Shift * 20) * 0.03, spark.Y - 0.12 - life * 0.42)
		spark.Holder.Rotation = cos(life * 9 + spark.Shift * 20) * 18
	end

	local function setWisp(index: number, time: number, size: number)
		local wisp = wisps[index]
		local turn = time * 2.3 + index / WISPS * 2 * PI
		local tilt = -0.3
		-- A circle around the card, seen from the side.
		local x, y = cos(turn) * 0.69, sin(turn) * 0.26
		local wayX, wayY = -sin(turn) * 0.69, cos(turn) * 0.26
		local isFront = sin(turn) > 0
		if isFront ~= wisp.IsFront then
			wisp.IsFront = isFront
			for _, part in wisp.Holder:GetChildren() do
				if part:IsA("Frame") then
					part.ZIndex += if isFront then FRONT - BEHIND else BEHIND - FRONT
				end
			end
		end
		local near = 0.052 * (1 + 0.28 * sin(turn)) * size
		wisp.Holder.Size = UDim2.fromScale(near, near)
		wisp.Holder.Position = UDim2.fromScale(0.5 + x * cos(tilt) - y * sin(tilt), 0.46 + x * sin(tilt) + y * cos(tilt))
		-- Its tip points back to where it comes from.
		wisp.Holder.Rotation = math.deg(math.atan2(wayY, wayX) + tilt) - 90
	end

	local function update(time: number, isResting: boolean)
		local size = 0.86 + 0.5 * hot + 0.05 * heat
		for _, flame in flames do
			local look, shift = flame.Look, flame.Shift
			local lean = math.rad(look.Lean)
			local out = (sin(time * 7 + shift) * 0.6 + sin(time * 11.3 + shift * 2) * 0.4) * look.Size * 0.34
			flame.Holder.Position = UDim2.fromScale(look.X + sin(lean) * out, look.Y - cos(lean) * out)
			flame.Holder.Rotation = look.Lean + sin(time * 4.3 + shift * 1.7) * 7
			local big = look.Size * size * (1 + sin(time * 9 + shift * 3) * 0.06)
			flame.Holder.Size = UDim2.fromScale(big, big)
		end
		glow.Transparency = 0.25 + sin(time * 3.4) * 0.08 - hot * 0.2
		running.Rotation = time * (150 + 200 * heat) % 360
		rays.Rotation = time * 16 % 360
		if isResting then
			return
		end

		for _, spark in sparks do
			setSpark(spark, time)
		end
		stripe.Offset = V2(-1.2 + 2.4 * math.clamp((time % 2.6) / 0.6, 0, 1), 0)
		if shimmer then
			shimmer.Offset = V2(-1.2 + 2.4 * math.clamp(((time + 1.9) % 2.6) / 0.8, 0, 1), 0)
		end
	end

	-- What happens after the card has flipped over, in seconds from then.
	local function updateShown(after: number, isResting: boolean)
		if ribbon then
			local wide = if isResting then 1 else snap(after, 0.05, 0.4)
			ribbon.Size = UDim2.fromScale(1.24 * wide, 0.2)
			ribbon.Rotation = if isResting then -3 else -3 + sin(after * 2.4) * 1.2
		end
		if badge then
			local size = 0.34 * (if isResting then 1 else snap(after, 0.4, 0.65) * (1 + sin(after * 6) * 0.05))
			badge.Size = UDim2.fromScale(size, size)
			badge.Rotation = if isResting then -12 else -12 + sin(after * 3.1) * 6
		end
		if kind then
			kind.Rotation = if isResting then -3 else -3 + sin(after * 2.4 - 0.5) * 1.2
		end
		if isResting then
			return
		end
		-- The whole card floats a little.
		local float = math.min(after, 1)
		box.Position = UDim2.fromScale(0.5, 0.5 + sin(after * 2.2) * 0.014 * float)
		box.Rotation = sin(after * 1.5) * 1.3 * float
		for index in wisps do
			setWisp(index, after, math.clamp(after * 2 - 0.4, 0, 1))
		end
		for _, star in stars do
			local life = (after * 0.75 + star.Shift) % 1
			local size = 0.2 * sin(math.clamp(life * 2.2, 0, 1) * PI) ^ 0.7
			star.Holder.Size = UDim2.fromScale(size, size)
			star.Holder.Rotation = life * 60
		end
		local wave = math.clamp(after / 0.55, 0, 1)
		ring.Thickness = 16 * pixels * (1 - wave)
		burst.Size = UDim2.fromScale(0.7 + 1.3 * wave, 0.7 + 1.3 * wave)
	end

	local wasResting: boolean? = nil
	local moving = RunService.RenderStepped:Connect(function(step)
		local isResting = GuiService.ReducedMotionEnabled or Settings.get("LowGraphics")
		if isResting ~= wasResting then
			wasResting = isResting
			for _, item in sparks do
				item.Holder.Visible = not isResting
			end
			for _, item in if shownAt then wisps else {} do
				item.Holder.Visible = not isResting
			end
			for _, item in if shownAt then stars else {} do
				item.Holder.Visible = not isResting
			end
		end
		now += step
		hot += (heat - hot) * math.min(step * 14, 1)
		update(if isResting then 0.4 else now, isResting)
		if shownAt then
			updateShown(now - shownAt, isResting)
		end
	end)
	box.Destroying:Connect(function()
		moving:Disconnect()
	end)

	----------------------------------------------------------------------
	-- The other side of the card
	----------------------------------------------------------------------
	local function addRibbon(name: TextLabel): Frame
		local holder = draw(box, "Ribbon", V2(0.5, 0.905), V2(1.24, 0.2), INK, RIBBON)
		holder.BackgroundTransparency = 1
		-- Two dark ends behind it, with a notch.
		for _, side in { 0, 1 } do
			for _, look in { { Size = V2(0.17, 1.02), Color = INK, Notch = 0.1 }, { Size = V2(0.15, 0.78), Color = rgb(150, 14, 50), Notch = -0.14 } } do
				local tail = draw(holder, "Tail", V2(side + (side - 0.5) * 0.06, 0.68), look.Size, look.Color, RIBBON)
				-- What is missing is a triangle that opens to the outside, 64 degrees wide.
				local cut = addGradient(tail, Enum.GradientType.Conical, nil, { { 0, 1 }, { 0.5, 1 }, { 0.51, 0 }, { 1, 0 } })
				cut.Scale = 128 / 360
				cut.Rotation = 180 - side * 180 - 32
				cut.Offset = V2((side - 0.5) * look.Notch, 0)
			end
		end
		local band = draw(holder, "Band", V2(0.5, 0.5), V2(0.94, 1), WHITE, RIBBON + 1)
		round(band, UDim.new(0.12, 0))
		outline(band, 3 * pixels, INK)
		addGradient(band, Enum.GradientType.Linear, { { 0, rgb(255, 84, 100) }, { 0.5, rgb(236, 34, 74) }, { 0.51, rgb(208, 20, 62) }, { 1, rgb(176, 12, 54) } }).Rotation = 90
		for _, y in { 0.09, 0.91 } do
			draw(band, "Line", V2(0.5, y), V2(1, 0.06), GOLD, RIBBON + 1)
		end
		name.Parent = band
		name.AnchorPoint = V2(0.5, 0.5)
		name.Position, name.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.94, 0.86)
		name.TextColor3 = WHITE
		name.ZIndex = RIBBON + 2
		return holder
	end

	local function addBadge(text: TextLabel): Frame
		local holder = createHolder(box, "Badge", V2(0.03, 0.02), 0.34)
		for _, look in { { Size = 0.82, Color = INK }, { Size = 0.7, Color = GOLD }, { Size = 0.56, Color = rgb(255, 234, 130) } } do
			for turn = 0, 67.5, 22.5 do
				draw(holder, "Burst", V2(0.5, 0.5), V2(look.Size, look.Size), look.Color, TOP).Rotation = turn
			end
		end
		text.Parent = holder
		text.AnchorPoint = V2(0.5, 0.5)
		text.Position, text.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.44)
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.TextColor3 = rgb(255, 62, 84)
		text.ZIndex = TOP + 1
		return holder
	end

	local function thicken(text: TextLabel, thickness: number)
		local ink = text:FindFirstChild("TextOutline")
		if ink and ink:IsA("UIStroke") then
			ink.Thickness = thickness * pixels
		end
	end

	return {
		Light = function(power: number)
			heat = power
			light.BackgroundTransparency = 1 - power * power
		end,
		Show = function(picture: ViewportFrame, name: TextLabel, rarity: TextLabel, new: TextLabel?)
			heat, hot = 0, 1.2 -- the flames shoot up once more
			light.BackgroundTransparency = 1
			-- Its fur is dark in the light of the other pictures.
			picture.Ambient, picture.LightColor = rgb(255, 236, 214), rgb(255, 226, 190)
			picture.Size, picture.Position = UDim2.fromScale(1.3, 1.3), UDim2.fromScale(-0.15, -0.45)
			ribbon = addRibbon(name)
			thicken(name, 1.8)
			thicken(rarity, 2.6)
			if new then
				badge = addBadge(new)
			end
			rarity.AnchorPoint = V2(0.5, 0.5)
			rarity.Position, rarity.Size = UDim2.fromScale(0.5, 1.11), UDim2.fromScale(1.1, 0.19)
			rarity.TextColor3 = WHITE
			rarity.ZIndex = RIBBON + 2
			kind = rarity
			shimmer = addGradient(rarity, Enum.GradientType.Linear, { { 0, GOLD }, { 0.42, GOLD }, { 0.5, WHITE }, { 0.58, GOLD }, { 1, GOLD } })
			shownAt = now
			wasResting = nil
		end,
	}
end

return FoxCard
