--!strict
-- The mountains that close the town in: foothills, a near ring, and higher peaks behind it.
-- They rise out of the mist, and have snow on top. Clouds hang between the two rings.
--
-- Places are given as an angle and how far, from the middle of the plaza. 0 degrees is straight
-- ahead for someone who has just arrived, and 90 is to the right.

local Props = require(script.Parent.Parent.Decorations.Props)
local WorldVfx = require(script.Parent.Parent.WorldVfx)
local Facets = require(script.Parent.Facets)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi

local SEA = -60 -- height of the sea

type Peak = { Angle: number, Far: number, Tall: number, Wide: number }
type Look = { Rock: Color3, Snow: Color3, Peak: Color3 }

-- Further away is paler, like in a painting.
local FOOT = RGB(52, 108, 118)
local NEAR: Look = { Rock = RGB(92, 98, 156), Snow = RGB(182, 194, 234), Peak = RGB(202, 208, 236) }
local DISTANT: Look = { Rock = RGB(144, 150, 212), Snow = RGB(192, 198, 236), Peak = RGB(208, 208, 234) }

local PEAKS: { Peak } = {
	{ Angle = 22, Far = 470, Tall = 172, Wide = 165 },
	{ Angle = 50, Far = 455, Tall = 222, Wide = 180 },
	{ Angle = 82, Far = 480, Tall = 168, Wide = 165 },
	{ Angle = 111, Far = 450, Tall = 208, Wide = 175 },
	{ Angle = 141, Far = 475, Tall = 236, Wide = 185 },
	{ Angle = 168, Far = 500, Tall = 158, Wide = 160 },
	{ Angle = 197, Far = 480, Tall = 190, Wide = 170 },
	{ Angle = 226, Far = 455, Tall = 232, Wide = 182 },
	{ Angle = 255, Far = 480, Tall = 170, Wide = 165 },
	{ Angle = 283, Far = 450, Tall = 216, Wide = 178 },
	{ Angle = 312, Far = 470, Tall = 186, Wide = 168 },
	{ Angle = 339, Far = 485, Tall = 166, Wide = 162 },
}
local FAR_PEAKS: { Peak } = {
	{ Angle = 2, Far = 720, Tall = 440, Wide = 330 }, -- the great peak, behind the shrine
	{ Angle = 38, Far = 730, Tall = 300, Wide = 230 },
	{ Angle = 67, Far = 720, Tall = 352, Wide = 245 },
	{ Angle = 97, Far = 730, Tall = 292, Wide = 225 },
	{ Angle = 127, Far = 720, Tall = 330, Wide = 235 },
	{ Angle = 156, Far = 740, Tall = 372, Wide = 250 },
	{ Angle = 184, Far = 730, Tall = 300, Wide = 230 },
	{ Angle = 212, Far = 720, Tall = 356, Wide = 245 },
	{ Angle = 241, Far = 735, Tall = 296, Wide = 225 },
	{ Angle = 269, Far = 720, Tall = 360, Wide = 245 },
	{ Angle = 298, Far = 730, Tall = 306, Wide = 230 },
	{ Angle = 329, Far = 735, Tall = 330, Wide = 235 },
}

-- Rings of mist, from the sea up. Fade is pairs of how far up, and how see-through it is there.
type Mist = { Far: number, High: number, Color: Color3, Fade: { { number } } }
local MIST: { Mist } = {
	{ Far = 338, High = 66, Color = RGB(232, 243, 255), Fade = { { 0, 1 }, { 0.1, 0.5 }, { 0.4, 0.68 }, { 1, 1 } } },
	{ Far = 585, High = 250, Color = RGB(255, 228, 238), Fade = { { 0, 0.15 }, { 0.3, 0.3 }, { 0.6, 0.68 }, { 1, 1 } } },
}
local MIST_SIDES = 24

local Mountains = {}

-- A heap of round puffs, flat below, like the summer clouds in anime.
local function cloud(t: Props.Tool, wide: number, tall: number)
	local function puff(x: number, y: number, size: number)
		local color = RGB(208, 218, 250):Lerp(RGB(255, 255, 255), math.clamp(y / tall * 1.4 + 0.35, 0, 1))
		local part = t.Put(V(size, size, size), V(x, y, t.Random:NextNumber(-0.2, 0.2) * tall), color, "Ball")
		part.Material = Enum.Material.SmoothPlastic -- studs look like dimples on something this big
		part.CastShadow = false
	end
	local count = math.clamp(math.round(wide / tall * 2.4), 5, 9)
	for index = 1, count do -- the long, flat bottom
		local share = (index - 0.5) / count * 2 - 1
		local size = tall * (0.78 - math.abs(share) * 0.36) * t.Random:NextNumber(0.85, 1.1)
		puff(share * wide * 0.44, size * 0.4, size)
	end
	for index = 1, count - 3 do -- the heap on it, off to one side
		local share = (index - 0.5) / (count - 3) * 2 - 1
		local size = tall * (0.95 - share * share * 0.4) * t.Random:NextNumber(0.8, 1.1)
		puff((share * 0.3 + 0.08) * wide, tall * (0.75 - share * share * 0.3), size)
	end
