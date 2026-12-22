--!strict
-- The designs for island decorations, built from studded blocks. Each one is drawn around the
-- point where it stands, with its front facing -Z, and varies a little every time.
-- Decorations/init decides where they go.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)

-- Kinds of block: Solid can be walked into, Flat casts no shadow, Glow is lit up, Ball is round.
export type Tool = {
	Put: (size: Vector3, at: Vector3 | CFrame, color: Color3, kind: string?) -> Part,
	Random: Random,
}
export type Design = (Tool) -> ()

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PI = math.pi

local BARK = RGB(120, 80, 55)
local WOOD = RGB(170, 115, 70)
local STONE = RGB(150, 155, 170)
local SNOW = RGB(245, 250, 255)
local GOLD = RGB(255, 200, 60)
local RED = RGB(215, 60, 55)
local LEAF = RGB(85, 180, 80)
local DARK = RGB(55, 50, 65)
local WARM = RGB(255, 190, 90)

local Props = {}

-- solidParts = false makes everything walk-through, for scenery out of reach.
function Props.tool(parent: Instance, base: CFrame, scale: number, random: Random, solidParts: boolean): Tool
	local function put(size: Vector3, at: Vector3 | CFrame, color: Color3, kind: string?): Part
		local offset = if typeof(at) == "CFrame" then at else CFrame.new(at)
		local part = Instance.new("Part")
		part.Name = "Decoration"
		part.Anchored = true
		part.Size = size * scale
		part.CFrame = base * (offset.Rotation + offset.Position * scale)
		part.Color = color
		part.CanTouch = false
		part.CanCollide = solidParts and kind == "Solid"
		part.CanQuery = part.CanCollide
		part.CastShadow = kind ~= "Flat" and kind ~= "Glow"
		Studs.apply(part)
		if kind == "Glow" then
			part.Material = Enum.Material.Neon
		elseif kind == "Ball" then
			part.Shape = Enum.PartType.Ball
		end
		part.Parent = parent
		return part
	end
	return { Put = put, Random = random }
end

local function addLight(part: Part, range: number)
	local light = Instance.new("PointLight")
	light.Color = part.Color
	light.Range = range
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = part
end

local function addSparkles(part: Part, color: Color3, rate: number, fall: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.45, 0.2)
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Lifetime = NumberRange.new(4, 6)
	emitter.Speed = NumberRange.new(0.3, 1)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = V(0.4, fall, 0)
	emitter.Rate = rate
	emitter.Parent = part
end

local function vary(t: Tool, color: Color3): Color3
	local amount = t.Random:NextNumber(-0.1, 0.12)
	return color:Lerp(if amount > 0 then WHITE else BLACK, math.abs(amount))
end

local function around(t: Tool, count: number, draw: (turn: CFrame, index: number) -> ())
	local start = t.Random:NextNumber(0, 2 * PI)
	for index = 1, count do
		draw(A(0, start + index / count * 2 * PI, 0), index)
	end
end

local function spin(t: Tool): CFrame
	return A(0, t.Random:NextNumber(0, 2 * PI), 0)
end

-- Trees ---------------------------------------------------------------------------------

-- A wide tree with a layered crown. leaves goes from the darkest, lowest colour to the lightest.
local function leafTree(leaves: { Color3 }, bark: Color3, petals: Color3?): Design
	return function(t)
		local height = t.Random:NextNumber(7.5, 10.5)
		local lean = t.Random:NextNumber(-0.1, 0.1)
		t.Put(V(2.4, height * 0.6, 2.4), V(0, height * 0.3, 0), bark, "Solid")
		t.Put(V(1.8, height * 0.55, 1.8), C(-lean * 4, height * 0.8, 0) * A(0, 0.4, lean), vary(t, bark), "Solid")
		around(t, 4, function(turn)
			t.Put(V(1.1, 1, 2.2), turn * C(0, 0.35, 1.5) * A(0.35, 0, 0), vary(t, bark))
		end)
		around(t, 3, function(turn)
			t.Put(V(0.8, 0.8, 4), turn * C(0, height * 0.82, 1.7) * A(-0.7, 0, 0), bark)
		end)

		around(t, 6, function(turn, index)
			local lift = if index % 2 == 0 then 1.2 else -0.4
			local size = V(t.Random:NextNumber(4, 5.4), t.Random:NextNumber(2.6, 3.4), t.Random:NextNumber(4, 5.4))
			t.Put(size, turn * C(0, height + lift, 4) * spin(t), vary(t, leaves[if index % 2 == 0 then 2 else 1]))
		end)
		t.Put(V(7.5, 3.4, 7.5), C(0, height + 1.4, 0) * spin(t), leaves[1])
		local crown = t.Put(V(6, 3, 6), C(0.4, height + 3.8, 0) * spin(t), leaves[2])
		t.Put(V(4, 2.2, 4), C(-0.3, height + 5.8, 0.3) * spin(t), leaves[3])
		t.Put(V(2, 1.2, 2), C(0.2, height + 7.2, 0) * spin(t), leaves[3])

		if petals then
			addSparkles(crown, petals, 3, -1.2)
		end
		for _ = 1, 5 do
			local spot = spin(t) * C(0, 0.08, t.Random:NextNumber(2, 6))
			t.Put(V(0.9, 0.15, 0.9), spot * spin(t), vary(t, leaves[2]), "Flat")
		end
	end
end

local function pine(leaves: Color3, snow: Color3?): Design
	return function(t)
		local tiers = t.Random:NextInteger(4, 6)
		t.Put(V(1.8, 4, 1.8), V(0, 2, 0), BARK, "Solid")
		around(t, 4, function(turn)
			t.Put(V(0.8, 0.8, 1.6), turn * C(0, 0.3, 1.1) * A(0.35, 0, 0), BARK)
		end)
		local y = 3.6
		for tier = 1, tiers do
			local width = 2 + (tiers - tier + 1) * 1.55
			local turn = A(0, tier * PI / 4, 0)
			t.Put(V(width, 1.6, width), C(0, y, 0) * turn, vary(t, leaves))
			t.Put(V(width * 0.72, 1, width * 0.72), C(0, y + 1.2, 0) * turn, vary(t, leaves))
			if snow then
				t.Put(V(width * 0.8, 0.35, width * 0.8), C(0, y + 0.85, 0) * turn, snow, "Flat")
			end
			y += 2.3
		end
		t.Put(V(1.1, 1.8, 1.1), V(0, y - 0.2, 0), snow or leaves)
	end
