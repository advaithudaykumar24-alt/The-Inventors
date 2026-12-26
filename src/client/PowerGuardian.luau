--!strict
-- For show only: the body of the giant guardian of the Ancient Ninja. It is an armoured warrior of violet light: many
-- small plates that lie over each other, dark underneath and bright along their edges. Our own design.
-- PowerEffects moves it and adds the fire around it.
--
-- The guardian looks to -Z. The middle of its chest is at 0, 0, 0, because that is where the player floats. Every piece
-- belongs to a joint, and its place is counted from there. getJoints says where the joints are at a moment.

-- Hundreds of loose plates would be slow, and everything inside them would show through. So they are merged into solid
-- pieces, about four for each joint: ReplicatedStorage.GuardianModel. That is only in the live place, not in the repo.
-- After a change here, make it again in Edit mode: require a copy of this module and call bake(). Without the model,
-- the guardian is built from the loose plates.

local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PowerGuardian = {}

-- Core is what is dark under the plates. Vein is a thin line inside a plate, Seam the bright edge of one.
-- Glow is a thin shell of light around the plates.
export type Kind = "Core" | "Plate" | "Seam" | "Vein" | "Eye" | "Blade" | "Glow"
export type Bone = {
	Part: BasePart,
	Place: CFrame,
	Joint: string,
	Kind: Kind,
	Clear: number, -- how see-through it is
	Size: Vector3,
	When: number, -- 0 to 1: how late it flies into place when the guardian is built
	Flow: number, -- where the light that flows through the armour is on it
}
export type Fire = { Part: BasePart, Size: number, Rate: number }
export type Guardian = { Model: Model, Bones: { Bone }, Fires: { Fire }, Eyes: { BasePart } }
export type Pose = {
	Home: CFrame,
	Big: number, -- its size, 1 while the player flies
	Now: number, -- seconds
	Lean: Vector3, -- X is how fast it flies ahead, Z how fast to the side, from -1 to 1
	Look: number, -- how far its head is turned, in radians
	Strike: Strike,
}
export type Strike = {
	Kind: string, -- one of STRIKES
	Wind: number, -- 0 to 1: how far it has pulled back
	Hit: number, -- 0 to 1: how far it has swung through
	Weight: number, -- 1 until it goes back to its fighting stance
}

-- An arm: Turn is out to the side below 0 and across the chest above it, Lift 0 hangs down, 90 points ahead and 180 up,
-- Out is away from the body, Bend is the elbow, and Curl the fingers. All in degrees.
type Arm = { Turn: number, Lift: number, Out: number, Bend: number, Curl: number }
-- The whole body: Turn to its left, Tip back, Roll to its left, and Ahead and Up in studs. Lead is the arm that hits.
type Stance = { Turn: number, Tip: number, Roll: number, Ahead: number, Up: number, Lead: Arm, Other: Arm }

-- Between two hits it stands low like a fighter, one claw in front and the other pulled back.
local READY: Stance = {
	Turn = -20, Tip = -13, Roll = -3, Ahead = 0, Up = -0.4,
	Lead = { Turn = -72, Lift = 44, Out = 34, Bend = 88, Curl = 42 }, Other = { Turn = 8, Lift = 66, Out = 24, Bend = 58, Curl = 30 },
}
-- Every hit: first pulled back, and then all the way through. An arm goes along when the body tips, so after a hit it
-- is lifted higher than it looks. For a hit with the left arm everything is mirrored.
local STRIKES: { [string]: { Wind: Stance, Hit: Stance } } = {
	Claw = {
		Wind = {
			Turn = -56, Tip = 14, Roll = -15, Ahead = -2.2, Up = 1.4,
			Lead = { Turn = -58, Lift = 132, Out = 16, Bend = 84, Curl = 60 }, Other = { Turn = 24, Lift = 92, Out = 8, Bend = 10, Curl = 10 },
		},
		Hit = {
			Turn = 66, Tip = -34, Roll = 16, Ahead = 3.4, Up = -1.6,
			Lead = { Turn = 24, Lift = 114, Out = 0, Bend = 6, Curl = 26 }, Other = { Turn = -104, Lift = 46, Out = 34, Bend = 84, Curl = 72 },
		},
	},
	Slam = { -- both fists from above
		Wind = {
			Turn = 0, Tip = 22, Roll = 0, Ahead = -2, Up = 3,
			Lead = { Turn = 14, Lift = 166, Out = 10, Bend = 40, Curl = 78 }, Other = { Turn = 14, Lift = 166, Out = 10, Bend = 40, Curl = 78 },
		},
		Hit = {
			Turn = 0, Tip = -48, Roll = 0, Ahead = 3.6, Up = -2.8,
			Lead = { Turn = 14, Lift = 104, Out = 4, Bend = 4, Curl = 82 }, Other = { Turn = 14, Lift = 104, Out = 4, Bend = 4, Curl = 82 },
		},
	},
	Blade = { -- in the cutscene
		Wind = {
			Turn = -46, Tip = 24, Roll = -12, Ahead = -3, Up = 2,
			Lead = { Turn = -14, Lift = 160, Out = 12, Bend = 40, Curl = 84 }, Other = { Turn = 34, Lift = 86, Out = 6, Bend = 24, Curl = 12 },
		},
		Hit = {
			Turn = 30, Tip = -38, Roll = 14, Ahead = 5, Up = -2.6,
			Lead = { Turn = 6, Lift = 84, Out = 0, Bend = 6, Curl = 84 }, Other = { Turn = -106, Lift = 42, Out = 40, Bend = 70, Curl = 60 },
		},
	},
	Roar = { -- its arms burst open when it appears
		Wind = {
			Turn = 0, Tip = 20, Roll = 0, Ahead = 0, Up = 1,
			Lead = { Turn = -82, Lift = 74, Out = 30, Bend = 44, Curl = 6 }, Other = { Turn = -82, Lift = 74, Out = 30, Bend = 44, Curl = 6 },
		},
		Hit = READY,
	},
}
-- The seconds of one hit while the player flies: slowly back, through, stay there, and slowly back to the stance.
local BACK, THROUGH, STAY, REST = 0.95, 0.32, 0.36, 0.67
PowerGuardian.Beat = BACK + THROUGH + STAY + REST
PowerGuardian.Lands = BACK + THROUGH * 0.62 -- into a beat, when it hits
local ORDER = { "Right", "Left", "Slam" }

