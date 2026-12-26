--!strict
-- The eye of the Ancient Ninja, looking out of his card: pale violet from corner to corner, with four rings around a
-- small pupil, like ripples on still water. It is cold: it moves slowly, hardly blinks, and follows the pointer. hit
-- shows impact frames as in anime, and pulls the rings together for a moment.
--
-- Keep at most three hits in any second, because more flashes than that can give people seizures. AncientCard decides
-- when it is hit, and never does that with reduced motion or low graphics.
--
-- X goes to the right and Y up, from the middle of the eye. A unit is a bit more than a hundredth of the card.

local Drawing = require(script.Parent:WaitForChild("Drawing"))

local V2 = Vector2.new
local rgb = Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

local UNIT = 0.0135 -- how much of the card a unit is
local HALF = 45 -- from the middle of the eye to its corners, just outside the card
local PIECES = 12 -- of each eyelid
local MIDDLE = V2(0.5, 0.47)
local TILT = -8 -- degrees
local PALE = rgb(184, 164, 217) -- the whole eye
local RING = rgb(72, 44, 116)
local SKIN, CREASE, HAIR, HAIR_LIGHT = rgb(66, 50, 96), rgb(36, 25, 56), rgb(12, 9, 18), rgb(46, 34, 72)

local RINGS, GAP, THICK = 4, 6.4, 1.5 -- how many, from one to the next, and how thick
local PUPIL = 2.7

local HITS = { 0, 0.42 } -- seconds, of one call of hit
local FRAME = 0.09 -- seconds that one impact frame lasts
local WAIT = 1 -- seconds until it can be hit again
local RIPPLE_EVERY, RIPPLE_TIME = 3, 1.7 -- seconds

-- What covers what.
local BALL, IRIS, RIPPLE, CENTER, SHADE, LID, LINE, AURA, LOCKS, SPEED = 1, 2, 12, 13, 14, 15, 16, 18, 20, 24

-- What everything looks like in an impact frame. Paper is the background, and Ink is drawn on it.
type Palette = { Paper: Color3, Ink: Color3, Eye: Color3 }
local INK: Palette = { Paper = WHITE, Ink = BLACK, Eye = WHITE }
local CHALK: Palette = { Paper = BLACK, Ink = WHITE, Eye = BLACK }
local VIOLET: Palette = { Paper = rgb(92, 40, 176), Ink = BLACK, Eye = rgb(206, 186, 246) }

-- The two frames of each hit. They take turns.
type Impact = { Look: Palette, Zoom: number, Lean: number, HasWaves: boolean? }
local IMPACTS: { { Impact } } = {
	{ { Look = INK, Zoom = 1.3, Lean = 8 }, { Look = CHALK, Zoom = 1.15, Lean = 4 } },
	{ { Look = VIOLET, Zoom = 2, Lean = -10 }, { Look = CHALK, Zoom = 1.7, Lean = -6 } },
	{ { Look = CHALK, Zoom = 0.7, Lean = 6, HasWaves = true }, { Look = VIOLET, Zoom = 0.78, Lean = -3, HasWaves = true } },
}

export type Eye = {
	update: (step: number, isResting: boolean, heat: number) -> (),
	hit: () -> boolean, -- false if the last one was just now
	watch: (place: Vector2?) -> (), -- from -1 to 1, or nil to look around again
}

-- The edges of the open eye: narrow, and nearly straight at the top. side goes from -1 in one corner to 1 in the other.
local function getTop(side: number): number
	return 14.5 * (1 - math.abs(side) ^ 2.8) * (1 + 0.16 * side)
end
local function getBottom(side: number): number
	return -11.5 * (1 - math.abs(side) ^ 2) * (1 - 0.2 * side)
end

local function at(x: number, y: number): Vector2
	return V2(0.5 + x * UNIT, 0.5 - y * UNIT)
end

local AncientEye = {}