end

local function palm(t: Tool)
	local bend = t.Random:NextNumber(0.05, 0.1)
	local place = C(0, 0, 0)
	for index = 1, 8 do
		local width = 1.9 - index * 0.1
		place *= A(bend, 0, 0) * C(0, 1.4, 0)
		t.Put(V(width, 1.45, width), place, if index % 2 == 0 then WOOD else BARK, "Solid")
	end
	local top = C((place * C(0, 0.8, 0)).Position)
	t.Put(V(1.6, 0.9, 1.6), top, LEAF)
	around(t, 8, function(turn, index)
		local green = vary(t, if index % 2 == 0 then RGB(70, 175, 85) else RGB(110, 205, 95))
		local arm = top * turn
		t.Put(V(1.5, 0.3, 3.2), arm * C(0, 0.6, 1.9) * A(-0.2, 0, 0), green)
		t.Put(V(1.3, 0.3, 2.8), arm * C(0, 0.4, 4.6) * A(0.4, 0, 0), green)
		t.Put(V(0.8, 0.3, 2), arm * C(0, -0.8, 6.5) * A(0.9, 0, 0), green)
	end)
	around(t, 3, function(turn)
		t.Put(V(1, 1, 1), top * turn * C(0, -0.5, 0.95), RGB(110, 70, 45), "Ball")
	end)
end

local function bamboo(t: Tool)
	around(t, 6, function(turn, index)
		local height = t.Random:NextNumber(10, 16)
		local stalk = turn * C(0, 0, if index == 1 then 0.2 else t.Random:NextNumber(1.2, 2.6)) * A(t.Random:NextNumber(0.02, 0.09), 0, 0)
		local green = vary(t, RGB(125, 190, 75))
		t.Put(V(0.8, height, 0.8), stalk * C(0, height / 2, 0), green, "Solid")
		for joint = 1, 4 do
			t.Put(V(1, 0.25, 1), stalk * C(0, height * joint / 5, 0), RGB(85, 145, 55), "Flat")
		end
		for leaf = 1, 3 do
			local high = height * (0.55 + leaf * 0.15)
			t.Put(V(0.9, 0.2, 2.8), stalk * C(0, high, 0) * spin(t) * C(0, 0.2, 1.5) * A(0.3, 0, 0), vary(t, LEAF), "Flat")
		end
	end)
	t.Put(V(4.5, 0.5, 4.5), C(0, 0.2, 0) * spin(t), RGB(80, 140, 65), "Flat")
end

local function giantMushroom(t: Tool)
	local cap = ({ RGB(235, 70, 120), RGB(80, 150, 255), RGB(175, 90, 240) })[t.Random:NextInteger(1, 3)]
	local height = t.Random:NextNumber(5, 10)
	local stem = RGB(245, 235, 220)
	t.Put(V(2.6, 1.2, 2.6), V(0, 0.6, 0), vary(t, stem), "Solid")
	t.Put(V(1.8, height, 1.8), V(0, height / 2, 0), stem, "Solid")
	local gills = t.Put(V(5.6, 0.5, 5.6), V(0, height, 0), RGB(255, 230, 190), "Glow")
	addLight(gills, 12)
	t.Put(V(8, 1.4, 8), V(0, height + 0.9, 0), cap)
	t.Put(V(8, 1.4, 8), C(0, height + 0.9, 0) * A(0, PI / 4, 0), cap)
	t.Put(V(6.4, 1.3, 6.4), V(0, height + 2.2, 0), cap:Lerp(WHITE, 0.08))
	t.Put(V(4, 1, 4), V(0, height + 3.3, 0), cap:Lerp(WHITE, 0.16))
	around(t, 5, function(turn, index)
		local far = index % 2 == 0
		t.Put(V(1.3, 0.4, 1.3), turn * C(0, height + (if far then 1.6 else 2.85), if far then 3.5 else 2.4), WHITE, "Flat")
	end)
	t.Put(V(1.4, 0.4, 1.4), V(0.2, height + 3.9, 0), WHITE, "Flat")
end

local function cactus(t: Tool)
	local height = t.Random:NextNumber(7, 11)
	local green = vary(t, RGB(75, 160, 95))
	t.Put(V(2.2, height, 2.2), V(0, height / 2, 0), green, "Solid")
	t.Put(V(1.5, 0.6, 1.5), V(0, height + 0.3, 0), green:Lerp(WHITE, 0.15))
	for side = -1, 1, 2 do
		local y = height * t.Random:NextNumber(0.35, 0.65)
		local arm = t.Random:NextNumber(2, 4)
		t.Put(V(2.2, 1.5, 1.5), V(side * 2, y, 0), green)
		t.Put(V(1.5, arm, 1.5), V(side * 3, y + arm / 2 + 0.2, 0), green)
		t.Put(V(0.9, 0.5, 0.9), V(side * 3, y + arm + 0.4, 0), RGB(255, 110, 160), "Flat")
	end
	for index = 1, 6 do
		local face = A(0, index * PI / 2, 0)
		t.Put(V(0.25, 0.7, 0.25), face * C(0.4, height * index / 7, 1.15), RGB(250, 240, 200), "Flat")
	end
	t.Put(V(1, 0.7, 1), C(0, height + 0.9, 0) * A(0, PI / 4, 0), RGB(255, 110, 160), "Flat")
end

-- Landmarks -----------------------------------------------------------------------------
-- Each belongs to one theme, so no two islands ever share one. About 11 studs wide at most.

