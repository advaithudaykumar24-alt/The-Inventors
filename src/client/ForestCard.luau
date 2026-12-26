--!strict
-- The frame of the Wood Ninja on his card after a delivery. It is alive: branches wind around all four
-- sides, vines curl out of the corners, big leaves flutter behind it, flowers open, petals circle the card,
-- and his name hangs on a wooden sign. Inside, instead of a hero, a tangle of twigs sways in the sun.
--
-- When the pointer is on the card, or the player uses an ability, all of the wood wriggles and writhes, and
-- the twigs reach for the pointer. ForestScene hands this to HeroReveal. The branches are drawn by Twigs.
-- Places and sizes are shares of the card, from its top left corner.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local AbilityWatch = require(script.Parent:WaitForChild("AbilityWatch"))
local Drawing = require(script.Parent:WaitForChild("Drawing"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Twigs = require(script.Parent:WaitForChild("Twigs"))

local V2 = Vector2.new
local rgb = Color3.fromRGB
local PI = math.pi
local sin, cos = math.sin, math.cos
local draw, createHolder, round, outline = Drawing.draw, Drawing.createHolder, Drawing.round, Drawing.outline
local addGradient, CIRCLE = Drawing.addGradient, Drawing.CIRCLE

local INK, WHITE = Twigs.Ink, UiStyle.Colors.White
local LIME, CREAM = rgb(176, 236, 84), rgb(255, 250, 214)
local PINK, SUN = rgb(255, 158, 190), rgb(255, 208, 72)

-- How strong the wind is, how much stronger the writhing, and how fast each of them goes.
local WIND, WRITHE = 0.05, 0.27 -- radians for each piece of a branch
local SLOW, FAST = 1.5, 10
local CALMS = 1.3 -- how quickly it calms down after an ability
local WAIT = 0.5 -- seconds between two abilities that count

-- What covers what. The card itself is 1.
local GLOW, WREATH, VINE, BEHIND, WOOD, FRONT, SIGN, TOP = -12, -11, -7, -3, 3, 8, 9, 14

-- Leaves behind the card: where their stems are, and which way they point, in degrees.
local WREATH_LEAVES = {
	{ 0.05, 0.9, -128, 0.34 }, { 0.02, 0.72, -100, 0.3 }, { 0.02, 0.5, -84, 0.36 }, { 0.02, 0.3, -68, 0.3 }, { 0.05, 0.1, -48, 0.38 },
	{ 0.24, 0.03, -24, 0.3 }, { 0.42, 0.02, -10, 0.34 }, { 0.6, 0.02, 12, 0.34 }, { 0.78, 0.03, 26, 0.3 }, { 0.95, 0.1, 48, 0.38 },
	{ 0.98, 0.3, 68, 0.3 }, { 0.98, 0.5, 84, 0.36 }, { 0.98, 0.72, 100, 0.3 }, { 0.95, 0.9, 128, 0.34 },
}
-- Vines that curl around in the air next to the card.
local VINES = {
	{ 0.03, 0.62, -95, 0.4, 230 }, { 0.06, 0.06, -58, 0.44, 250 }, { 0.36, 0.02, 16, 0.32, -240 },
	{ 0.97, 0.4, 72, 0.42, -240 }, { 0.92, 0.03, 34, 0.42, 250 }, { 0.97, 0.8, 100, 0.34, 220 },
}
-- The tangle inside: where each branch comes in, which way it goes, how long and thick it is, and how much
-- it bends. The first ones are far away.
local FAR_TWIGS = { { -0.05, 0.3, 80, 0.8, 0.05, 50 }, { 1.05, 0.55, -84, 0.8, 0.05, 40 }, { 0.3, -0.05, 170, 0.8, 0.045, -50 }, { 0.75, 1.05, -14, 0.8, 0.05, 44 } }
local TWIGS = {
	{ -0.06, 0.12, 112, 0.74, 0.085, -62 }, { 1.06, 0.1, -118, 0.72, 0.08, 70 }, { -0.06, 0.62, 74, 0.62, 0.09, 58 }, { 1.06, 0.66, -70, 0.64, 0.085, -64 },
	{ 0.24, -0.06, 160, 0.56, 0.065, 74 }, { 0.68, -0.06, 196, 0.58, 0.07, -80 }, { 0.16, 1.06, 24, 0.7, 0.08, -70 }, { 0.84, 1.06, -22, 0.72, 0.085, 66 },
	{ 0.5, 1.08, 4, 0.5, 0.06, 60 },
}
local SIDE_PIECES = 9 -- of each branch that winds around a side
local PETALS, FALLING = 5, 7

local function snap(t: number, a: number, b: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

local ForestCard = {}

-- box is the empty box of a card, and all of this goes away together with it. RevealScenes explains
-- what this returns. In the hotbar, slot is the ability of the hero: then it only reacts to that one, and saves work
-- while nothing happens.
function ForestCard.dress(box: Frame, slot: string?)
	local random = Random.new()
	local outside = if slot then 0.68 else 1 -- how big everything around the card is, so it stays off the next slot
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
	-- Behind the card: sunlight, leaves, vines, and a ring that bursts out
	----------------------------------------------------------------------
	local ember = draw(box, "Glow", V2(0.5, 0.5), V2(0.9, 0.9), LIME, GLOW)
	round(ember, UDim.new(0.2, 0))
	local glow = Instance.new("UIShadow")
	glow.Color = rgb(196, 255, 110)
	glow.BlurRadius = UDim.new(0.34, 0)
	glow.Spread = UDim2.fromScale(0.12, 0.12)
	glow.Parent = ember
	local burst = createHolder(box, "Burst", V2(0.5, 0.5), 1, GLOW)
	round(burst, CIRCLE)
	local ring = outline(burst, 0, LIME)

	local wreath: { { Leaf: Twigs.Leaf, X: number, Y: number, Way: number, Shift: number } } = {}
	for index, look in WREATH_LEAVES do
		table.insert(wreath, { Leaf = Twigs.addLeaf(box, look[4] * outside, WREATH + index % 2, index), X = look[1], Y = look[2], Way = math.rad(look[3]), Shift = random:NextNumber(0, 2 * PI) })
	end
	local vines: { Twigs.Branch } = {}
	for index, look in VINES do
		vines[index] = Twigs.addBranch(box, { X = look[1], Y = look[2], Way = math.rad(look[3]), Long = look[4] * outside, Wide = 0.05, Bend = math.rad(look[5]), Pieces = 8, Bark = 3, Leaf = 0.13 }, VINE, index * 1.7)
	end

	----------------------------------------------------------------------
	-- The card: sunshine through leaves, with rays that turn
	----------------------------------------------------------------------
	round(draw(box, "Rim", V2(0.5, 0.5), V2(1.03, 1.03), INK, 0), UDim.new(0.08, 0))
	local canvas = Instance.new("CanvasGroup") -- cuts off the twigs at the edge of the card
	canvas.Name = "Inside"
	canvas.AnchorPoint = V2(0.5, 0.5)
	canvas.Position, canvas.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.95, 0.95)
	canvas.BackgroundColor3 = WHITE
	canvas.BorderSizePixel = 0
	canvas.ZIndex = 1
	round(canvas, UDim.new(0.06, 0))
	canvas.Parent = box
	local sky = draw(canvas, "Sky", V2(0.5, 0.5), V2(1, 1), WHITE, 1)
	addGradient(sky, Enum.GradientType.Linear, { { 0, rgb(150, 214, 96) }, { 0.5, rgb(92, 172, 78) }, { 1, rgb(34, 98, 62) } }).Rotation = 90
	local beams = draw(canvas, "Beams", V2(0.5, 0.42), V2(1.7, 1.7), rgb(255, 250, 176), 2)
	local rays = addGradient(beams, Enum.GradientType.Conical, nil, { { 0, 1 }, { 0.49, 1 }, { 0.51, 0.72 }, { 0.98, 0.72 }, { 1, 1 } })
	rays.TileMode = Enum.GradientTileMode.Repeat
	rays.Scale = 1 / 10
	local heart = draw(canvas, "Sun", V2(0.5, 0.42), V2(1.1, 1.1), rgb(255, 252, 196), 3)
	addGradient(heart, Enum.GradientType.Radial, nil, { { 0, 0 }, { 0.3, 0.1 }, { 0.62, 0.7 }, { 1, 1 } })

	local tangle = createHolder(canvas, "Tangle", V2(0.5, 0.5), 1, 4)
	local farTwigs: { Twigs.Branch }, twigs: { Twigs.Branch } = {}, {}
	for index, look in FAR_TWIGS do
		farTwigs[index] = Twigs.addBranch(tangle, { X = look[1], Y = look[2], Way = math.rad(look[3]), Long = look[4], Wide = look[5], Bend = math.rad(look[6]), Pieces = 7, Flat = rgb(74, 128, 62) }, 1, index * 2.3)
	end
	for index, look in TWIGS do
		local side = if index % 2 == 0 then 1 else -1
		twigs[index] = Twigs.addBranch(tangle, {
			X = look[1],
			Y = look[2],
			Way = math.rad(look[3]),
			Long = look[4],
			Wide = look[5],
			Bend = math.rad(look[6]),
			Pieces = 7,
			Bark = index % 3 + 1,
			Leaf = 0.15,
			Twigs = {
				{ At = 4, Way = side * 0.8, Long = 0.2, Leaf = if index % 2 == 0 then 0.13 else nil },
				{ At = 6, Way = side * -0.85, Long = 0.16, Leaf = if index % 2 == 1 then 0.12 else nil },
			},
		}, 2 + index * 3, index * 1.9)
	end
	local light = draw(canvas, "Light", V2(0.5, 0.5), V2(1, 1), rgb(250, 255, 200), 60)
	light.BackgroundTransparency = 1
	local glint = draw(canvas, "Glint", V2(0.5, 0.5), V2(1, 1), WHITE, 59)
	local stripe = addGradient(glint, Enum.GradientType.Linear, nil, { { 0, 1 }, { 0.4, 1 }, { 0.41, 0.6 }, { 0.5, 0.6 }, { 0.51, 1 }, { 0.54, 1 }, { 0.55, 0.6 }, { 0.58, 0.6 }, { 0.59, 1 }, { 1, 1 } })
	stripe.Rotation = 25
	stripe.Offset = V2(-1.2, 0)

	----------------------------------------------------------------------
	-- The frame: two branches wind around each other on every side
	----------------------------------------------------------------------
	type Side = { Chain: Twigs.Chain, Way: number, Strand: number, Shift: number }
	local sides: { Side } = {}
	for way = 0, 3 do
		for strand = 0, 1 do
			local chain = Twigs.addChain(box, SIDE_PIECES, 0.062, 0.05, WOOD + strand * 2, (way + strand) % 3 + 1)
			table.insert(sides, { Chain = chain, Way = way * PI / 2, Strand = strand * PI, Shift = way * 1.4 })
		end
	end
	local xs: { number }, ys: { number } = {}, {}
	local function setSide(side: Side, phase: number, power: number)
		local swing = 0.02 + 0.03 * power
		for index = 0, SIDE_PIECES do
			local along = -0.53 + 1.06 * index / SIDE_PIECES
			local free = math.min(index, SIDE_PIECES - index, 1) -- the corners stay together
			local out = 0.487 + sin(index * 1.25 + side.Strand + side.Shift + phase) * swing * (0.35 + 0.65 * free)
			xs[index + 1] = 0.5 + along * cos(side.Way) + out * sin(side.Way)
			ys[index + 1] = 0.5 + along * sin(side.Way) - out * cos(side.Way)
		end
		Twigs.setChain(side.Chain, xs, ys, 1.06 / SIDE_PIECES, 1)
	end

	-- Flowers at the corners, which open when the card has flipped over
	local flowers: { { Holder: Frame, Size: number, At: number } } = {}
	for index, look in { { 1.0, 0.0, 0.3, PINK, SUN }, { -0.01, 0.98, 0.26, PINK, SUN }, { 0.86, -0.05, 0.19, CREAM, SUN }, { 1.04, 0.15, 0.17, SUN, rgb(214, 120, 50) }, { 1.02, 0.96, 0.22, CREAM, SUN } } do
		local holder = Twigs.addFlower(box, look[1], look[2], look[3], FRONT + index % 2, look[4], look[5], 5)
		holder.Visible = false
		flowers[index] = { Holder = holder, Size = look[3], At = 0.25 + index * 0.09 }
	end
	-- Petals that circle the card, and leaves that fall past it
	local petals: { Twigs.Leaf } = {}
	for index = 1, PETALS do
		petals[index] = Twigs.addLeaf(box, 0.1, BEHIND, { PINK, rgb(255, 206, 222) })
		petals[index].Holder.Visible = false
	end
	type Falling = { Leaf: Twigs.Leaf, X: number, Y: number, Shift: number, Life: number, Pop: Vector2? }
	local falling: { Falling } = {}
	for index = 1, FALLING do
		falling[index] = { Leaf = Twigs.addLeaf(box, 0.12, if index % 2 == 0 then FRONT else BEHIND, index), X = 0, Y = 0, Shift = index / FALLING, Life = -1 }
		falling[index].Leaf.Holder.Visible = false
	end

	----------------------------------------------------------------------
	-- Movement
	----------------------------------------------------------------------
	local now, phase = 0, 0
	local heat, spike, hover = 0, 0, 0 -- the shaking, an ability, and the pointer
	local shownAt: number? = nil
	local sign: Frame? = nil
	local badge: Frame? = nil
	local shimmer: UIGradient? = nil
	local isOver = false
	local burstAt, usedAt = -10, -10
	local aim = V2(0.5, 0.42)
	local hasUsedAbility = AbilityWatch.start(slot)
	local isPaused = false
	local saved: number? = nil -- seconds since the last picture, if it skips every second one

	-- Leaves shoot out from behind the card.
	local function shed()
		for index, leaf in falling do
			local way = index / FALLING * 2 * PI + random:NextNumber(-0.3, 0.3)
			leaf.X, leaf.Y = 0.5 + sin(way) * 0.45, 0.5 - cos(way) * 0.45
			leaf.Pop, leaf.Life = V2(sin(way), -cos(way)) * random:NextNumber(0.35, 0.55), 0
		end
	end
	local function stir()
		if now - usedAt > WAIT then
			usedAt, burstAt = now, now
			spike = 1.25
			shed()
		end
	end

	local function setLeaf(leaf: Falling, step: number)
		leaf.Life += step * 0.42
		if leaf.Life > 1 or leaf.Life < 0 then
			leaf.Life = if leaf.Life < 0 then leaf.Shift * 0.9 else 0
			leaf.Pop = nil
			leaf.X, leaf.Y = random:NextNumber(-0.2, 1.2), -0.35
		end
		local life = leaf.Life
		local swing = life * 11 + leaf.Shift * 20
		local x, y = leaf.X + sin(swing) * 0.05, leaf.Y
		local pop = leaf.Pop
		if pop then
			local out = 1 - (1 - life) ^ 4
			x, y = x + pop.X * out, y + pop.Y * out + life * life * 0.6
		else
			y += life * 1.6
		end
		Twigs.setLeaf(leaf.Leaf, x, y, cos(swing) * 0.7 + leaf.Shift * 6 + life * 2, math.min(life * 10, (1 - life) * 5, 1))
	end

	-- power is from 0 to about 1.
	local function update(time: number, power: number, grown: number, isStill: boolean)
		local bend = WIND + WRITHE * power
		for _, leaf in wreath do
			local flutter = sin(phase * 1.4 + leaf.Shift) * (0.1 + 0.3 * power)
			Twigs.setLeaf(leaf.Leaf, leaf.X, leaf.Y, leaf.Way + flutter, 1 + 0.1 * power)
		end
		for _, vine in vines do
			Twigs.move(vine, phase, bend * 1.1, 0.72 + 0.28 * math.max(grown, heat))
		end
		for _, side in sides do
			setSide(side, phase * 0.8, power)
		end
		for _, twig in farTwigs do
			Twigs.move(twig, phase * 0.8, bend * 0.8, grown)
		end
		for index, twig in twigs do
			Twigs.move(twig, phase, bend, math.clamp(grown * 1.6 - index * 0.06, 0, 1), aim, hover)
		end
		glow.Transparency = 0.3 + sin(time * 2.6) * 0.08 - math.min(power, 1) * 0.2
		rays.Rotation = time * 9 % 360
		if not isStill then
			stripe.Offset = V2(-1.2 + 2.4 * math.clamp((time % 3.4) / 0.7, 0, 1), 0)
			if shimmer then
				shimmer.Offset = V2(-1.2 + 2.4 * math.clamp(((time + 1.9) % 3.4) / 0.9, 0, 1), 0)
			end
		end
	end

	-- What happens after the card has flipped over, in seconds from then.
	local function updateShown(after: number, step: number, power: number, isResting: boolean)
		if sign then
			local size = if isResting then 1 else snap(after, 0.05, 0.42)
			sign.Size = UDim2.fromScale(1.24 * size, 0.21)
			sign.Rotation = if isResting then 2 else 2 + sin(after * 2.1) * 1.6 + sin(now * 31) * 1.6 * power
		end
		if badge then
			local size = 0.42 * (if isResting then 1 else snap(after, 0.4, 0.7) * (1 + sin(after * 5) * 0.04))
			badge.Size = UDim2.fromScale(size, size)
			badge.Rotation = if isResting then -10 else -10 + sin(after * 2.7) * 7
		end
		for index, flower in flowers do
			local size = flower.Size * (if isResting then 1 else snap(after, flower.At, flower.At + 0.4) * (1 + sin(after * 3 + index) * 0.05 + 0.14 * power))
			flower.Holder.Size = UDim2.fromScale(size, size)
			flower.Holder.Rotation = if isResting then index * 20 else index * 20 + sin(after * 1.7 + index) * 14
		end
		if isResting then
			return
		end
		-- The whole card sways like a branch, and shivers when the wood writhes.
		local float = math.min(after, 1)
		box.Position = UDim2.fromScale(0.5 + sin(now * 47) * 0.012 * power, 0.5 + sin(after * 1.9) * 0.016 * float + sin(now * 41) * 0.012 * power)
		box.Rotation = sin(after * 1.3) * 1.6 * float + sin(now * 23) * 1.6 * power
		for index, petal in petals do
			-- A circle around the card, seen from the side
			local turn = after * 1.5 + index / PETALS * 2 * PI
			local x, y = cos(turn) * 0.76, sin(turn) * 0.24
			petal.Holder.ZIndex = if sin(turn) > 0 then FRONT else BEHIND
			Twigs.setLeaf(petal, 0.5 + x * 0.96 + y * 0.28, 0.45 - x * 0.28 + y * 0.96 + sin(after * 3 + index * 2) * 0.03, turn * 1.7, (1 + 0.3 * sin(turn)) * math.clamp(after * 2 - 0.4, 0, 1))
		end
		for _, leaf in falling do
			setLeaf(leaf, step)
		end
		local spread = math.clamp((now - burstAt) / 0.6, 0, 1)
		ring.Thickness = 14 * pixels * (1 - spread)
		burst.Size = UDim2.fromScale(0.7 + 1.3 * spread, 0.7 + 1.3 * spread)
	end

	local wasResting: boolean? = nil
	local isDrawn = false -- while it rests, everything only has to be drawn once
	local wasUsed = false
	local moving = RunService.RenderStepped:Connect(function(step)
		wasUsed = hasUsedAbility() or wasUsed
		if isPaused then -- it reacts once it can be seen again, such as after the cutscene of an ability
			return
		elseif slot and not saved and not isOver and not wasUsed and spike < 0.1 and hover < 0.1 then
			saved = step
			return
		end
		step += saved or 0
		saved = nil
		local isResting = GuiService.ReducedMotionEnabled or Settings.get("LowGraphics")
		if isResting ~= wasResting then
			wasResting, isDrawn = isResting, false
			for _, petal in petals do
				petal.Holder.Visible = shownAt ~= nil and not isResting
			end
			for _, leaf in falling do
				leaf.Leaf.Holder.Visible = shownAt ~= nil and not isResting
			end
			for _, flower in flowers do
				flower.Holder.Visible = shownAt ~= nil
			end
		end
		local isUsed = wasUsed
		wasUsed = false
		now += step
		if isResting then
			if not isDrawn then
				isDrawn = true
				ring.Thickness = 0
				box.Position, box.Rotation = UDim2.fromScale(0.5, 0.5), 0
				phase = 1
				update(0.4, 0, if shownAt then 1 else 0, true)
				if shownAt then
					updateShown(1, step, 0, true)
				end
			end
			return
		end

		if shownAt then
			if isUsed then
				stir()
			end
			if isOver then
				local pointer = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
				local place = (pointer - canvas.AbsolutePosition) / math.max(canvas.AbsoluteSize.Y, 1)
				aim = aim:Lerp(V2(math.clamp(place.X, 0, 1), math.clamp(place.Y, 0, 1)), 1 - math.exp(step * -14))
			end
		end
		spike *= math.exp(-step * CALMS)
		hover += ((if isOver then 1 else 0) - hover) * (1 - math.exp(step * -7))
		local power = math.max(heat, spike, hover * 0.8)
		phase += step * (SLOW + FAST * power)
		update(now, power, if shownAt then 1 - (1 - math.clamp((now - shownAt) / 0.9, 0, 1)) ^ 3 else 0, false)
		if shownAt then
			updateShown(now - shownAt, step, power, false)
		end
	end)
	box.Destroying:Connect(function()
		moving:Disconnect()
	end)

	----------------------------------------------------------------------
	-- The other side of the card
	----------------------------------------------------------------------
	local function thicken(text: TextLabel, thickness: number)
		local ink = text:FindFirstChild("TextOutline")
		if ink and ink:IsA("UIStroke") then
			ink.Thickness = thickness * pixels
		end
	end

	-- A plank with his name, held by two leaves
	local function addSign(name: TextLabel): Frame
		local holder = draw(box, "Sign", V2(0.5, 0.905), V2(1.24, 0.21), INK, SIGN)
		holder.BackgroundTransparency = 1
		for index, look in { { 0.03, -100 }, { 0.05, -62 }, { 0.97, 100 }, { 0.95, 62 } } do
			local square = createHolder(holder, "LeafHolder", V2(look[1], 0.5), 1, SIGN)
			Twigs.setLeaf(Twigs.addLeaf(square, 1.15, 1, index), 0.5, 0.5, math.rad(look[2]), 1)
		end
		local plank = draw(holder, "Plank", V2(0.5, 0.5), V2(0.94, 1), WHITE, SIGN + 1)
		round(plank, UDim.new(0.2, 0))
		outline(plank, 3 * pixels, INK)
		addGradient(plank, Enum.GradientType.Linear, { { 0, rgb(222, 170, 106) }, { 0.12, rgb(222, 170, 106) }, { 0.13, rgb(178, 122, 70) }, { 0.8, rgb(150, 98, 56) }, { 0.81, rgb(112, 70, 42) }, { 1, rgb(112, 70, 42) } }).Rotation = 90
		for _, look in { { 0.3, 0.32, 0.36 }, { 0.72, 0.42, 0.3 }, { 0.36, 0.68, 0.44 }, { 0.8, 0.74, 0.2 } } do
			round(draw(plank, "Grain", V2(look[1], look[2]), V2(look[3], 0.045), rgb(116, 72, 42), SIGN + 1), CIRCLE)
		end
		for _, x in { 0.035, 0.965 } do
			local nail = createHolder(plank, "Nail", V2(x, 0.5), 0.2, SIGN + 2)
			nail.BackgroundTransparency, nail.BackgroundColor3 = 0, rgb(255, 226, 150)
			round(nail, CIRCLE)
			outline(nail, 1.5 * pixels, INK)
		end
		name.Parent = plank
		name.AnchorPoint = V2(0.5, 0.5)
		name.Position, name.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.84)
		name.TextColor3 = CREAM
		name.ZIndex = SIGN + 3
		return holder
	end

	local function addBadge(text: TextLabel): Frame
		local holder = Twigs.addFlower(box, 0.02, 0.03, 0.42, TOP, SUN, CREAM, 8)
		local middle = holder:FindFirstChild("Heart") :: Frame
		middle.Size = UDim2.fromScale(0.52, 0.52);
		(holder:FindFirstChild("HeartInk") :: Frame).Size = UDim2.fromScale(0.58, 0.58)
		text.Parent = holder
		text.AnchorPoint = V2(0.5, 0.5)
		text.Position, text.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.62, 0.36)
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.TextColor3 = LIME
		text.ZIndex = 6
		return holder
	end

	return {
		Light = function(power: number)
			heat = power
			light.BackgroundTransparency = 1 - power * power
		end,
		Hover = function(isHovering: boolean)
			isOver = isHovering
			if isHovering and not wasResting then
				burstAt = now
			end
		end,
		-- For when nobody can see it.
		Pause = function(isOff: boolean)
			isPaused = isOff
		end,
		-- Without a name and a rarity it is just the picture.
		Show = function(name: TextLabel?, rarity: TextLabel?, new: TextLabel?)
			heat, spike = 0, 1
			light.BackgroundTransparency = 1
			shownAt, burstAt = now, now
			wasResting = nil
			shed()
			if not name or not rarity then
				return
			end
			sign = addSign(name)
			thicken(name, 2)
			thicken(rarity, 2.6)
			if new then
				badge = addBadge(new)
			end
			rarity.AnchorPoint = V2(0.5, 0.5)
			rarity.Position, rarity.Size = UDim2.fromScale(0.5, 1.12), UDim2.fromScale(1.1, 0.19)
			rarity.TextColor3 = WHITE
			rarity.ZIndex = SIGN + 3
			shimmer = addGradient(rarity, Enum.GradientType.Linear, { { 0, LIME }, { 0.42, LIME }, { 0.5, WHITE }, { 0.58, LIME }, { 1, LIME } })
		end,
	}
end

return ForestCard