end

local function addMist(parent: Instance, center: CFrame)
	local holder = WorldVfx.area(parent, center * C(0, SEA, 0), V(1, 1, 1))
	holder.Name = "Mist"
	for _, ring in MIST do
		local fade = {}
		for index, point in ring.Fade do
			fade[index] = NumberSequenceKeypoint.new(point[1], point[2])
		end
		for side = 1, MIST_SIDES do
			-- Flat sheets that meet exactly at their edges. They face along Z.
			local place = A(0, side / MIST_SIDES * 2 * PI, 0) * C(0, 0, ring.Far) * A(0, 0, PI / 2)
			local low, high = Instance.new("Attachment"), Instance.new("Attachment")
			low.CFrame, high.CFrame = place, C(0, ring.High, 0) * place
			low.Parent, high.Parent = holder, holder
			local sheet = Instance.new("Beam")
			sheet.Attachment0, sheet.Attachment1 = low, high
			sheet.Color = ColorSequence.new(ring.Color)
			sheet.Transparency = NumberSequence.new(fade)
			sheet.Width0 = 2 * ring.Far * math.tan(PI / MIST_SIDES)
			sheet.Width1 = sheet.Width0
			sheet.FaceCamera = false
			sheet.LightInfluence = 0
			sheet.Segments = 10
			sheet.Parent = holder
		end
	end
end

-- center faces the way players look when they arrive.
function Mountains.build(parent: Instance, center: CFrame)
	local random = Random.new(11)
	local model = Instance.new("Model")
	model.Name = "Mountains"
	local draw = Facets.tool(model, center, random, true)

	local function placeAt(angle: number, far: number, height: number): CFrame
		return center * A(0, math.rad(-angle), 0) * C(0, height, -far)
	end

	for index, peak in PEAKS do
		local tall, wide = peak.Tall, peak.Wide
		draw.Rock(placeAt(peak.Angle, peak.Far, SEA), 10, 0.2, {
			{ Height = 0, Radius = wide, Color = FOOT },
			{ Height = tall * 0.28, Radius = wide * 0.68, Jag = tall * 0.05, Color = NEAR.Rock },
			{ Height = tall * 0.56, Radius = wide * 0.38, Jag = tall * 0.09, Color = NEAR.Snow },
			{ Height = tall * 0.82, Radius = wide * 0.15, Jag = tall * 0.03, Color = NEAR.Peak },
			{ Height = tall, Radius = 0, Color = NEAR.Peak },
		}, V(random:NextNumber(-0.14, 0.14) * wide, 0, 0))

		-- A foothill in the gap before the next one.
		local next = PEAKS[index % #PEAKS + 1]
		local angle = (peak.Angle + (next.Angle - peak.Angle) % 360 / 2) % 360
		local hill = 78 + index % 3 * 16
		draw.Rock(placeAt(angle, 432 + index % 2 * 22, SEA), 8, 0.16, {
			{ Height = 0, Radius = 122, Color = FOOT:Lerp(RGB(74, 150, 120), 0.4) },
			{ Height = hill * 0.52, Radius = 70, Jag = 6, Color = FOOT },
			{ Height = hill, Radius = 0, Color = FOOT },
		}, V(random:NextNumber(-22, 22), 0, 0))
	end
	for _, peak in FAR_PEAKS do
		local tall, wide = peak.Tall, peak.Wide
		draw.Rock(placeAt(peak.Angle, peak.Far, SEA), 10, 0.2, {
			{ Height = tall * 0.12, Radius = wide * 0.86, Color = DISTANT.Rock }, -- the near ring hides the rest
			{ Height = tall * 0.54, Radius = wide * 0.38, Jag = tall * 0.08, Color = DISTANT.Snow },
			{ Height = tall * 0.82, Radius = wide * 0.15, Jag = tall * 0.03, Color = DISTANT.Peak },
			{ Height = tall, Radius = 0, Color = DISTANT.Peak },
		}, V(random:NextNumber(-0.1, 0.1) * wide, 0, 0))
	end

	-- Big clouds between the rings, and small ones higher up.
	local function putCloud(angle: number, far: number, height: number, wide: number, tall: number)
		cloud(Props.tool(model, placeAt(angle, far, height) * A(0, PI, 0), 1, random, false), wide, tall)
	end
	for index = 1, 10 do
		putCloud(index * 36 + random:NextNumber(-9, 9), random:NextNumber(600, 640), random:NextNumber(40, 90), random:NextNumber(120, 190), random:NextNumber(46, 66))
	end
	for index = 1, 9 do
		putCloud(index * 40 + random:NextNumber(-12, 12), random:NextNumber(330, 520), random:NextNumber(150, 215), random:NextNumber(60, 100), random:NextNumber(20, 30))
	end
	addMist(model, center)
	model.Parent = parent
end

return Mountains