local function pagoda(t: Tool)
	t.Put(V(10, 1, 10), V(0, 0.5, 0), STONE, "Solid")
	t.Put(V(4, 0.5, 1.5), V(0, 0.25, -5.6), STONE, "Solid")
	local y = 1
	for tier = 1, 3 do
		local width = 8.5 - tier * 1.6
		t.Put(V(width, 3.4, width), V(0, y + 1.7, 0), RGB(250, 240, 220), "Solid")
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				t.Put(V(0.7, 3.4, 0.7), V(x * width / 2, y + 1.7, z * width / 2), RED)
				t.Put(V(1.6, 0.6, 1.6), C(x * (width / 2 + 1.4), y + 4.2, z * (width / 2 + 1.4)) * A(0, PI / 4, 0), GOLD, "Flat")
			end
		end
		t.Put(V(1.5, 1.7, 0.3), V(0, y + 1.6, -width / 2 - 0.1), WARM, "Glow")
		t.Put(V(width + 3, 0.8, width + 3), V(0, y + 3.7, 0), RGB(55, 95, 130))
		t.Put(V(width + 1, 0.8, width + 1), V(0, y + 4.4, 0), RGB(70, 115, 150))
		y += 4.6
	end
	t.Put(V(0.6, 3, 0.6), V(0, y + 1.2, 0), GOLD)
	t.Put(V(1.3, 0.4, 1.3), V(0, y + 1, 0), GOLD)
	t.Put(V(1, 0.4, 1), V(0, y + 1.8, 0), GOLD)
end

local function pond(t: Tool)
	t.Put(V(9, 0.4, 7), V(0, 0.2, 0), RGB(70, 165, 235), "Solid")
	t.Put(V(6.5, 0.44, 9), V(0, 0.2, 0), RGB(80, 175, 240), "Solid")
	around(t, 14, function(turn)
		local size = t.Random:NextNumber(1.2, 2.1)
		local place = turn * C(0, 0.4, 5)
		t.Put(V(size, size * 0.8, size), place * spin(t), vary(t, STONE), "Solid")
	end)
	for step = -3, 3 do -- an arched bridge
		local lift = 1.7 - step * step * 0.14
		t.Put(V(2.4, 0.4, 1.7), C(0, lift, step * 1.6) * A(step * 0.16, 0, 0), RED, "Solid")
	end
	for _, side in { -1.1, 1.1 } do
		for _, z in { -3.6, 0, 3.6 } do
			t.Put(V(0.3, 1.6, 0.3), V(side, (if z == 0 then 2.4 else 1.7), z), RGB(170, 40, 45))
		end
	end
	for _, side in { -3, 3 } do
		t.Put(V(1.5, 0.15, 1.5), C(side, 0.5, 1.5) * spin(t), RGB(80, 170, 80), "Flat")
		t.Put(V(0.7, 0.5, 0.7), V(side, 0.8, 1.5), RGB(255, 160, 200), "Flat")
		local fish = C(side * 0.9, 0.42, -1.6) * spin(t)
		t.Put(V(0.6, 0.2, 1.5), fish, RGB(255, 130, 50), "Flat")
		t.Put(V(0.9, 0.2, 0.4), fish * C(0, 0, 0.9), WHITE, "Flat")
	end
end

local function swordShrine(t: Tool)
	for step = 1, 3 do
		local width = 10.5 - step * 2.4
		t.Put(V(width, 0.9, width), V(0, step * 0.9 - 0.45, 0), vary(t, STONE), "Solid")
	end
	t.Put(V(2.6, 1.6, 2.6), C(0, 3.2, 0) * A(0.1, 0.5, 0.05), RGB(115, 120, 140), "Solid")
	local sword = C(0, 3.6, 0) * A(0.08, 0.3, 0.1)
	local blade = t.Put(V(1, 5.5, 0.35), sword * C(0, 2.4, 0), RGB(150, 230, 255), "Glow")
	addLight(blade, 14)
	addSparkles(blade, RGB(190, 240, 255), 4, 0.6)
	t.Put(V(3, 0.6, 0.8), sword * C(0, 5.3, 0), GOLD)
	t.Put(V(0.6, 2, 0.6), sword * C(0, 6.5, 0), RGB(130, 40, 60))
	t.Put(V(1, 0.7, 1), sword * C(0, 7.7, 0), GOLD)
	for _, x in { -4, 4 } do
		for _, z in { -4, 4 } do
			t.Put(V(1, 3.4, 1), V(x, 1.7, z), DARK, "Solid")
			t.Put(V(1.4, 0.4, 1.4), V(x, 3.6, z), RED)
			t.Put(V(0.7, 0.8, 0.7), V(x, 4.2, z), WARM, "Glow")
		end
	end
end

local function trainingYard(t: Tool)
	t.Put(V(10, 0.3, 9), V(0, 0.15, 0), RGB(215, 190, 130), "Solid")
	for _, x in { -2.8, 2.8 } do
		local dummy = C(x, 0.3, 1.5) * A(0, t.Random:NextNumber(-0.4, 0.4), 0)
		t.Put(V(2.4, 0.5, 2.4), dummy * C(0, 0.25, 0), BARK)
		t.Put(V(0.8, 3, 0.8), dummy * C(0, 1.8, 0), WOOD, "Solid")
		t.Put(V(2, 2.2, 1.5), dummy * C(0, 3.6, 0), RGB(225, 185, 110), "Solid")
		t.Put(V(5, 0.7, 0.7), dummy * C(0, 4.1, 0), WOOD)
		t.Put(V(1.4, 1.4, 1.4), dummy * C(0, 5.4, 0), RGB(235, 200, 130))
		t.Put(V(1.5, 0.4, 1.5), dummy * C(0, 5.7, 0), RED)
		t.Put(V(2.1, 0.4, 1.6), dummy * C(0, 2.8, 0), RED)
	end
	-- A rack of practice swords at the back.
	for _, x in { -2.5, 2.5 } do
		t.Put(V(0.6, 3.4, 0.6), V(x, 1.9, 4), BARK, "Solid")
	end
	t.Put(V(5.6, 0.5, 0.5), V(0, 3.2, 4), WOOD)
	for index = -2, 2 do
		t.Put(V(0.35, 3.4, 0.35), C(index * 0.9, 1.9, 3.7) * A(-0.12, 0, 0), RGB(230, 190, 130))
		t.Put(V(0.8, 0.25, 0.6), C(index * 0.9, 2.9, 3.6), DARK, "Flat")
	end
