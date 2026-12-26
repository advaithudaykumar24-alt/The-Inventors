--!strict
-- The frame of the Ancient Ninja on his card after a delivery, and in the hotbar. Violet spirit fire rises around it,
-- rings spread out behind it like ripples on water, and broken stones hang in the air and circle it. Inside is the eye
-- from AncientEye. The pointer on the card, or an ability, gives impact frames: the fire shoots up, the stones fly out
-- and lightning cracks around the card. RevealScenes hands it to HeroReveal, and explains what dress returns.
--
-- Places and sizes are shares of the card, from its top left corner. It is made like FoxCard.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local AbilityWatch = require(script.Parent:WaitForChild("AbilityWatch"))
local AncientEye = require(script.Parent:WaitForChild("AncientEye"))
local Drawing = require(script.Parent:WaitForChild("Drawing"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local V2 = Vector2.new
local rgb = Color3.fromRGB
local PI = math.pi
local sin, cos = math.sin, math.cos
local draw, createHolder, round, outline = Drawing.draw, Drawing.createHolder, Drawing.round, Drawing.outline
local addGradient, CIRCLE = Drawing.addGradient, Drawing.CIRCLE

local INK, WHITE = UiStyle.Colors.Outline, UiStyle.Colors.White
local DEEP, VIOLET, PALE, LIGHT = rgb(62, 26, 140), rgb(128, 70, 236), rgb(184, 164, 217), rgb(236, 226, 255)
local OUTLINE = 0.022 -- how thick the ink around the fire is

-- What covers what. The card itself is 1.
local GLOW, WAVES, FIRE, BEHIND, FRONT, BOLT, PLATE, TOP = -10, -9, -8, -3, 3, 4, 6, 9

-- Tongues of fire: where they start, how much they lean over, and how big they are.
type Tongue = { X: number, Y: number, Lean: number, Size: number }
local TONGUES: { Tongue } = {
	{ X = 0.03, Y = 0.8, Lean = -26, Size = 0.09 },
	{ X = 0.02, Y = 0.55, Lean = -20, Size = 0.11 },
	{ X = 0.02, Y = 0.3, Lean = -15, Size = 0.1 },
	{ X = 0.07, Y = 0.1, Lean = -11, Size = 0.12 },
	{ X = 0.24, Y = 0.05, Lean = -6, Size = 0.09 },
	{ X = 0.4, Y = 0.05, Lean = -2, Size = 0.11 },
	{ X = 0.6, Y = 0.05, Lean = 2, Size = 0.11 },
	{ X = 0.76, Y = 0.05, Lean = 6, Size = 0.09 },
	{ X = 0.93, Y = 0.1, Lean = 11, Size = 0.12 },
	{ X = 0.98, Y = 0.3, Lean = 15, Size = 0.1 },
	{ X = 0.98, Y = 0.55, Lean = 20, Size = 0.11 },
	{ X = 0.97, Y = 0.8, Lean = 26, Size = 0.09 },
}
local REACH = 3.3 -- how long a tongue is
local RINGS, RING_TIME = 3, 3.6 -- ripples behind the card, and the seconds that one takes
local STONES = 7
local BOLTS, JOINTS = 4, 5 -- lightning after a hit
local BOLT_TIME = 0.5 -- seconds

-- 0 before a, 1 after b, and in between it shoots a little too far, like something that snaps open.
local function snap(t: number, a: number, b: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

-- The layers of a tongue, from the ink to the pale middle. Each has its own holder, so all tongues share their layers.
local function addTongue(box: Frame, size: number): { Frame }
	local holders = {}
	for index, layer in { { Radius = 1 + OUTLINE / size, Color = INK }, { Radius = 1, Color = DEEP }, { Radius = 0.7, Color = VIOLET }, { Radius = 0.38, Color = LIGHT } } do
		local holder = createHolder(box, "Tongue", V2(0.5, 0.5), size, FIRE + index - 1)
		Drawing.addDrop(holder, layer.Radius, REACH, layer.Color, 1)
		holders[index] = holder
	end
	return holders
end

-- A broken piece of stone, lit from the side of the card.
local function addStone(box: Frame, random: Random): Frame
	local holder = createHolder(box, "Stone", V2(0.5, 0.5), 0.08, BEHIND)
	local turn = random:NextNumber(0, 90)
	for index, look in { { Size = 1, Color = INK }, { Size = 0.76, Color = rgb(74, 62, 104) }, { Size = 0.4, Color = PALE } } do
		for piece = 0, if index < 3 then 1 else 0 do
			local chip = draw(holder, "Chip", V2(0.5, 0.5) - V2(0.12, 0.12) * (index // 3), V2(look.Size, look.Size * (0.72 + piece * 0.12)), look.Color, index)
			chip.Rotation = turn + piece * 48
			round(chip, UDim.new(0.12, 0))
		end
	end
	return holder
end

local AncientCard = {}

-- box is the empty box of a card, and all of this goes away together with it. In the hotbar, slot is the ability of the
-- hero: then it only reacts to that one, and saves work while nothing happens.
function AncientCard.dress(box: Frame, slot: string?)
	local random = Random.new()
	local outside = if slot then 0.7 else 1 -- how big everything around the card is, so it stays off the next slot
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
	-- Behind the card: a glow, ripples, and spirit fire
	----------------------------------------------------------------------
	local ember = draw(box, "Glow", V2(0.5, 0.5), V2(0.9, 0.9), VIOLET, GLOW)
	round(ember, UDim.new(0.2, 0))
	local glow = Instance.new("UIShadow")
	glow.Color = rgb(140, 70, 255)
	glow.BlurRadius = UDim.new(0.34, 0)
	glow.Spread = UDim2.fromScale(0.16, 0.16)
	glow.Parent = ember

	local function addWave(): { Circle: Frame, Line: UIStroke }
		local circle = createHolder(box, "Wave", V2(0.5, 0.5), 1, WAVES)
		round(circle, CIRCLE)
		return { Circle = circle, Line = outline(circle, 0, PALE) }
	end
	local waves = {}
	for index = 1, RINGS do
		waves[index] = addWave()
	end
	local burst = addWave() -- after a hit

	local tongues: { { Holders: { Frame }, Look: Tongue, Shift: number } } = {}
	for _, look in TONGUES do
		table.insert(tongues, { Holders = addTongue(box, look.Size * outside), Look = look, Shift = random:NextNumber(0, 2 * PI) })
	end

	----------------------------------------------------------------------
	-- The card: a violet edge with a light that runs around it
	----------------------------------------------------------------------
	round(draw(box, "Rim", V2(0.5, 0.5), V2(1.036, 1.036), INK, 0), UDim.new(0.08, 0)) -- the border is behind the fire
	local edge = draw(box, "Edge", V2(0.5, 0.5), V2(0.965, 0.965), WHITE, 1)
	round(edge, UDim.new(0.07, 0))
	local running = addGradient(edge, Enum.GradientType.Conical, { { 0, DEEP }, { 0.25, VIOLET }, { 0.45, PALE }, { 0.5, WHITE }, { 0.55, PALE }, { 0.75, VIOLET }, { 1, DEEP } })
	local inside = draw(box, "Inside", V2(0.5, 0.5), V2(0.88, 0.88), WHITE, 1)
	round(inside, UDim.new(0.05, 0))
	outline(inside, 2 * pixels, INK)
	-- Rings again, until the card turns.
	local still = addGradient(inside, Enum.GradientType.Radial, { { 0, rgb(120, 84, 196) }, { 0.45, rgb(66, 34, 128) }, { 1, rgb(24, 12, 52) } })
	still.TileMode = Enum.GradientTileMode.Repeat
	still.Scale = 0.34
	local light = draw(box, "Light", V2(0.5, 0.5), V2(0.88, 0.88), LIGHT, 1)
	round(light, UDim.new(0.05, 0))
	light.BackgroundTransparency = 1

	----------------------------------------------------------------------
	-- Around it: stones, and lightning after a hit. The stones come when the card has flipped over.
	----------------------------------------------------------------------
	local stones: { { Holder: Frame, Far: number, Size: number, Shift: number } } = {}
	for index = 1, STONES do
		local holder = addStone(box, random)
		holder.Visible = false
		stones[index] = { Holder = holder, Far = random:NextNumber(0.94, 1.08), Size = random:NextNumber(0.055, 0.1) * outside, Shift = index / STONES * 2 * PI }
	end
	local bolts: { { Frame } } = {}
	for index = 1, BOLTS do
		local pieces = {}
		for joint = 1, JOINTS do
			local piece = draw(box, "Bolt", V2(0.5, 0.5), Vector2.zero, LIGHT, BOLT)
			outline(piece, 1.6 * pixels, VIOLET)
			piece.Visible = false
			pieces[joint] = piece
		end
		bolts[index] = pieces
	end

	----------------------------------------------------------------------
	-- Movement
	----------------------------------------------------------------------
	local now, heat, hot, turned = 0, 0, 0, 0
	local shownAt: number? = nil
	local plate: Frame? = nil
	local badge: Frame? = nil
	local kind: TextLabel? = nil
	local shimmer: UIGradient? = nil
	local eye: AncientEye.Eye? = nil
	local isOver = false -- the pointer, over the card
	local burstAt, joltedAt = 0, -10
	local boltFrame = -1
	local hasUsedAbility = AbilityWatch.start(slot)
	local isPaused = false
	local saved: number? = nil -- seconds since the last picture, if it skips every second one

	local function hit()
		if eye and eye.hit() then
			hot = 1.2
			burstAt, joltedAt = now, now
		end
	end

	-- Cracks that run along the sides of the card. They jump to a new place a few times.
	local function setBolts(since: number)
		local frame = if since < BOLT_TIME then since // 0.125 else -1
		if frame == boltFrame then
			return
		end
		boltFrame = frame
		for index, pieces in bolts do
			local isShown = frame >= 0 and (index + frame) % 4 ~= 0
			local start = (index - 1) / BOLTS * 2 * PI + random:NextNumber(-0.5, 0.5)
			local far = 0.6
			local from = V2(cos(start), sin(start)) * far
			for joint, piece in pieces do
				piece.Visible = isShown
				if isShown then
					local turn = start + joint * 0.2
					local to = V2(cos(turn), sin(turn)) * (0.62 + random:NextNumber(-0.07, 0.12) * outside)
					local way = to - from
					local middle = (from + to) / 2
					piece.Position = UDim2.fromScale(0.5 + middle.X, 0.5 + middle.Y)
					piece.Size = UDim2.fromScale(way.Magnitude + 0.01, 0.024 * (1 - joint / JOINTS * 0.6))
					piece.Rotation = math.deg(math.atan2(way.Y, way.X))
					from = to
				end
			end
		end
	end

	local function setWave(wave: { Circle: Frame, Line: UIStroke }, life: number, reach: number, thick: number)
		local size = 0.9 + reach * (1 - (1 - life) ^ 1.7)
		wave.Circle.Size = UDim2.fromScale(size, size)
		wave.Line.Thickness = thick * pixels * (1 - life * 0.7)
		wave.Line.Transparency = 0.25 + 0.75 * life
	end

	local function update(time: number, isResting: boolean)
		local size = 0.9 + 0.55 * hot + 0.05 * heat
		for _, tongue in tongues do
			local look, shift = tongue.Look, tongue.Shift
			local lean = math.rad(look.Lean)
			-- Slow and heavy, like smoke.
			local out = (sin(time * 2.6 + shift) * 0.6 + sin(time * 4.1 + shift * 2) * 0.4) * look.Size * outside * 0.55
			local big = look.Size * outside * size * (1 + sin(time * 3.3 + shift * 3) * 0.1)
			local place, extent, turn = UDim2.fromScale(look.X + sin(lean) * out, look.Y - cos(lean) * out), UDim2.fromScale(big, big), look.Lean + sin(time * 2.1 + shift * 1.7) * 10
			for _, holder in tongue.Holders do
				holder.Position, holder.Size, holder.Rotation = place, extent, turn
			end
		end
		glow.Transparency = math.clamp(0.25 + sin(time * 1.7) * 0.12 - hot * 0.2, 0, 1)
		running.Rotation = time * (70 + 200 * heat) % 360
		if not isResting then
			for index, wave in waves do
				setWave(wave, (time / RING_TIME + index / RINGS) % 1, 0.75 * outside, 4)
			end
		end
	end

	-- What happens after the card has flipped over, in seconds from then.
	local function updateShown(after: number, step: number, isResting: boolean)
		if plate then
			plate.Size = UDim2.fromScale(1.2 * (if isResting then 1 else snap(after, 0.05, 0.4)), 0.2)
		end
		if badge then
			local size = 0.32 * (if isResting then 1 else snap(after, 0.4, 0.65) * (1 + sin(after * 3) * 0.04))
			badge.Size = UDim2.fromScale(size, size)
		end
		if isResting then
			return
		end
		-- The whole card floats.
		local float = math.min(after, 1)
		local jolt = math.exp((now - joltedAt) * -7)
		box.Position = UDim2.fromScale(0.5 + sin(now * 67) * 0.05 * jolt, 0.5 + sin(after * 1.6) * 0.018 * float + sin(now * 79) * 0.05 * jolt)
		box.Rotation = sin(after * 1.1) * 0.9 * float + sin(now * 53) * 5 * jolt
		-- A circle around the card, seen from the side. A hit throws the stones out, and they come back.
		turned += step * (0.75 + 3 * math.max(hot, heat * 0.5))
		local arrived = math.clamp(after * 1.6 - 0.3, 0, 1)
		for index, stone in stones do
			local turn = turned + stone.Shift
			local far = stone.Far * (1 + 0.22 * math.max(hot, 0) * outside) * (1.6 - 0.6 * arrived)
			local x, y = cos(turn) * 0.7 * far, sin(turn) * 0.24 * far
			local tilt = 0.24
			local holder = stone.Holder
			holder.ZIndex = if sin(turn) > 0 then FRONT else BEHIND
			local big = stone.Size * (1 + 0.3 * sin(turn)) * arrived
			holder.Size = UDim2.fromScale(big, big)
			holder.Position = UDim2.fromScale(0.5 + x * cos(tilt) - y * sin(tilt), 0.5 + x * sin(tilt) + y * cos(tilt) + sin(now * 1.9 + index * 2) * 0.02)
			holder.Rotation = turned * 40 * (if index % 2 == 0 then 1 else -1) + index * 50
		end
		setWave(burst, math.clamp((now - burstAt) / 0.6, 0, 1), 1.3 * outside, 15)
		setBolts(now - joltedAt)
		if shimmer then
			shimmer.Offset = V2(-1.2 + 2.4 * math.clamp((after % 3) / 0.9, 0, 1), 0)
		end
	end

	local wasResting: boolean? = nil
	local wasUsed = false
	local moving = RunService.RenderStepped:Connect(function(step)
		wasUsed = hasUsedAbility() or wasUsed
		if isPaused then -- it reacts once it can be seen again, such as after the cutscene of an ability
			return
		elseif slot and not saved and not isOver and not wasUsed and now - burstAt > 1.2 then
			saved = step
			return
		end
		step += saved or 0
		saved = nil
		local isResting = GuiService.ReducedMotionEnabled or Settings.get("LowGraphics")
		if isResting ~= wasResting then
			wasResting = isResting
			for _, stone in if shownAt then stones else {} do
				stone.Holder.Visible = not isResting
			end
			for _, wave in waves do
				wave.Line.Enabled = not isResting
			end
			burst.Line.Enabled = not isResting
			if isResting then
				setBolts(BOLT_TIME)
			end
		end
		now += step
		hot += (heat - hot) * math.min(step * 7, 1)
		update(if isResting then 0.4 else now, isResting)
		local isUsed = wasUsed
		wasUsed = false
		if shownAt and eye then
			if isUsed and not isResting then
				hit()
			end
			if isOver then
				local pointer = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
				local away = (pointer - box.AbsolutePosition - box.AbsoluteSize / 2) / math.max(box.AbsoluteSize.Y / 2, 1)
				eye.watch(V2(away.X, -away.Y))
			end
			eye.update(step, isResting, hot)
			updateShown(now - shownAt, step, isResting)
		end
	end)
	box.Destroying:Connect(function()
		moving:Disconnect()
	end)

	----------------------------------------------------------------------
	-- The other side of the card
	----------------------------------------------------------------------
	-- A dark blade with a point at both ends.
	local function addPlate(name: TextLabel): Frame
		local holder = draw(box, "Plate", V2(0.5, 0.905), V2(1.2, 0.2), INK, PLATE)
		holder.BackgroundTransparency = 1
		for index, look in { { Color = INK, Tall = 1.16, Out = 0.03 }, { Color = PALE, Tall = 0.94, Out = 0 }, { Color = rgb(46, 22, 98), Tall = 0.78, Out = -0.012 } } do
			draw(holder, "Band", V2(0.5, 0.5), V2(0.84, look.Tall), look.Color, index)
			for _, side in { 0, 1 } do
				local wide = 0.08 + look.Out
				local tip = draw(holder, "Tip", V2(if side == 0 then 0.08 - wide / 2 + 0.002 else 0.92 + wide / 2 - 0.002, 0.5), V2(wide, look.Tall), look.Color, index)
				-- Its flat side is at the band.
				Drawing.cutTip(tip, if side == 0 then 0 else 180, 38)
			end
		end
		name.Parent = holder
		name.AnchorPoint = V2(0.5, 0.5)
		name.Position, name.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.84, 0.72)
		name.TextColor3 = WHITE
		name.ZIndex = 5
		return holder
	end

	-- The rings of his eye, with the word in the middle.
	local function addBadge(text: TextLabel): Frame
		local holder = createHolder(box, "Badge", V2(0.04, 0.04), 0.32, TOP)
		for index, look in { { Size = 1, Color = INK }, { Size = 0.9, Color = PALE }, { Size = 0.78, Color = DEEP }, { Size = 0.7, Color = PALE } } do
			round(draw(holder, "Ring", V2(0.5, 0.5), V2(look.Size, look.Size), look.Color, index), CIRCLE)
		end
		text.Parent = holder
		text.AnchorPoint = V2(0.5, 0.5)
		text.Position, text.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.42)
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.TextColor3 = WHITE
		text.ZIndex = 5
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
				hit()
			elseif not isHovering and eye then
				eye.watch(nil)
			end
		end,
		-- For when nobody can see it.
		Pause = function(isOff: boolean)
			isPaused = isOff
		end,
		-- Without a name and a rarity it is just the picture.
		Show = function(name: TextLabel?, rarity: TextLabel?, new: TextLabel?)
			heat, hot = 0, 1.2 -- the fire shoots up once more
			light.BackgroundTransparency = 1
			eye = AncientEye.create(box, V2(0.5, 0.5), V2(0.88, 0.88), 1)
			shownAt, burstAt = now, now
			wasResting = nil
			if not name or not rarity then
				return
			end
			plate = addPlate(name)
			if new then
				badge = addBadge(new)
			end
			rarity.AnchorPoint = V2(0.5, 0.5)
			rarity.Position, rarity.Size = UDim2.fromScale(0.5, 1.12), UDim2.fromScale(1.1, 0.19)
			rarity.TextColor3 = WHITE
			rarity.ZIndex = PLATE + 2
			kind = rarity
			shimmer = addGradient(kind, Enum.GradientType.Linear, { { 0, PALE }, { 0.42, PALE }, { 0.5, WHITE }, { 0.58, PALE }, { 1, PALE } })
		end,
	}
end

return AncientCard