function AncientEye.create(parent: GuiObject, middle: Vector2, size: Vector2, order: number): Eye
	local random = Random.new()
	-- This cuts off everything outside the card, also when the card is tilted. It only works in a ScreenGui with the
	-- ZIndexBehavior Sibling.
	local canvas = Instance.new("CanvasGroup")
	canvas.Name = "Eye"
	canvas.AnchorPoint = V2(0.5, 0.5)
	canvas.Position, canvas.Size = UDim2.fromScale(middle.X, middle.Y), UDim2.fromScale(size.X, size.Y)
	canvas.BackgroundColor3 = SKIN
	canvas.BorderSizePixel = 0
	canvas.ZIndex = order
	Drawing.round(canvas, UDim.new(0.05, 0))
	canvas.Parent = parent
	local pixels = math.max(canvas.AbsoluteSize.Y / 150, 0.4)
	local screen = Drawing.createHolder(canvas, "Screen", V2(0.5, 0.5), 1)
	local head = Drawing.createHolder(screen, "Head", MIDDLE, 1)
	local ball = Drawing.createHolder(head, "Ball", V2(0.5, 0.5), 1, IRIS) -- everything that looks around
	local locks = Drawing.createHolder(head, "Hair", V2(0.5, 0.5), 1, LOCKS)

	-- What each shape is, so an impact frame can paint it.
	local paint: { [Frame]: { Kind: string, Color: Color3 } } = {}
	local function add(holder: Instance, kind: string, color: Color3, place: Vector2, extent: Vector2, depth: number): Frame
		local frame = Drawing.draw(holder, kind, place, extent, color, depth)
		paint[frame] = { Kind = kind, Color = color }
		return frame
	end
	local function addRound(kind: string, color: Color3, depth: number): Frame
		local frame = add(ball, kind, color, V2(0.5, 0.5), Vector2.zero, depth)
		Drawing.round(frame, Drawing.CIRCLE)
		return frame
	end
	local function setRound(frame: Frame, radius: number)
		frame.Size = UDim2.fromScale(radius * 2 * UNIT, radius * 2 * UNIT)
	end
	local function addSpike(holder: Instance, kind: string, color: Color3, depth: number, root: Vector2, way: Vector2, long: number, half: number)
		local spike = Drawing.addSpike(holder, kind, color, depth)
		paint[spike.Frame] = { Kind = kind, Color = color }
		Drawing.setSpike(spike, root, way, long * UNIT, half * UNIT)
	end

	----------------------------------------------------------------------
	-- The eyeball: one colour everywhere, and rings that the eyelids cut off
	----------------------------------------------------------------------
	add(head, "Eye", PALE, at(0, 0), V2(HALF * 2.1, 52) * UNIT, BALL)
	-- A ring is a dark disc with a pale one on it, from the widest to the smallest.
	local rings: { { Dark: Frame, Pale: Frame, Place: number } } = {}
	for index = 1, RINGS do
		local depth = IRIS + index * 2
		rings[index] = { Dark = addRound("Ink", RING, depth), Pale = addRound("Eye", PALE, depth + 1), Place = RINGS + 1 - index }
	end
	setRound(addRound("Ink", BLACK, CENTER), PUPIL)
	local shownGap = 0
	local function setRings(gap: number)
		if math.abs(gap - shownGap) > 0.01 then
			shownGap = gap
			for _, ring in rings do
				setRound(ring.Dark, ring.Place * gap + THICK / 2)
				setRound(ring.Pale, ring.Place * gap - THICK / 2)
			end
		end
	end
	setRings(GAP)
	-- Now and then a ripple of light runs over them.
	local function addCircle(holder: Instance, depth: number, color: Color3): (Frame, UIStroke)
		local circle = Drawing.draw(holder, "Circle", V2(0.5, 0.5), Vector2.zero, BLACK, depth)
		circle.BackgroundTransparency = 1
		Drawing.round(circle, Drawing.CIRCLE)
		return circle, Drawing.outline(circle, 0, color)
	end
	local ripple, light = addCircle(ball, RIPPLE, rgb(246, 238, 255))

	-- The shade under the upper eyelid, and in both corners.
	local shade = Drawing.draw(head, "Shade", at(0, 7), V2(HALF * 2.1, 20) * UNIT, rgb(44, 22, 84), SHADE)
	Drawing.addGradient(shade, Enum.GradientType.Linear, nil, { { 0, 0.12 }, { 0.3, 0.4 }, { 0.75, 0.86 }, { 1, 1 } }).Rotation = 90
	local corners = Drawing.draw(head, "Corners", at(0, 0), V2(HALF * 2.1, 52) * UNIT, rgb(44, 22, 84), SHADE)
	Drawing.addGradient(corners, Enum.GradientType.Linear, nil, { { 0, 0.2 }, { 0.24, 0.85 }, { 0.36, 1 }, { 0.68, 1 }, { 0.8, 0.85 }, { 1, 0.2 } })

	----------------------------------------------------------------------
	-- The eyelids. Each piece is a big block with one side along the edge of the eye. The eye bulges out everywhere, so
	-- the rest of a block never covers it. The upper one has a thick black edge, and a fold above it.
	----------------------------------------------------------------------
	type Lid = { Get: (side: number) -> number, Out: number, Low: number, High: number, Block: Frame, Line: Frame, Thick: number, Fold: Frame? }
	local lids: { Lid } = {}
	local BIG = 0.8
	for piece = 1, PIECES do
		local low, high = (piece - 1) / PIECES * 2 - 1, piece / PIECES * 2 - 1
		for _, isTop in { true, false } do
			local function addPart(kind: string, color: Color3, depth: number): Frame
				return add(head, kind, color, V2(0.5, 0.5), V2(BIG, BIG), depth)
			end
			table.insert(lids, {
				Get = if isTop then getTop else getBottom,
				Out = if isTop then 1 else -1,
				Low = low,
				High = high,
				Block = addPart("Paper", SKIN, LID),
				Line = addPart("Ink", BLACK, LINE),
				Thick = if isTop then 4.6 + (low + high) * 0.6 else 1.3,
				Fold = if isTop then addPart("Ink", CREASE, LINE) else nil,
			})
		end
	end
	-- open is 1 for its normal, narrow look.
	local function setLids(open: number)
		for _, lid in lids do
			local from, to = at(lid.Low * HALF, lid.Get(lid.Low) * open), at(lid.High * HALF, lid.Get(lid.High) * open)
			local way = to - from
			local long = way.Magnitude
			local turn = math.deg(math.atan2(way.Y, way.X))
			local out = V2(way.Y, -way.X) / long * lid.Out
			local center = (from + to) / 2
			local function set(part: Frame, place: Vector2, wide: number, thick: number)
				part.Position, part.Size, part.Rotation = UDim2.fromScale(place.X, place.Y), UDim2.fromScale(wide, thick), turn
			end
			set(lid.Block, center + out * BIG / 2, BIG, BIG)
			local thick = lid.Thick * UNIT
			set(lid.Line, center + out * thick * 0.3, long + thick * 0.5, thick)
			if lid.Fold then
				set(lid.Fold, center + out * 7.6 * UNIT, long + 0.6 * UNIT, 1.1 * UNIT)
			end
		end
	end

	-- A faint light around the eye, on the skin.
	local aura = Drawing.draw(head, "Aura", at(0, 1), V2(1.5, 0.95), rgb(168, 112, 255), AURA)
	Drawing.addGradient(aura, Enum.GradientType.Radial, nil, { { 0, 1 }, { 0.3, 0.92 }, { 0.5, 0.62 }, { 0.75, 0.86 }, { 1, 1 } })

	-- A low, stern brow, and a thick mane of long black hair that hangs over it. The locks at the sides reach past the
	-- bottom of the card, and two thin ones cross the eye. Keep the middle free, so the pupil and its rings can be seen.
	addSpike(head, "Ink", HAIR, LINE + 1, at(38, 27), V2(-1, 0.13).Unit, 66, 4.2)
	for _, look in {
		{ X = -50, Lean = 0.1, Long = 125, Half = 17 },
		{ X = -38, Lean = 0.13, Long = 88, Half = 12 },
		{ X = -27, Lean = 0.06, Long = 74, Half = 6 },
		{ X = -21, Lean = 0.12, Long = 38, Half = 11 },
		{ X = -8, Lean = 0.06, Long = 31, Half = 11 },
		{ X = 5, Lean = -0.05, Long = 33, Half = 11 },
		{ X = 18, Lean = -0.1, Long = 40, Half = 11 },
		{ X = 27, Lean = -0.02, Long = 78, Half = 6 },
		{ X = 36, Lean = -0.1, Long = 92, Half = 12 },
		{ X = 49, Lean = -0.08, Long = 125, Half = 17 },
	} do
		local way = V2(look.Lean, 1).Unit
		addSpike(locks, "Ink", HAIR, 1, at(look.X, 44), way, look.Long, look.Half)
		-- Light on it, so a thick lock still looks like hair.
		for _, strand in { { Side = 0.2, Long = 0.8, Half = 0.13 }, { Side = -0.3, Long = 0.62, Half = 0.08 } } do
			addSpike(locks, "Paper", HAIR_LIGHT, 2, at(look.X + look.Half * strand.Side, 44), way, look.Long * strand.Long, look.Half * strand.Half)
		end
	end

	----------------------------------------------------------------------
	-- Only in impact frames: lines that shoot at the eye, and waves around it
	----------------------------------------------------------------------
	local lines: { Drawing.Spike } = {}
	for index = 1, 26 do
		local kind = if index % 3 == 0 then "Paper" else "Ink"
		local line = Drawing.addSpike(screen, kind, BLACK, SPEED)
		paint[line.Frame] = { Kind = kind, Color = BLACK }
		lines[index] = line
	end
	local function setLines(isShown: boolean)
		for index, line in lines do
			line.Frame.Visible = isShown
			if isShown then
				local turn = (index + random:NextNumber(-0.4, 0.4)) / #lines * 2 * PI
				local out = V2(math.cos(turn), math.sin(turn))
				Drawing.setSpike(line, MIDDLE + out * (random:NextNumber(0.36, 0.52) + 0.6), -out, 0.6, random:NextNumber(0.015, 0.06))
			end
		end
	end
	local waves: { UIStroke } = {}
	for index = 1, 3 do
		local circle, line = addCircle(head, SPEED, BLACK)
		setRound(circle, 34 + index * 13)
		line.Thickness = (7 - index) * pixels
		waves[index] = line
	end

	local shown: Impact? = nil
	local function show(impact: Impact?)
		shown = impact
		local look = impact and impact.Look
		canvas.BackgroundColor3 = if look then look.Paper else SKIN
		for frame, item in paint do
			frame.BackgroundColor3 = if look then (look :: any)[item.Kind] else item.Color
		end
		shade.Visible, corners.Visible, aura.Visible = look == nil, look == nil, look == nil
		setLines(impact ~= nil)
		for _, line in waves do
			line.Enabled = impact ~= nil and impact.HasWaves == true
			line.Color = if look then look.Ink else BLACK
		end
	end
	show(nil)

	----------------------------------------------------------------------
	-- Movement
	----------------------------------------------------------------------
	local now = 0
	local hitAt, count = -10, 0
	local gaze, target, watched = Vector2.zero, Vector2.zero, nil :: Vector2?
	local lookAt, blinkAt = 1.2, 4
	local shownOpen = -1

	local function getImpact(since: number): Impact?
		for index, start in HITS do
			if since >= start and since < start + FRAME * 2 then
				return IMPACTS[(count + index) % #IMPACTS + 1][if since < start + FRAME then 1 else 2]
			end
		end
		return nil
	end

	return {
		update = function(step: number, isResting: boolean, heat: number)
			now += step
			local since = now - hitAt
			local impact = if isResting then nil else getImpact(since)
			if impact ~= shown then
				show(impact)
			end
			-- Right after a hit it opens wide, and its rings spring back out.
			local after = since - (if since >= HITS[2] then HITS[2] else 0)
			local shock = if isResting then 0 else math.exp(after * -3)

			if isResting then
				target = watched or Vector2.zero
			elseif watched then
				target = watched
			elseif now >= lookAt then
				-- One slow look at a time, and mostly straight at the player.
				target = if random:NextNumber() < 0.45 then Vector2.zero else V2(random:NextNumber(-8, 8), random:NextNumber(-1.5, 2))
				lookAt = now + random:NextNumber(1.3, 2.8)
			end
			gaze = gaze:Lerp(target, 1 - math.exp(step * (if watched then -11 else -4.5)))
			ball.Position = UDim2.fromScale(0.5 + gaze.X * UNIT, 0.5 - gaze.Y * UNIT)
			setRings(GAP * (1 - 0.5 * shock * math.cos(after * 15)))

			local life = if isResting then 1 else (now % RIPPLE_EVERY) / RIPPLE_TIME
			light.Enabled = life < 1
			if life < 1 then
				setRound(ripple, PUPIL + 38 * (1 - (1 - life) ^ 1.6))
				light.Thickness = 2.2 * pixels
				light.Transparency = 0.45 + 0.55 * life
			end

			local open = 1 + 0.45 * shock + (if watched then 0.08 else 0)
			if not isResting and shock < 0.2 then
				if now > blinkAt + 0.34 then
					blinkAt = now + random:NextNumber(4, 7)
				end
				open *= 1 - 0.95 * math.sin(math.clamp((now - blinkAt) / 0.34, 0, 1) * PI) ^ 2
			end
			if math.abs(open - shownOpen) > 0.002 then
				shownOpen = open
				setLids(open)
			end
			aura.BackgroundTransparency = if isResting then 0.2 else math.clamp(0.3 + 0.16 * math.sin(now * 1.7) - 0.3 * heat, 0, 1)
			locks.Rotation = if isResting then 0 else math.sin(now * 1.3) * 1.1 + math.sin(now * 2.9) * 0.5 + 5 * shock * math.sin(now * 24)

			if impact then
				head.Size = UDim2.fromScale(impact.Zoom, impact.Zoom)
				head.Position = UDim2.fromScale(MIDDLE.X, MIDDLE.Y)
				head.Rotation = TILT + impact.Lean
			else
				local zoom = 1 + 0.1 * shock
				head.Size = UDim2.fromScale(zoom, zoom)
				head.Position = UDim2.fromScale(MIDDLE.X + math.sin(now * 71) * 0.02 * shock, MIDDLE.Y + math.sin(now * 83) * 0.02 * shock)
				head.Rotation = TILT
			end
		end,
		hit = function(): boolean
			if now - hitAt < WAIT then
				return false
			end
			hitAt = now
			-- It looks straight at the player for a moment.
			gaze, target = Vector2.zero, Vector2.zero
			lookAt = now + HITS[2] + 1.2
			count += #HITS
			return true
		end,
		watch = function(place: Vector2?)
			watched = if place then V2(math.clamp(place.X, -1, 1) * 11, math.clamp(place.Y, -1, 1) * 3) else nil
		end,
	}
end

return AncientEye