end

local function pumpkins(t: Tool)
	local function pumpkin(at: CFrame, size: number)
		for index = 1, 3 do
			t.Put(V(3.4, 2.6, 1.7) * size, at * C(0, 1.3 * size, 0) * A(0, index * PI / 3, 0), vary(t, RGB(240, 130, 40)), "Solid")
		end
		t.Put(V(0.6, 1, 0.6) * size, at * C(0, 3 * size, 0) * A(0.2, 0, 0.2), RGB(90, 120, 55))
		t.Put(V(1.6, 0.2, 1) * size, at * C(0.8 * size, 2.75 * size, 0), LEAF, "Flat")
	end
	pumpkin(C(0, 0, 1) * spin(t), 1.7)
	pumpkin(C(-3.6, 0, -2) * spin(t), 1)
	pumpkin(C(3.4, 0, -2.4) * spin(t), 0.8)
	-- A lit face on the biggest one, looking at the path.
	for _, x in { -0.9, 0.9 } do
		t.Put(V(0.9, 0.9, 0.4), C(x, 2.7, -1.85) * A(0, 0, PI / 4), WARM, "Glow")
	end
	local mouth = t.Put(V(2.6, 0.6, 0.4), V(0, 1.4, -1.85), WARM, "Glow")
	addLight(mouth, 10)
	t.Put(V(3, 2, 2), C(4, 1, 2.6) * A(0, 0.4, 0), RGB(225, 190, 90), "Solid")
	t.Put(V(3.1, 0.3, 2.1), C(4, 1.2, 2.6) * A(0, 0.4, 0), RGB(170, 120, 60), "Flat")
end

local function campfire(t: Tool)
	around(t, 9, function(turn)
		t.Put(V(1.1, 0.9, 1.1), turn * C(0, 0.35, 2.1) * spin(t), vary(t, STONE), "Solid")
	end)
	around(t, 4, function(turn)
		t.Put(V(0.7, 3, 0.7), turn * C(0, 1, 0.7) * A(-0.6, 0, 0), BARK)
	end)
	local flame = t.Put(V(1.5, 1.6, 1.5), C(0, 1.4, 0) * spin(t), RGB(255, 120, 40), "Glow")
	t.Put(V(1, 1.5, 1), C(0, 2.4, 0) * spin(t), RGB(255, 180, 60), "Glow")
	t.Put(V(0.5, 1, 0.5), C(0, 3.4, 0) * spin(t), RGB(255, 235, 130), "Glow")
	addLight(flame, 18)
	addSparkles(flame, RGB(255, 170, 70), 6, 1.5)
	around(t, 3, function(turn)
		local seat = turn * C(0, 0, 4.4)
		t.Put(V(4, 1.2, 1.3), seat * C(0, 0.8, 0), WOOD, "Solid")
		for _, x in { -1.3, 1.3 } do
			t.Put(V(0.7, 0.5, 1.5), seat * C(x, 0.25, 0), BARK)
		end
	end)
end

local function snowman(t: Tool)
	t.Put(V(4.4, 3.4, 4.4), V(0, 1.7, 0), SNOW, "Solid")
	t.Put(V(5, 2, 3.6), V(0, 1.6, 0), SNOW)
	t.Put(V(3.4, 2.7, 3.4), V(0, 4.6, 0), SNOW, "Solid")
	t.Put(V(2.5, 2.3, 2.5), V(0, 7, 0), SNOW, "Solid")
	t.Put(V(2.9, 0.6, 2.9), V(0, 5.9, 0), RED)
	t.Put(V(0.8, 2, 0.4), C(0.9, 4.9, -1.7) * A(0, 0, 0.15), RED)
	t.Put(V(0.5, 0.5, 1.4), V(0, 6.9, -1.8), RGB(255, 140, 40))
	for _, x in { -0.6, 0.6 } do
		t.Put(V(0.4, 0.5, 0.2), V(x, 7.5, -1.25), DARK, "Flat")
	end
	for index = 0, 2 do
		t.Put(V(0.5, 0.5, 0.2), V(0, 3.7 + index * 0.8, -1.75), DARK, "Flat")
	end
	t.Put(V(3.4, 0.4, 3.4), V(0, 8.3, 0), DARK)
	t.Put(V(2.2, 1.8, 2.2), V(0, 9.3, 0), DARK)
	t.Put(V(2.3, 0.4, 2.3), V(0, 8.8, 0), RED)
	for _, side in { -1, 1 } do
		t.Put(V(3, 0.35, 0.35), C(side * 2.9, 5.2, 0) * A(0, 0, side * 0.45), BARK)
		t.Put(V(1, 0.3, 0.3), C(side * 4, 5.9, 0) * A(0, 0, side * 1.2), BARK)
	end
	t.Put(V(9, 0.4, 8), V(0, 0.1, 0), SNOW, "Flat")
end