-- What it does after some seconds of flight: the strike, whether its left arm leads, and which one it is.
function PowerGuardian.getStrike(seconds: number): (Strike, boolean, number)
	local count = math.max(math.floor(seconds / PowerGuardian.Beat), 0)
	local now = math.max(seconds - count * PowerGuardian.Beat, 0)
	local kind = ORDER[count % #ORDER + 1]
	local back = math.min(now / BACK, 1)
	local through = math.clamp((now - BACK) / THROUGH, 0, 1)
	local rest = math.clamp((now - BACK - THROUGH - STAY) / REST, 0, 1)
	return {
		Kind = if kind == "Slam" then "Slam" else "Claw",
		Wind = 1 - (1 - back) ^ 2.6,
		Hit = through ^ 2.2 * (1 + 0.1 * math.sin(math.clamp((now - BACK - THROUGH) / STAY, 0, 1) * math.pi)), -- a little too far, because it is so heavy
		Weight = 1 - rest * rest * (3 - 2 * rest),
	}, kind == "Left", count
end

local INK, DARK = Color3.fromRGB(7, 4, 22), Color3.fromRGB(20, 12, 54)
local MID, PALE = Color3.fromRGB(52, 32, 118), Color3.fromRGB(100, 72, 186)
local EDGE, HOT = Color3.fromRGB(122, 62, 255), Color3.fromRGB(222, 200, 255)
-- In the cutscene it is solid. PowerEffects makes it clearer while someone flies in it.
local CLEAR: { [Kind]: number } = { Core = 0, Plate = 0, Seam = 0, Vein = 0.2, Eye = 0, Blade = 0, Glow = 0.2 }
local PANELS = 7 -- of the robe
local LIGHT, BACKLIGHT = Vector3.new(-0.5, 0.62, -0.6), Vector3.new(0.45, 0.6, 0.66)

local UP = Vector3.yAxis

local function getShade(way: Vector3): number
	return math.clamp(math.max(way:Dot(LIGHT), way:Dot(BACKLIGHT) * 0.9, 0) + 0.04, 0, 1)
end

-- Light plates on the side of the light and dark ones away from it, so the armour has volume. Neon has no shade of its own.
local function getTone(way: Vector3): Color3
	local shade = getShade(way)
	return if shade < 0.5 then DARK:Lerp(MID, shade * 2) else MID:Lerp(PALE, shade * 2 - 1)
end

local function sculpt(): Guardian
	local model = Instance.new("Model")
	model.Name = "Guardian"
	local bones: { Bone } = {}
	local fires: { Fire } = {}
	local eyes: { BasePart } = {}
	local when = 0
	local scale = 1 -- of what is added now

	local function add(joint: string, kind: Kind, size: Vector3, place: CFrame, color: Color3, isRound: boolean?): Part
		local part = Instance.new("Part")
		part.Size, part.Color, part.Material = size * scale, color, Enum.Material.Neon
		part.Anchored, part.CastShadow = true, false
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		if isRound then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = model
		table.insert(bones, {
			Part = part, Place = place.Rotation + place.Position * scale, Joint = joint, Kind = kind, Clear = CLEAR[kind],
			Size = part.Size, When = when, Flow = place.Position.Y * 0.35 + math.abs(place.Position.X) * 0.12,
		})
		return part
	end

	-- A flat piece from one place to another. Tall is its size along up, and thick the other way.
	local function slab(joint: string, kind: Kind, from: Vector3, to: Vector3, up: Vector3, tall: number, thick: number, color: Color3?): Part
		local place = CFrame.lookAt((from + to) / 2, to, up)
		return add(joint, kind, Vector3.new(thick, tall, (to - from).Magnitude + math.min(thick, tall) * 0.3), place, color or getTone(place.RightVector * math.sign(place.RightVector.X + 0.001)))
	end

	-- A horn or a feather: it bends towards by, and gets thinner until it is a point. One of its edges glows.
	local function horn(joint: string, from: Vector3, by: Vector3, to: Vector3, up: Vector3, count: number, tall: number, thick: number, edge: boolean, kind: Kind?, tone: Color3?)
		local before = from
		local pieces = count * 3
		for index = 1, pieces do
			local share = index / pieces
			local place = from:Lerp(by, share):Lerp(by:Lerp(to, share), share)
			local left = 1 - (index - 0.5) / pieces * 0.95
			local high, wide = tall * left, thick * (0.3 + 0.7 * left)
			local spot = CFrame.lookAt((before + place) / 2, place, up)
			local long = (place - before).Magnitude * 1.25
			local color = tone or DARK:Lerp(PALE, math.min(share * 1.3, 1)):Lerp(EDGE, math.max(share - 0.6, 0))
			-- Two bars across each other, so it has a ridge on both sides.
			add(joint, kind or "Plate", Vector3.new(wide * 0.62, high, long), spot, color)
			add(joint, kind or "Plate", Vector3.new(wide, high * 0.5, long), spot, color:Lerp(PALE, 0.25))
			if edge then
				add(joint, "Seam", Vector3.new(0.1, 0.1, long), spot * CFrame.new(0, high * 0.5, 0), EDGE:Lerp(HOT, share * 0.6))
			end
			before = place
		end
	end

	-- A row of plates around a body, from one angle to another. 0 degrees is the front, 90 the right. High and Low are the
	-- half width and half depth at the top and the bottom.
	type Band = { Top: number, Bottom: number, High: Vector2, Low: Vector2, From: number, To: number, Count: number, Thick: number?, Seam: boolean?, Vein: boolean?, Middle: Vector3?, Dark: number? }
	local function band(joint: string, row: Band)
		local thick = row.Thick or 0.34
		local middle = row.Middle or Vector3.zero
		local function getPoint(angle: number, half: Vector2, y: number): Vector3
			return middle + Vector3.new(math.sin(angle) * half.X, y, -math.cos(angle) * half.Y)
		end
		local count = row.Count * 2
		for index = 1, count do
			local a = math.rad(row.From + (row.To - row.From) * (index - 1) / count)
			local b = math.rad(row.From + (row.To - row.From) * index / count)
			local topA, topB = getPoint(a, row.High, row.Top), getPoint(b, row.High, row.Top)
			local lowA, lowB = getPoint(a, row.Low, row.Bottom), getPoint(b, row.Low, row.Bottom)
			local top, low = (topA + topB) / 2, (lowA + lowB) / 2
			local place = CFrame.fromMatrix((top + low) / 2, ((topB - topA) + (lowB - lowA)).Unit, (top - low).Unit):Orthonormalize()
			local wide = ((topB - topA).Magnitude + (lowB - lowA).Magnitude) / 2
			local out = place.LookVector
			local color = getTone(out)
			color = if row.Dark then color:Lerp(INK, row.Dark) else color
			add(joint, "Plate", Vector3.new(wide * 1.03, (top - low).Magnitude, thick), place, color)
			if index % 2 == 0 then -- every second one has a smaller plate on top
				add(joint, "Plate", Vector3.new(wide * 0.78, (top - low).Magnitude * 0.62, thick + 0.26), place * CFrame.new(0, 0.06, 0), color:Lerp(PALE, 0.22))
			end
			if row.Seam ~= false then
				local edge = CFrame.fromMatrix(low + out * thick * 0.3, place.RightVector, place.UpVector)
				add(joint, "Seam", Vector3.new((lowB - lowA).Magnitude * 1.03, 0.1, thick + 0.12), edge, EDGE:Lerp(HOT, getShade(out) * 0.2))
			end
			if row.Vein and index % 2 == 1 then
				local line = place * CFrame.new(0, 0, -thick * 0.52) * CFrame.Angles(0, 0, if index % 4 == 1 then 0.12 else -0.12)
				add(joint, "Vein", Vector3.new(0.07, (top - low).Magnitude * 0.72, 0.08), line, EDGE)
			end
		end
	end

	local function burn(joint: string, place: Vector3, size: Vector3, fire: number, rate: number)
		local part = add(joint, "Core", size, CFrame.new(place), EDGE)
		bones[#bones].Clear = 1
		table.insert(fires, { Part = part :: BasePart, Size = fire, Rate = rate })
	end

	------------------------------------------------------------------
	-- The body: broad on top, with a narrow waist
	------------------------------------------------------------------
	when = 0
	add("Body", "Core", Vector3.new(11, 6, 5.8), CFrame.new(0, 1.3, 0.2), INK, true)
	add("Body", "Core", Vector3.new(6.4, 7, 4.4), CFrame.new(0, -3.4, 0.2), INK, true)
	add("Body", "Core", Vector3.new(3.4, 3, 3.2), CFrame.new(0, 4.4, 0), INK, true)
	-- The belly, plate over plate, from below to the chest.
	for row = 0, 3 do
		when = 0.06 + row * 0.05
		local y = -6.4 + row * 1.35
		local half = Vector2.new(2.7 + row * 0.52, 2.2 + row * 0.28)
		band("Body", { Top = y + 1.55, Bottom = y, High = half, Low = half + Vector2.new(0.42, 0.42), From = -96, To = 96, Count = 6, Vein = row % 2 == 1 })
		band("Body", { Top = y + 1.55, Bottom = y, High = half, Low = half + Vector2.new(0.3, 0.3), From = 108, To = 252, Count = 3, Dark = 0.35 })
	end
	-- The breastplate has a sharp keel in the middle, and two plates on each side.
	when = 0.26
	band("Body", { Top = 1.7, Bottom = -1.3, High = Vector2.new(6.1, 3.7), Low = Vector2.new(4.7, 3.3), From = -92, To = 92, Count = 6, Thick = 0.5, Vein = true })
	when = 0.32
	band("Body", { Top = 3.9, Bottom = 1.3, High = Vector2.new(5, 2.2), Low = Vector2.new(6.5, 4.1), From = -84, To = 84, Count = 6, Thick = 0.5, Vein = true })
	band("Body", { Top = 3.9, Bottom = -1.2, High = Vector2.new(5.4, 2.5), Low = Vector2.new(5, 3.3), From = 104, To = 256, Count = 5, Thick = 0.4, Vein = true })
	slab("Body", "Plate", Vector3.new(0, 3.5, -2.9), Vector3.new(0, 0.6, -4.3), Vector3.new(0, 0.4, -1), 0.8, 0.8, PALE)
	slab("Body", "Plate", Vector3.new(0, 0.6, -4.3), Vector3.new(0, -2.2, -3.5), Vector3.new(0, 0.2, -1), 0.7, 0.7, PALE)
	slab("Body", "Seam", Vector3.new(0, 3.4, -3.3), Vector3.new(0, 0.6, -4.75), Vector3.new(0, 0.4, -1), 0.13, 0.13, EDGE)
	slab("Body", "Seam", Vector3.new(0, 0.6, -4.75), Vector3.new(0, -2.3, -3.9), Vector3.new(0, 0.2, -1), 0.13, 0.13, EDGE)
	for _, side in { -1, 1 } do
		-- Lines that sweep from the keel to the arms, and thorns down its back.
		slab("Body", "Seam", Vector3.new(side * 0.3, 0.7, -4.5), Vector3.new(side * 3, 1.5, -3.7), UP, 0.12, 0.16, EDGE)
		slab("Body", "Seam", Vector3.new(side * 3, 1.5, -3.7), Vector3.new(side * 5.2, 3, -1.6), UP, 0.12, 0.16, EDGE)
	end
	for thorn = 0, 3 do
		horn("Body", Vector3.new(0, 3.2 - thorn * 1.9, 2.6), Vector3.new(0, 3.6 - thorn * 1.9, 4), Vector3.new(0, 5 - thorn * 1.8, 5 - thorn * 0.35), Vector3.zAxis, 3, 1, 0.5, false)
	end
	band("Body", { Top = 5.3, Bottom = 3.6, High = Vector2.new(2, 1.8), Low = Vector2.new(3.6, 2.6), From = -160, To = 160, Count = 8 }) -- the collar
	burn("Body", Vector3.new(0, 2, 2.4), Vector3.new(9, 3, 1), 3.2, 14)

	------------------------------------------------------------------
	-- The robe: long split panels of plates that hang from the waist
	------------------------------------------------------------------
	when = 0.02
	band("Body", { Top = -5.5, Bottom = -6.9, High = Vector2.new(3.4, 2.7), Low = Vector2.new(3.9, 3.1), From = -180, To = 180, Count = 9, Thick = 0.5 })
	for panel = 1, PANELS do
		local joint = `Panel{panel}`
		for row = 0, 4 do
			when = 0.1 + row * 0.05
			local y, wide = -row * 2.15, 2.9 + row * 0.62
			local place = CFrame.new(0, y - 1.2, -row * 0.12) * CFrame.Angles(math.rad(-7), 0, 0)
			local color = MID:Lerp(DARK, 0.15 + row * 0.17)
			for part = -1, 1 do -- three plates beside each other, a little bent
				local spot = place * CFrame.new(part * wide * 0.32, 0, math.abs(part) * 0.24) * CFrame.Angles(0, -part * 0.3, 0)
				add(joint, "Plate", Vector3.new(wide * 0.36, 2.5, 0.3), spot, if part == 0 then color:Lerp(PALE, 0.3) else color)
				add(joint, "Plate", Vector3.new(wide * 0.24, 1.6, 0.5), spot * CFrame.new(0, 0.1, 0), color:Lerp(PALE, 0.42 - math.abs(part) * 0.2))
				add(joint, "Seam", Vector3.new(wide * 0.36, 0.1, 0.42), spot * CFrame.new(0, -1.25, 0), EDGE)
			end
			if row % 2 == 0 then
				add(joint, "Vein", Vector3.new(0.07, 2, 0.56), place * CFrame.new(-wide * 0.14, 0, 0) * CFrame.Angles(0, 0, 0.2), EDGE)
				add(joint, "Vein", Vector3.new(0.07, 2, 0.56), place * CFrame.new(wide * 0.14, 0, 0) * CFrame.Angles(0, 0, -0.2), EDGE)
			end
		end
		-- It ends in torn points.
		for tip = -1, 1 do
			horn(joint, Vector3.new(tip * 1.75, -10.4, -0.4), Vector3.new(tip * 1.9, -12.4, -0.5), Vector3.new(tip * 2.3, -14.4 - (panel + tip) % 3 * 1.3, 0.8), Vector3.xAxis, 3, 1.7, 0.34, false)
		end
		burn(joint, Vector3.new(0, -10.8, 0), Vector3.new(3.6, 1, 0.4), 2.3, 8)
	end

	------------------------------------------------------------------
	-- Shoulders and arms
	------------------------------------------------------------------
	for _, side in { -1, 1 } do
		local name = if side > 0 then "Right" else "Left"
		local guard, arm, fore, hand, mid, tip = name .. "Guard", name .. "Arm", name .. "Fore", name .. "Hand", name .. "Mid", name .. "Tip"
		-- Five big plates like the roofs of a tower, each a little lower and farther out.
		for layer = 0, 4 do
			when = 0.36 + layer * 0.03
			local x, y, deep = side * (0.5 + layer * 1.25), 2.5 - layer * 1.12 - layer * layer * 0.12, 8.2 - math.abs(layer - 1) * 0.5
			local base = CFrame.new(x, y, 0) * CFrame.Angles(0, 0, -side * math.rad(12 + layer * 13))
			for part = -2, 2 do -- bent over the shoulder, from the front to the back
				local angle = math.rad(part * 19)
				local place = base * CFrame.new(0, (math.cos(angle) - 1) * deep * 0.62, math.sin(angle) * deep * 0.62) * CFrame.Angles(angle, 0, 0)
				local color = getTone(place.UpVector):Lerp(DARK, layer * 0.08)
				add(guard, "Plate", Vector3.new(4.5, 0.4, deep * 0.225), place, color)
				add(guard, "Plate", Vector3.new(2.6, 0.66, deep * 0.15), place * CFrame.new(side * 0.5, 0, 0), color:Lerp(PALE, 0.25))
				add(guard, "Seam", Vector3.new(0.12, 0.5, deep * 0.225), place * CFrame.new(side * 2.25, 0, 0), EDGE:Lerp(HOT, 0.12))
				if part % 2 ~= 0 then
					add(guard, "Vein", Vector3.new(3, 0.08, 0.08), place * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, part * 0.2, 0), EDGE)
				end
			end
		end
		-- And two fins on top that sweep back.
		when = 0.5
		horn(guard, Vector3.new(side * 0.8, 2.4, -1.6), Vector3.new(side * 3.6, 5, -1.4), Vector3.new(side * 5.4, 8.4, 3.4), Vector3.new(-side, 0.6, 0), 5, 2, 0.6, true)
		horn(guard, Vector3.new(side * 2.8, 1.2, 0.2), Vector3.new(side * 6.2, 3, 0.6), Vector3.new(side * 8.2, 5, 5), Vector3.new(-side, 0.8, 0), 4, 1.6, 0.5, true)
		burn(guard, Vector3.new(side * 2.4, 1.6, 0), Vector3.new(4, 1.4, 5), 3.4, 15)

		when = 0.4
		add(arm, "Core", Vector3.new(2.9, 7.8, 2.9), CFrame.new(0, -3.4, 0), INK, true)
		for row = 0, 2 do
			local y = -2.4 - row * 1.5
			band(arm, { Top = y, Bottom = y - 1.7, High = Vector2.new(1.7, 1.7), Low = Vector2.new(2.05, 2.05), From = side * 90 - 130, To = side * 90 + 130, Count = 5 })
		end
		when = 0.46
		add(fore, "Core", Vector3.new(3, 8, 3), CFrame.new(0, -3.2, 0), INK, true)
		-- The elbow has a round guard with a thorn.
		add(fore, "Plate", Vector3.new(2.5, 2.7, 1.4), CFrame.new(side * 0.3, 0.1, 1.5), PALE, true)
		horn(fore, Vector3.new(side * 0.3, 0.3, 1.9), Vector3.new(side * 0.5, 1, 3.4), Vector3.new(side * 0.8, 3, 4.6), Vector3.new(0, 1, -0.4), 3, 1.1, 0.5, true)
		-- A heavy forearm: two long rows, and a fin along the outside.
		band(fore, { Top = -0.9, Bottom = -3.9, High = Vector2.new(1.9, 1.9), Low = Vector2.new(2.7, 2.7), From = -180, To = 180, Count = 6, Thick = 0.42, Vein = true })
		band(fore, { Top = -3.6, Bottom = -6.7, High = Vector2.new(2.4, 2.4), Low = Vector2.new(1.9, 1.9), From = -150, To = 210, Count = 6, Thick = 0.42, Vein = true })
		for blade = 0, 2 do
			local y = -1.6 - blade * 1.7
			horn(fore, Vector3.new(side * 2.1, y - 1, 0.3), Vector3.new(side * 4, y, 0.8), Vector3.new(side * 5, y + 3, 2), Vector3.new(side, 0.4, 0), 3, 1.2, 0.34, true)
		end
		burn(fore, Vector3.new(0, -3.6, 0), Vector3.new(3.6, 5, 3.6), 2.7, 13)

		scale = 1.35
		-- The hand: a palm, a plate over the knuckles, and fingers of three pieces each.
		when = 0.54
		add(hand, "Core", Vector3.new(3, 2.5, 1.4), CFrame.new(0, -1.1, 0), DARK)
		add(hand, "Plate", Vector3.new(3.3, 2, 0.5), CFrame.new(0, -0.9, 0.85) * CFrame.Angles(math.rad(-6), 0, 0), PALE)
		add(hand, "Seam", Vector3.new(3.4, 0.12, 0.66), CFrame.new(0, -1.95, 0.95), HOT)
		for finger = 0, 3 do
			local x, long = (finger - 1.5) * 0.86, if finger == 0 or finger == 3 then 0.86 else 1
			add(hand, "Plate", Vector3.new(0.76, 0.7, 0.8), CFrame.new(x, -2.2, 0.6), MID)
			add(mid, "Plate", Vector3.new(0.7, 1.75 * long, 0.78), CFrame.new(x * 1.06, -0.8 * long, 0), MID)
			add(mid, "Seam", Vector3.new(0.76, 0.13, 0.86), CFrame.new(x * 1.06, -1.6 * long, 0), EDGE)
			add(tip, "Plate", Vector3.new(0.58, 1.3 * long, 0.62), CFrame.new(x * 1.08, -0.6 * long, 0), PALE)
			horn(tip, Vector3.new(x * 1.08, -1.1 * long, 0), Vector3.new(x * 1.08, -1.8 * long, 0), Vector3.new(x * 1.08, -2.4 * long, -0.5), Vector3.zAxis, 2, 0.5, 0.44, false)
		end
		slab(hand, "Plate", Vector3.new(-side * 1.4, -0.7, -0.3), Vector3.new(-side * 2.2, -1.8, -1.1), Vector3.zAxis, 0.85, 0.85, MID)
		slab(hand, "Plate", Vector3.new(-side * 2.2, -1.8, -1.1), Vector3.new(-side * 2, -3, -1.9), Vector3.zAxis, 0.64, 0.64, PALE)
		burn(hand, Vector3.new(0, -2.4, 0), Vector3.new(3.4, 2.6, 1.2), 2, 13)
		scale = 1
	end

	------------------------------------------------------------------
	-- The head
	------------------------------------------------------------------
	scale = 1.26 -- big, so the mask can be read from far away
	when = 0.6
	add("Head", "Core", Vector3.new(3.9, 4.6, 4.3), CFrame.new(0, 2.1, 0.1), INK, true)
	-- The helmet: two rows, a cap, and a ridge along the top.
	band("Head", { Top = 4.3, Bottom = 2.9, High = Vector2.new(2, 2.3), Low = Vector2.new(2.35, 2.7), From = -180, To = 180, Count = 9, Vein = true })
	band("Head", { Top = 5.3, Bottom = 4.1, High = Vector2.new(1, 1.2), Low = Vector2.new(2.05, 2.35), From = -180, To = 180, Count = 8, Seam = false })
	add("Head", "Plate", Vector3.new(2.5, 0.8, 2.9), CFrame.new(0, 5.2, 0), PALE, true)
	-- Three flared rows guard its neck.
	for row = 0, 2 do
		when = 0.62 + row * 0.03
		local more = row * 0.55
		band("Head", { Top = 2.7 - row * 0.95, Bottom = 1.5 - row * 0.95, High = Vector2.new(2.3 + more, 2.6 + more), Low = Vector2.new(3.1 + more, 3.5 + more), From = 62, To = 298, Count = 6 })
	end
	-- The brow comes down in a sharp V.
	when = 0.72
	for _, side in { -1, 1 } do
		slab("Head", "Plate", Vector3.new(0, 2.75, -3.35), Vector3.new(side * 2.5, 3.9, -1.7), Vector3.new(0, 1, -0.5), 1, 0.45, MID)
		slab("Head", "Plate", Vector3.new(0, 3.3, -3.2), Vector3.new(side * 2.2, 4.3, -1.7), Vector3.new(0, 1, -0.5), 0.6, 0.55, PALE)
		slab("Head", "Seam", Vector3.new(0, 2.32, -3.55), Vector3.new(side * 2.7, 3.5, -1.85), UP, 0.11, 0.2, HOT)
		-- Main horns, swept back like wings, and a smaller pair under them.
		horn("Head", Vector3.new(side * 1.8, 4, -1), Vector3.new(side * 5.4, 4.6, -1.2), Vector3.new(side * 5.2, 9, 4.6), Vector3.new(-side * 0.5, 1, 0.3), 9, 1.5, 0.75, true)
		horn("Head", Vector3.new(side * 2.2, 2.9, -0.2), Vector3.new(side * 4.9, 2.4, 0.4), Vector3.new(side * 6, 4.6, 5), Vector3.new(-side * 0.4, 1, 0.2), 6, 1.05, 0.5, true)
		-- The mask. First the dark around the eyes, then plates that all end in points.
		when = 0.78
		add("Head", "Core", Vector3.new(1.9, 0.9, 0.5), CFrame.new(side * 0.98, 1.98, -2.32) * CFrame.Angles(0, side * math.rad(-24), side * math.rad(20)), INK)
		slab("Head", "Plate", Vector3.new(side * 0.35, 1.05, -2.95), Vector3.new(side * 2.15, 1.7, -1.6), Vector3.new(0, 1, -0.3), 0.8, 0.4, MID)
		horn("Head", Vector3.new(side * 1.75, 1.6, -1.95), Vector3.new(side * 1.85, 0.1, -2.5), Vector3.new(side * 0.75, -1.5, -2.95), Vector3.new(side, 0, 0.5), 4, 1.25, 0.42, true)
		horn("Head", Vector3.new(side * 2.3, 2, -1.2), Vector3.new(side * 2.8, 0, -1.6), Vector3.new(side * 2.2, -2, -2.2), Vector3.new(side, 0, 0.6), 4, 1.1, 0.4, true)
		-- The mouth is closed: a plate with dark slits.
		slab("Head", "Plate", Vector3.new(0, 0.05, -2.95), Vector3.new(side * 1.35, 0.35, -2.2), UP, 1.15, 0.4, MID)
		for slit = 0, 1 do
			local x = side * (0.42 + slit * 0.48)
			add("Head", "Core", Vector3.new(0.15, 0.85, 0.3), CFrame.new(x, 0.15, -2.98 + slit * 0.24), INK)
		end
	end
	-- A sharp nose ridge: a bar that stands on its edge.
	local ridge = CFrame.lookAt(Vector3.new(0, 1.75, -3.2), Vector3.new(0, 0.7, -3.75))
	add("Head", "Plate", Vector3.new(0.52, 0.52, 2.3), ridge * CFrame.Angles(0, 0, math.rad(45)), PALE)
	add("Head", "Seam", Vector3.new(0.09, 0.09, 2.3), ridge * CFrame.new(0, 0.38, 0), EDGE)
	slab("Head", "Plate", Vector3.new(0, 0.68, -3.75), Vector3.new(0, 0.45, -2.8), UP, 0.35, 0.6, MID)
	horn("Head", Vector3.new(0, -0.4, -2.95), Vector3.new(0, -1.2, -3.2), Vector3.new(0, -2.2, -2.8), Vector3.zAxis, 3, 0.9, 1, false)
	-- The crest: five long feathers of light that lie over each other like the tail of a comet.
	when = 0.84
	for feather = 0, 4 do
		local z, long = -1.6 + feather * 0.75, 1 - math.abs(feather - 2) * 0.13
		horn("Head", Vector3.new(0, 5.1 - math.abs(feather - 1) * 0.12, z), Vector3.new(0, 6.2 + long * 2.6, z + 0.4), Vector3.new(0, 6 + long * 3.4 - feather * 0.6, z + 5.4 * long), Vector3.new(0, 0.5, -1), 5, 1.15, 0.32, true)
	end
	burn("Head", Vector3.new(0, 5.4, 1.4), Vector3.new(2, 1.6, 4), 2.8, 16)
	-- The eyes open last.
	when = 1
	for _, side in { -1, 1 } do
		-- Narrow, and pointed at both ends.
		local from, middle, to = Vector3.new(side * 0.42, 1.72, -2.86), Vector3.new(side * 0.95, 1.98, -2.68), Vector3.new(side * 1.72, 2.42, -2.26)
		horn("Head", middle, middle:Lerp(to, 0.5) - UP * 0.04, to, UP, 2, 0.32, 0.2, false, "Eye", HOT)
		horn("Head", middle, middle:Lerp(from, 0.5) - UP * 0.02, from, UP, 1, 0.32, 0.2, false, "Eye", HOT)
		table.insert(eyes, bones[#bones].Part)
	end
	scale = 1

	------------------------------------------------------------------
	-- The blade that it draws in the cutscene, as long as a house
	------------------------------------------------------------------
	when = 0
	slab("RightHand", "Blade", Vector3.new(0, -3.4, 3.4), Vector3.new(0, -3.4, -2.4), UP, 0.8, 0.8, DARK)
	add("RightHand", "Blade", Vector3.new(3.4, 1.7, 0.6), CFrame.new(0, -3.4, -2.6), EDGE)
	for piece = 0, 11 do -- its edge bends a little
		local from, to = piece / 12, (piece + 1) / 12
		local a, b = Vector3.new(0, -3.4 + 3.6 * from * from, -3 - 25 * from), Vector3.new(0, -3.4 + 3.6 * to * to, -3 - 25 * to)
		local wide = math.max(2.2 * (1 - from ^ 5), 0.4)
		slab("RightHand", "Blade", a, b, UP, wide, 0.34, MID:Lerp(EDGE, from))
		slab("RightHand", "Blade", a - UP * wide / 2, b - UP * wide / 2, UP, 0.3, 0.44, HOT)
	end
	return { Model = model, Bones = bones, Fires = fires, Eyes = eyes }
end

local ATTRIBUTES = { "Joint", "Kind", "Clear", "When", "Flow", "Place" }

-- Only in Edit mode: merges the plates and puts the result in ReplicatedStorage.
function PowerGuardian.bake(): (number, number)
	local guardian = sculpt()
	local result = Instance.new("Model")
	result.Name = "GuardianModel"
	local groups: { [string]: { Bone } } = {}
	local names: { string } = {}
	local singles: { Bone } = {}
	for _, bone in guardian.Bones do
		if bone.Clear >= 1 or bone.Kind == "Core" and bone.Part:FindFirstChildOfClass("SpecialMesh") then
			table.insert(singles, bone)
			continue
		end
		if bone.Part:FindFirstChildOfClass("SpecialMesh") then
			table.insert(singles, bone)
			continue
		end
		local name = `{bone.Joint} {bone.Kind} {math.floor(bone.When * 5)}`
		if not groups[name] then
			groups[name] = {}
			table.insert(names, name)
		end
		table.insert(groups[name], bone)
	end
	local failed = 0
	local function keep(part: BasePart, bone: Bone, kind: Kind)
		part.Name = bone.Joint
		part.Material = if kind == "Glow" then Enum.Material.ForceField else Enum.Material.Neon
		part.Anchored, part.CastShadow = true, false
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part:SetAttribute("Joint", bone.Joint)
		part:SetAttribute("Kind", kind)
		part:SetAttribute("Clear", if bone.Clear >= 1 then 1 else CLEAR[kind])
		part:SetAttribute("When", bone.When)
		part:SetAttribute("Flow", part.Position.Y * 0.12)
		part:SetAttribute("Place", part.CFrame)
		part.Parent = result
	end
	for _, bone in guardian.Bones do
		bone.Part.CFrame = bone.Place
	end
	for _, name in names do
		local group = groups[name]
		local rest: { Instance } = {}
		for index = 2, #group do
			table.insert(rest, group[index].Part)
		end
		local options = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false }
		local isDone, made: any = true, { group[1].Part }
		if #rest > 0 then
			isDone, made = pcall(function(): any
				return GeometryService:UnionAsync(group[1].Part, rest, options)
			end)
		end
		if isDone then
			for _, part in made do
				keep(part, group[1], group[1].Kind)
				if group[1].Kind == "Plate" then
					local glow = part:Clone()
					glow.Size *= 1.03
					if glow:IsA("PartOperation") then
						glow.UsePartColor = true
					end
					glow.Color = EDGE
					keep(glow, group[1], "Glow")
				end
			end
		else
			failed += 1
			for _, bone in group do
				keep(bone.Part, bone, bone.Kind)
			end
		end
		task.wait()
	end
	for _, bone in singles do
		keep(bone.Part, bone, bone.Kind)
	end
	for _, fire in guardian.Fires do
		fire.Part:SetAttribute("Fire", Vector2.new(fire.Size, fire.Rate))
	end
	local old = ReplicatedStorage:FindFirstChild("GuardianModel")
	if old then
		old:Destroy()
	end
	result.Parent = ReplicatedStorage
	return #result:GetChildren(), failed
end

function PowerGuardian.build(): Guardian
	local made = ReplicatedStorage:FindFirstChild("GuardianModel")
	if not made then
		return sculpt()
	end
	local model = made:Clone()
	model.Name = "Guardian"
	local bones: { Bone } = {}
	local fires: { Fire } = {}
	local eyes: { BasePart } = {}
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local bone = { Part = part, Size = part.Size } :: any
		for _, name in ATTRIBUTES do
			bone[name] = part:GetAttribute(name)
		end
		table.insert(bones, bone)
		local fire = part:GetAttribute("Fire")
		if typeof(fire) == "Vector2" then
			table.insert(fires, { Part = part, Size = fire.X, Rate = fire.Y })
		end
		if bone.Kind == "Eye" then
			table.insert(eyes, part)
		end
	end
	return { Model = model :: Model, Bones = bones, Fires = fires, Eyes = eyes }
end

local function mix(from: number, to: number, share: number): number
	return from + (to - from) * share
end

local function mixArm(from: Arm, to: Arm, share: number): Arm
	return {
		Turn = mix(from.Turn, to.Turn, share), Lift = mix(from.Lift, to.Lift, share), Out = mix(from.Out, to.Out, share),
		Bend = mix(from.Bend, to.Bend, share), Curl = mix(from.Curl, to.Curl, share),
	}
end

local function mixStance(from: Stance, to: Stance, share: number): Stance
	return {
		Turn = mix(from.Turn, to.Turn, share), Tip = mix(from.Tip, to.Tip, share), Roll = mix(from.Roll, to.Roll, share),
		Ahead = mix(from.Ahead, to.Ahead, share), Up = mix(from.Up, to.Up, share),
		Lead = mixArm(from.Lead, to.Lead, share), Other = mixArm(from.Other, to.Other, share),
	}
end

local function mirror(stance: Stance): Stance
	return {
		Turn = -stance.Turn, Tip = stance.Tip, Roll = -stance.Roll, Ahead = stance.Ahead, Up = stance.Up,
		Lead = stance.Other, Other = stance.Lead,
	}
end

-- Where every joint is. Its whole body goes into every hit, and what hangs loose follows a little later.
function PowerGuardian.getJoints(pose: Pose, isLeft: boolean): { [string]: CFrame }
	local big, now, lean, strike = pose.Big, pose.Now, pose.Lean, pose.Strike
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x * big, y * big, z * big)
	end
	local both = STRIKES[strike.Kind]
	local target = mixStance(both.Wind, both.Hit, strike.Hit)
	if isLeft then
		target = mirror(target)
	end
	local stance = mixStance(READY, target, strike.Wind * strike.Weight)
	local calm = 1 - strike.Wind * strike.Weight
	-- At the end of the wind-up it shakes with strength.
	local tense = strike.Wind ^ 6 * (1 - math.min(strike.Hit * 4, 1)) * strike.Weight
	local shake = math.rad(0.7) * tense * math.sin(now * 58)
	local breath = math.sin(now * 2)

	local function getHome(share: number): CFrame
		return pose.Home
			* at(math.sin(now * 1.3) * 0.35 * calm, stance.Up + 0.3 * breath * calm, -stance.Ahead)
			* CFrame.Angles(0, math.rad(stance.Turn) * share + shake, 0)
			* CFrame.Angles(math.rad(stance.Tip + 2.4 * breath * calm) * share, 0, math.rad(stance.Roll) * share + shake)
	end
	local home = getHome(1)
	local hips = getHome(0.36) -- the hips turn less than the chest, so its body twists
	local joints: { [string]: CFrame } = { Body = home }
	-- Its eyes stay on what is ahead, however far the chest turns.
	joints.Head = home * at(0, 4.7, -0.5) * CFrame.Angles(0, math.rad(-0.72 * stance.Turn) + pose.Look, 0)
		* CFrame.Angles(math.rad(-0.62 * stance.Tip - 7 + 2.5 * math.sin(now * 2 - 0.7)) + lean.X * 0.26, 0, math.rad(-0.5 * stance.Roll))
	for panel = 1, PANELS do
		local angle = (panel - 1) / PANELS * 2 * math.pi + math.pi / PANELS -- the split is in the front
		local out = Vector3.new(math.sin(angle), 0, -math.cos(angle))
		local wave = math.sin(now * 2.2 + panel * 1.7)
		-- The robe streams behind while it flies, and is thrown out by a swing.
		local thrown = math.sin(math.min(strike.Hit, 1) * math.pi * 0.8) * strike.Weight
		local lift = math.rad(19 + 4 * wave + 26 * thrown) + lean.X * 0.5 * out.Z + lean.Z * 0.4 * -out.X
		local spin = math.rad(stance.Turn) * -0.3
		joints[`Panel{panel}`] = hips * CFrame.Angles(lean.X * -0.42, 0, lean.Z * 0.3) * at(0, -6.1, 0) * CFrame.Angles(0, spin - angle, 0) * at(0, 0, -3.1) * CFrame.Angles(lift, 0, math.rad(2.5) * math.sin(now * 1.7 + panel) + spin * 0.5)
	end
	for _, side in { -1, 1 } do
		local name = if side > 0 then "Right" else "Left"
		local arm = if side > 0 then stance.Lead else stance.Other
		local heave = math.sin(now * 2 - 0.4) * calm -- its shoulders rise and fall
		-- The shoulder goes along with a high or far arm.
		local high = math.clamp((arm.Lift - 60) / 130, 0, 1)
		local shoulder = home * at(side * (7.4 - 0.9 * high), 2.7 + 0.2 * heave + 1.1 * high, -1.4 * math.clamp(arm.Turn / 60, -1, 1))
		local upper = shoulder * CFrame.Angles(0, side * math.rad(arm.Turn), 0) * CFrame.Angles(math.rad(arm.Lift + 3 * heave), 0, side * math.rad(arm.Out)) * CFrame.Angles(shake * 2, 0, 0)
		joints[name .. "Guard"] = shoulder * CFrame.Angles(0, side * math.rad(arm.Turn * 0.3), 0) * CFrame.Angles(math.rad(arm.Lift * 0.16), 0, side * math.rad(4 + 26 * high + 4 * heave))
		joints[name .. "Arm"] = upper
		local fore = upper * at(0, -6.6, 0) * CFrame.Angles(math.rad(arm.Bend), 0, side * math.rad(-8))
		joints[name .. "Fore"] = fore
		local hand = fore * at(0, -6.8, 0) * CFrame.Angles(math.rad(8 - arm.Curl * 0.3), 0, side * math.rad(5))
		joints[name .. "Hand"] = hand
		local curl = arm.Curl + 5 * math.sin(now * 2.6 + side) * calm -- its claws never rest
		local mid = hand * at(0, -3.2, 0) * CFrame.Angles(math.rad(curl), 0, 0)
		joints[name .. "Mid"] = mid
		joints[name .. "Tip"] = mid * at(0, -2.2, 0) * CFrame.Angles(math.rad(curl * 1.1), 0, 0)
	end
	return joints
end

return PowerGuardian