local function igloo(t: Tool)
	local ice = RGB(205, 235, 255)
	local widths = { 10, 9.4, 8, 5.6 }
	for layer, width in widths do
		for turn = 0, 1 do
			local size = V(width, 1.5, width * 0.62)
			t.Put(size, C(0, layer * 1.4 - 0.7, 1) * A(0, turn * PI / 2, 0), vary(t, ice), "Solid")
		end
		t.Put(V(width * 0.8, 1.5, width * 0.8), V(0, layer * 1.4 - 0.7, 1), SNOW, "Solid")
	end
	t.Put(V(3, 1, 3), V(0, 5.9, 1), SNOW)
	t.Put(V(4, 3.4, 3), V(0, 1.7, -4), ice, "Solid")
	t.Put(V(3, 0.8, 3), V(0, 3.7, -4), SNOW)
	t.Put(V(2.4, 2.6, 0.3), V(0, 1.3, -5.45), RGB(45, 60, 100), "Flat")
	local lamp = t.Put(V(0.8, 0.8, 0.8), V(2.8, 2.6, -5), WARM, "Glow")
	t.Put(V(0.3, 2.2, 0.3), V(2.8, 1.1, -5), BARK)
	addLight(lamp, 10)
end

local function parasol(t: Tool)
	local stripe = ({ RGB(255, 90, 95), RGB(60, 170, 255), RGB(255, 170, 50) })[t.Random:NextInteger(1, 3)]
	local pole = A(0.12, 0, 0.08)
	t.Put(V(0.4, 8, 0.4), pole * C(0, 4, 0), WHITE, "Solid")
	for layer = 1, 4 do
		local width = 9.5 - layer * 1.9
		t.Put(V(width, 0.5, width), pole * C(0, 7.2 + layer * 0.45, 0) * A(0, layer * PI / 4, 0), if layer % 2 == 0 then WHITE else stripe)
	end
	t.Put(V(0.6, 0.8, 0.6), pole * C(0, 9.6, 0), stripe)
	for _, x in { -2.6, 2.6 } do
		t.Put(V(2.4, 0.6, 5), C(x, 0.6, 0) * A(0, x * 0.03, 0), WHITE, "Solid")
		t.Put(V(2.4, 0.5, 2.6), C(x, 1.5, 2.9) * A(-0.8, 0, 0), WHITE)
		t.Put(V(1.6, 0.2, 5), C(x, 0.95, 0) * A(0, x * 0.03, 0), stripe, "Flat")
	end
	local ball = t.Put(V(1.8, 1.8, 1.8), V(0.4, 0.9, -3.6), stripe, "Ball")
	ball.CanCollide = false
	t.Put(V(1.2, 1, 1.2), V(0, 0.5, 1.2), RGB(80, 200, 215))
	t.Put(V(1.3, 0.3, 1.3), V(0, 1.1, 1.2), WHITE)
end

local function sandcastle(t: Tool)
	local sand = RGB(250, 215, 130)
	local wall = RGB(235, 195, 110)
	t.Put(V(9, 0.8, 9), V(0, 0.4, 0), sand, "Solid")
	t.Put(V(4, 4.6, 4), V(0, 3, 0.6), wall, "Solid")
	t.Put(V(4.6, 0.6, 4.6), V(0, 5.5, 0.6), sand)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local tower = C(x * 3.3, 0, z * 3.3)
			t.Put(V(2.2, 3.6, 2.2), tower * C(0, 2.4, 0), sand, "Solid")
			t.Put(V(2.6, 0.6, 2.6), tower * C(0, 4.4, 0), wall)
			t.Put(V(1.4, 1.2, 1.4), tower * C(0, 5.2, 0), sand)
			t.Put(V(0.8, 0.7, 0.8), V(x * 1.7, 6.1, 0.6 + z * 1.7), wall)
		end
		t.Put(V(0.8, 2.2, 5), V(x * 3.3, 1.8, 0), wall, "Solid")
	end
	t.Put(V(5, 2.2, 0.8), V(0, 1.8, 3.3), wall, "Solid")
	t.Put(V(1.6, 2.2, 0.3), V(0, 1.9, -1.5), RGB(130, 90, 60), "Flat")
	t.Put(V(0.25, 3, 0.25), V(0, 7.2, 0.6), WOOD)
	t.Put(V(1.6, 1, 0.2), V(0.9, 8.1, 0.6), RED)
	t.Put(V(1.4, 0.2, 1.4), C(2, 0.9, -3.8) * spin(t), RGB(255, 150, 130), "Flat")
end

local function crystals(t: Tool)
	local color = ({ RGB(120, 230, 255), RGB(255, 130, 230), RGB(150, 255, 170) })[t.Random:NextInteger(1, 3)]
	around(t, 6, function(turn)
		t.Put(V(2.6, 1.4, 2.6), turn * C(0, 0.5, 2.6) * spin(t), RGB(95, 80, 130), "Solid")
	end)
	around(t, 6, function(turn, index)
		local height = if index % 2 == 0 then 5.5 else 3.5
		local spike = turn * C(0, height / 2, 2) * A(0.35, 0, 0)
		t.Put(V(1.3, height, 1.3), spike, color:Lerp(WHITE, 0.15), "Glow")
		t.Put(V(0.8, 1, 0.8), spike * C(0, height / 2 + 0.3, 0) * A(0, PI / 4, 0), color, "Glow")
	end)
	local heart = t.Put(V(2.2, 9, 2.2), C(0, 4.5, 0) * A(0.06, 0.4, 0.05), color, "Glow")
	t.Put(V(1.4, 1.6, 1.4), C(0.4, 9.5, 0.3) * A(0, 0.9, 0), color:Lerp(WHITE, 0.3), "Glow")
	addLight(heart, 20)
	addSparkles(heart, color, 5, 0.8)
end

local function portal(t: Tool)
	local stone = RGB(85, 75, 120)
	t.Put(V(10, 0.8, 5), V(0, 0.4, 0), stone, "Solid")
	t.Put(V(7, 0.8, 7), V(0, 0.35, 0), vary(t, stone), "Solid")
	for index = 1, 12 do
		local turn = C(0, 5.4, 0) * A(0, 0, index * PI / 6)
		t.Put(V(2.5, 1.4, 1.8), turn * C(0, 4, 0), vary(t, stone))
		if index % 3 == 0 then
			t.Put(V(0.8, 0.8, 2), turn * C(0, 4, 0) * A(0, 0, PI / 4), RGB(255, 210, 110), "Glow")
		end
	end
	local swirl = t.Put(V(5.4, 5.4, 0.3), V(0, 5.4, 0), RGB(150, 90, 255), "Glow")
	t.Put(V(5.4, 5.4, 0.4), C(0, 5.4, 0) * A(0, 0, PI / 4), RGB(180, 120, 255), "Glow")
	t.Put(V(3, 3, 0.6), C(0, 5.4, 0) * A(0, 0, 0.4), RGB(220, 190, 255), "Glow")
	addLight(swirl, 18)
	addSparkles(swirl, RGB(210, 170, 255), 6, 0.5)
end

local function well(t: Tool)
	around(t, 10, function(turn, index)
		t.Put(V(2.1, 1.3, 1.2), turn * C(0, 0.65, 2.9), vary(t, STONE), "Solid")
		t.Put(V(2.1, 1.2, 1.2), turn * A(0, PI / 10, 0) * C(0, 1.9, 2.9), vary(t, STONE), "Solid")
		if index % 2 == 0 then
			t.Put(V(1.2, 0.3, 0.8), turn * C(0, 2.6, 3), LEAF, "Flat")
		end
	end)
	t.Put(V(4.6, 1.6, 4.6), V(0, 0.8, 0), RGB(60, 140, 220), "Solid")
	for _, x in { -2.9, 2.9 } do
		t.Put(V(0.8, 6.5, 0.8), V(x, 4.5, 0), WOOD, "Solid")
	end
	t.Put(V(6.4, 0.5, 0.5), V(0, 6.2, 0), BARK)
	for _, side in { -1, 1 } do
		t.Put(V(8, 0.5, 3.6), C(0, 8, side * 1.35) * A(side * 0.65, 0, 0), RED)
	end
	t.Put(V(8.2, 0.6, 0.8), V(0, 9.1, 0), RGB(170, 45, 45))
	t.Put(V(0.15, 2.2, 0.15), V(0, 5, 0), RGB(230, 210, 170), "Flat")
	t.Put(V(1.3, 1.2, 1.3), V(0, 3.6, 0), WOOD)
	t.Put(V(1.4, 0.25, 1.4), V(0, 3.8, 0), DARK, "Flat")
end

local function treeStump(t: Tool)
	t.Put(V(6, 3, 6), V(0, 1.5, 1), BARK, "Solid")
	t.Put(V(6, 3, 6), C(0, 1.5, 1) * A(0, PI / 4, 0), vary(t, BARK), "Solid")
	t.Put(V(5.6, 0.3, 5.6), V(0, 3.1, 1), RGB(225, 180, 120))
	t.Put(V(3.6, 0.32, 3.6), C(0, 3.15, 1) * A(0, PI / 4, 0), RGB(200, 150, 95), "Flat")
	t.Put(V(1.6, 0.34, 1.6), V(0, 3.2, 1), RGB(225, 180, 120), "Flat")
	around(t, 6, function(turn)
		t.Put(V(1.5, 1.4, 3), C(0, 0, 1) * turn * C(0, 0.5, 3.6) * A(0.3, 0, 0), vary(t, BARK), "Solid")
	end)
	local axe = C(0.8, 3.2, 0.4) * A(0, 0.6, -0.5)
	t.Put(V(0.4, 4, 0.4), axe * C(0, 2.2, 0), WOOD)
	t.Put(V(1.8, 1.4, 0.35), axe * C(0.5, 0.6, 0), RGB(200, 210, 225))
	for index = 0, 5 do -- a pile of logs
		local row = if index < 3 then 0 else (if index < 5 then 1 else 2)
		local column = index - (if row == 0 then 0 elseif row == 1 then 3 else 5)
		t.Put(V(1.2, 1.2, 3.4), V(-4.6 + column * 1.25 + row * 0.62, 0.6 + row * 1.15, -3.6), vary(t, WOOD), "Solid")
	end
end

local function ruins(t: Tool)
	local stone = RGB(235, 205, 160)
	t.Put(V(10, 0.6, 9), V(0, 0.3, 0), vary(t, stone), "Solid")
	local heights = { 8, 8, 3.5, 5.5 }
	for index, place in { V(-3.6, 0, 3), V(3.6, 0, 3), V(-3.6, 0, -3), V(3.6, 0, -3) } do
		local height = heights[index]
		t.Put(V(2.4, 0.8, 2.4), place + V(0, 1, 0), stone, "Solid")
		t.Put(V(1.6, height, 1.6), place + V(0, 1 + height / 2, 0), vary(t, stone), "Solid")
		t.Put(V(1.8, 0.3, 1.8), place + V(0, 1 + height * 0.6, 0), GOLD, "Flat")
		if index <= 2 then
			t.Put(V(2.4, 0.8, 2.4), place + V(0, 1.4 + height, 0), stone)
		else
			t.Put(V(1.2, 0.6, 1.2), C(place + V(0.1, 1.2 + height, 0)) * A(0.2, 0.5, 0.2), stone)
		end
	end
	t.Put(V(10, 1.4, 2.4), V(0, 10.4, 3), stone)
	t.Put(V(6, 1, 2), V(0, 11.6, 3), vary(t, stone))
	t.Put(V(1.6, 1.6, 0.4), C(0, 10.5, 1.7) * A(0, 0, PI / 4), RGB(80, 200, 215), "Glow")
	t.Put(V(1.6, 1.6, 3.4), C(0.5, 1.3, -2.6) * A(0, 1, 0), vary(t, stone), "Solid")
end

local function dragonBones(t: Tool)
	local bone = RGB(250, 240, 220)
	for index = 0, 3 do
		local z = -0.5 + index * 1.7
		local size = 1 - index * 0.13
		t.Put(V(1, 1, 1.4), V(0, 5.2 * size, z), bone)
		t.Put(V(0.5, 0.9, 0.6), V(0, 6 * size, z), bone)
		for _, side in { -1, 1 } do
			t.Put(V(2.6 * size, 0.7, 0.7), C(side * 1.5 * size, 5 * size, z) * A(0, 0, -side * 0.35), bone)
			t.Put(V(0.7, 4.4 * size, 0.7), C(side * 2.9 * size, 2.4 * size, z) * A(0, 0, side * 0.1), bone, "Solid")
		end
	end
	local skull = C(0, 1.9, -3.6) * A(0.12, 0, 0)
	t.Put(V(3.2, 2.6, 2.8), skull, bone, "Solid")
	t.Put(V(2.2, 1.3, 2), skull * C(0, -0.2, -2.2), vary(t, bone), "Solid")
	t.Put(V(2, 0.5, 2.8), skull * C(0, -1.4, -1.6) * A(0.15, 0, 0), bone)
	for _, side in { -1, 1 } do
		t.Put(V(0.4, 0.9, 1), skull * C(side * 1.5, 0.3, -0.6), RGB(255, 90, 60), "Glow")
		t.Put(V(0.7, 0.7, 2.4), skull * C(side * 1.2, 1.7, 1.2) * A(0.5, side * 0.25, 0), RGB(200, 170, 130))
		t.Put(V(0.3, 0.6, 0.3), skull * C(side * 0.7, -0.9, -2.9), WHITE, "Flat")
	end
end

-- Small things --------------------------------------------------------------------------

local function flowers(petals: { Color3 }): Design
	return function(t)
		for _ = 1, 5 do
			local spot = spin(t) * C(0, 0, t.Random:NextNumber(0.2, 1.6))
			local height = t.Random:NextNumber(0.9, 1.9)
			t.Put(V(0.2, height, 0.2), spot * C(0, height / 2, 0), RGB(70, 150, 70), "Flat")
			t.Put(V(0.9, 0.25, 0.9), spot * C(0, height, 0) * spin(t), petals[t.Random:NextInteger(1, #petals)], "Flat")
			t.Put(V(0.4, 0.2, 0.4), spot * C(0, height + 0.18, 0), GOLD, "Flat")
		end
	end
end

local function bush(leaves: Color3, berries: Color3?): Design
	return function(t)
		t.Put(V(2.8, 1.7, 2.6), C(0, 0.85, 0) * spin(t), leaves)
		t.Put(V(2, 1.4, 2), C(1.1, 0.7, 0.5) * spin(t), vary(t, leaves))
		t.Put(V(1.8, 1.2, 1.8), C(-1, 0.6, -0.5) * spin(t), vary(t, leaves))
		t.Put(V(1.6, 0.8, 1.6), C(0.1, 2, 0) * spin(t), leaves:Lerp(WHITE, 0.15))
		if berries then
			around(t, 5, function(turn)
				t.Put(V(0.4, 0.4, 0.4), turn * C(0, t.Random:NextNumber(0.7, 1.7), 1.35), berries, "Flat")
			end)
		end
	end
end

local function rocks(stone: Color3, top: Color3?): Design
	return function(t)
		local tall = t.Random:NextNumber(1.5, 2.8)
		t.Put(V(2.2, tall, 2), C(0, tall / 2 - 0.2, 0) * A(0.08, t.Random:NextNumber(0, 3), 0.1), stone, "Solid")
		t.Put(V(1.6, 1.3, 1.5), C(1.4, 0.5, 0.4) * A(0.1, t.Random:NextNumber(0, 3), 0.15), vary(t, stone), "Solid")
		t.Put(V(1.1, 0.8, 1.1), C(-1.2, 0.3, -0.7) * spin(t), vary(t, stone))
		if top then
			t.Put(V(1.9, 0.35, 1.7), C(0, tall - 0.1, 0) * A(0.08, 0.3, 0.1), top, "Flat")
		end
	end
end

local function lantern(t: Tool)
	t.Put(V(2.2, 0.6, 2.2), V(0, 0.3, 0), STONE, "Solid")
	t.Put(V(0.9, 2.2, 0.9), V(0, 1.7, 0), vary(t, STONE), "Solid")
	t.Put(V(1.9, 0.4, 1.9), V(0, 3, 0), STONE)
	local lamp = t.Put(V(1.2, 1.1, 1.2), V(0, 3.7, 0), WARM, "Glow")
	addLight(lamp, 10)
	t.Put(V(2.6, 0.45, 2.6), V(0, 4.5, 0), DARK)
	t.Put(V(1.5, 0.45, 1.5), V(0, 4.9, 0), DARK)
	t.Put(V(0.5, 0.6, 0.5), V(0, 5.4, 0), GOLD)
end

local function mushrooms(cap: Color3, glowing: boolean): Design
	return function(t)
		for index = 1, 3 do
			local spot = A(0, index * 2.1, 0) * C(0, 0, 0.9)
			local size = t.Random:NextNumber(0.7, 1.4)
			t.Put(V(0.5, 1.2, 0.5) * size, spot * C(0, 0.6 * size, 0), RGB(245, 235, 220), "Flat")
			t.Put(V(1.5, 0.6, 1.5) * size, spot * C(0, 1.4 * size, 0) * spin(t), cap, if glowing then "Glow" else nil)
			t.Put(V(0.9, 0.4, 0.9) * size, spot * C(0, 1.8 * size, 0), cap:Lerp(WHITE, 0.25), if glowing then "Glow" else nil)
		end
	end
end

local function leafPile(t: Tool)
	local colors = { RGB(230, 120, 45), RGB(240, 180, 60), RGB(200, 70, 50) }
	for index = 1, 7 do
		local spot = spin(t) * C(0, 0.2 + (index % 3) * 0.25, t.Random:NextNumber(0, 1.4))
		t.Put(V(1.5, 0.35, 1.5), spot * spin(t) * A(0.15, 0, 0.1), colors[index % 3 + 1], "Flat")
	end
end

local function gifts(t: Tool)
	local colors = { RED, RGB(70, 180, 100), RGB(70, 140, 235) }
	for index = 1, 3 do
		local size = 2.3 - index * 0.35
		local spot = A(0, index * 2.1, 0) * C(0, size / 2, 1.1) * spin(t)
		t.Put(V(size, size, size), spot, colors[index], "Solid")
		t.Put(V(size + 0.1, size + 0.1, 0.4), spot, GOLD, "Flat")
		t.Put(V(0.4, size + 0.1, size + 0.1), spot, GOLD, "Flat")
		t.Put(V(0.9, 0.4, 0.5), spot * C(0, size / 2 + 0.2, 0) * A(0, 0.7, 0), GOLD, "Flat")
	end
end

local function starfish(t: Tool)
	local color = ({ RGB(255, 130, 90), RGB(255, 190, 70), RGB(240, 110, 160) })[t.Random:NextInteger(1, 3)]
	for index = 1, 5 do
		t.Put(V(0.6, 0.3, 1.3), A(0, index * 2 * PI / 5, 0) * C(0, 0.15, 0.7), color, "Flat")
	end
	t.Put(V(0.8, 0.4, 0.8), V(0, 0.2, 0), color:Lerp(WHITE, 0.2), "Flat")
end

local function bones(t: Tool)
	local place = C(0, 0.3, 0) * spin(t)
	local bone = RGB(250, 240, 220)
	t.Put(V(0.5, 0.5, 2.4), place, bone, "Flat")
	for _, z in { -1.2, 1.2 } do
		t.Put(V(1.2, 0.6, 0.5), place * C(0, 0, z), bone, "Flat")
	end
end

-- Themes --------------------------------------------------------------------------------

export type Theme = {
	Name: string,
	Ground: Color3,
	Rock: Color3,
	Path: Color3,
	Fence: Color3,
	Tree: Design, -- repeated around the island
	Landmarks: { Design }, -- one of each
	Small: { Design }, -- scattered in the gaps
}

-- Keep at least as many as Config.ServerSize, so every island on a server is different.
Props.Themes = {
	{
		Name = "Blossom Garden",
		Ground = RGB(125, 205, 100), Rock = RGB(135, 110, 105), Path = RGB(225, 215, 205), Fence = RED,
		Tree = leafTree({ RGB(240, 130, 175), RGB(255, 165, 200), RGB(255, 200, 225) }, RGB(105, 70, 65), RGB(255, 190, 215)),
		Landmarks = { pagoda, pond },
		Small = { lantern, flowers({ RGB(255, 170, 205), WHITE }), bush(RGB(255, 175, 205)) },
	},
	{
		Name = "Bamboo Grove",
		Ground = RGB(90, 175, 85), Rock = RGB(105, 115, 105), Path = RGB(170, 175, 180), Fence = RGB(165, 190, 85),
		Tree = bamboo,
		Landmarks = { swordShrine, trainingYard },
		Small = { rocks(RGB(125, 135, 130), RGB(95, 170, 85)), bush(RGB(70, 150, 75)), flowers({ RGB(150, 120, 255), WHITE }) },
	},
	{
		Name = "Autumn Woods",
		Ground = RGB(205, 160, 75), Rock = RGB(120, 90, 75), Path = RGB(150, 110, 80), Fence = RGB(120, 80, 55),
		Tree = leafTree({ RGB(205, 75, 45), RGB(235, 125, 45), RGB(250, 185, 70) }, RGB(95, 65, 50), RGB(255, 160, 70)),
		Landmarks = { pumpkins, campfire },
		Small = { leafPile, mushrooms(RGB(205, 70, 55), false), bush(RGB(225, 140, 50), RED) },
	},
	{
		Name = "Frozen Peak",
		Ground = RGB(240, 247, 255), Rock = RGB(125, 145, 180), Path = RGB(180, 215, 240), Fence = RGB(105, 85, 80),
		Tree = pine(RGB(55, 125, 105), SNOW),
		Landmarks = { snowman, igloo },
		Small = { gifts, rocks(RGB(150, 170, 205), SNOW), bush(RGB(90, 150, 130), RED) },
	},
	{
		Name = "Sunny Beach",
		Ground = RGB(245, 220, 155), Rock = RGB(200, 160, 110), Path = RGB(200, 150, 100), Fence = RGB(240, 240, 235),
		Tree = palm,
		Landmarks = { parasol, sandcastle },
		Small = { starfish, rocks(RGB(180, 170, 160)), flowers({ RGB(255, 100, 110), RGB(255, 180, 60) }) },
	},
	{
		Name = "Mystic Hollow",
		Ground = RGB(120, 95, 185), Rock = RGB(75, 60, 115), Path = RGB(165, 145, 220), Fence = RGB(75, 60, 115),
		Tree = giantMushroom,
		Landmarks = { crystals, portal },
		Small = { mushrooms(RGB(110, 235, 220), true), flowers({ RGB(120, 230, 255), RGB(255, 140, 235) }), rocks(RGB(100, 85, 145)) },
	},
	{
		Name = "Green Forest",
		Ground = RGB(105, 195, 85), Rock = RGB(130, 105, 95), Path = RGB(195, 160, 115), Fence = WOOD,
		Tree = leafTree({ RGB(60, 145, 65), RGB(85, 180, 75), RGB(130, 215, 95) }, BARK),
		Landmarks = { well, treeStump },
		Small = { flowers({ RGB(255, 90, 95), RGB(255, 215, 80), WHITE }), bush(RGB(75, 165, 75), RGB(255, 80, 100)), mushrooms(RED, false) },
	},
	{
		Name = "Lost Desert",
		Ground = RGB(235, 165, 95), Rock = RGB(180, 100, 65), Path = RGB(250, 215, 160), Fence = RGB(150, 85, 60),
		Tree = cactus,
		Landmarks = { ruins, dragonBones },
		Small = { bones, rocks(RGB(200, 120, 80)), flowers({ RGB(255, 110, 160), RGB(255, 200, 90) }) },
	},
} :: { Theme }

return Props
