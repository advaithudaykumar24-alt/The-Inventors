--!strict
-- The mountains that close the town in. The near ring is real land, with firs at its foot and
-- snow on top, and Ground writes it together with the town's island. Paler peaks stand behind
-- it. Mist lies on the water, and clouds hang between the two.
--
-- Places are given as an angle and how far, from the middle of the plaza. 0 degrees is straight
-- ahead for someone who has just arrived, and 90 is to the right.

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Decorations = require(script.Parent.Parent.Decorations)
local Land = require(script.Parent.Parent.Land)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material

local SEA = -60 -- height of the sea

type Peak = { Angle: number, Far: number, Tall: number, Wide: number } -- Tall is from the sea up

local PEAKS: { Peak } = {
	{ Angle = 22, Far = 480, Tall = 214, Wide = 172 },
	{ Angle = 50, Far = 462, Tall = 268, Wide = 188 },
	{ Angle = 82, Far = 490, Tall = 204, Wide = 170 },
	{ Angle = 111, Far = 456, Tall = 252, Wide = 180 },
	{ Angle = 141, Far = 482, Tall = 282, Wide = 192 },
	{ Angle = 168, Far = 510, Tall = 196, Wide = 164 },
	{ Angle = 197, Far = 490, Tall = 230, Wide = 176 },
	{ Angle = 226, Far = 462, Tall = 278, Wide = 190 },
	{ Angle = 255, Far = 488, Tall = 208, Wide = 170 },
	{ Angle = 283, Far = 456, Tall = 262, Wide = 186 },
	{ Angle = 312, Far = 478, Tall = 226, Wide = 174 },
	{ Angle = 339, Far = 494, Tall = 206, Wide = 168 },
}
local FAR_PEAKS: { Peak } = {
	{ Angle = 2, Far = 740, Tall = 470, Wide = 330 }, -- the great peak, behind the shrine
	{ Angle = 38, Far = 740, Tall = 330, Wide = 250 },
	{ Angle = 67, Far = 730, Tall = 380, Wide = 262 },
	{ Angle = 97, Far = 740, Tall = 320, Wide = 245 },
	{ Angle = 127, Far = 730, Tall = 360, Wide = 255 },
	{ Angle = 156, Far = 750, Tall = 400, Wide = 270 },
	{ Angle = 184, Far = 740, Tall = 330, Wide = 250 },
	{ Angle = 212, Far = 730, Tall = 384, Wide = 262 },
	{ Angle = 241, Far = 745, Tall = 324, Wide = 245 },
	{ Angle = 269, Far = 730, Tall = 388, Wide = 262 },
	{ Angle = 298, Far = 740, Tall = 334, Wide = 250 },
	{ Angle = 329, Far = 745, Tall = 358, Wide = 255 },
}
local NEAREST, FARTHEST = 296, 690 -- the ring of land is between these

-- Rings of mist, from the sea up. Fade is pairs of how far up, and how see-through it is there.
type Mist = { Far: number, High: number, Color: Color3, Fade: { { number } } }
local MIST: { Mist } = {
	{ Far = 318, High = 58, Color = RGB(228, 238, 250), Fade = { { 0, 1 }, { 0.08, 0.66 }, { 0.4, 0.8 }, { 1, 1 } } },
	{ Far = 600, High = 250, Color = RGB(236, 232, 246), Fade = { { 0, 0.3 }, { 0.3, 0.45 }, { 0.6, 0.76 }, { 1, 1 } } },
}
local MIST_SIDES = 24

local Mountains = {}

local spots: { { X: number, Forward: number, Tall: number, Wide: number } } = {}
for _, peak in PEAKS do
	local angle = math.rad(peak.Angle)
	table.insert(spots, { X = math.sin(angle) * peak.Far, Forward = math.cos(angle) * peak.Far, Tall = peak.Tall, Wide = peak.Wide })
end

-- How high the land is, from the town's grass. nil means that there is only sea.
function Mountains.getHeight(x: number, forward: number): number?
	local far = math.sqrt(x * x + forward * forward)
	if far < NEAREST or far > FARTHEST then
		return nil
	end
	-- Bent a little, so that nothing is a plain cone.
	local bentX = x + math.noise(x * 0.011, forward * 0.011, 3) * 44
	local bentForward = forward + math.noise(x * 0.011, forward * 0.011, 9) * 44
	-- Low hills all the way round, and the peaks on them.
	local height = 34 + math.noise(x * 0.016, forward * 0.016, 21) * 34
	local near = 0
	for _, peak in spots do
		local share = 1 - math.sqrt((bentX - peak.X) ^ 2 + (bentForward - peak.Forward) ^ 2) / peak.Wide
		if share > 0 then
			height = math.max(height, peak.Tall * share ^ 1.12)
			near = math.max(near, share)
		end
	end
	-- Sharp ridges with gullies between them, deeper on the slopes than at the foot.
	local ridge, size, scale = 0, 1, 0.0105
	for octave = 1, 4 do
		ridge += size * (1 - math.abs(math.noise(bentX * scale, bentForward * scale, octave * 7.3)) * 2.2)
		size *= 0.5
		scale *= 2.1
	end
	height += (ridge - 1.05) * (16 + 46 * math.min(near * 1.7, 1))
	-- Down into the sea on both sides of the ring, with bays along the inside.
	local shore = math.noise(x * 0.013, forward * 0.013, 5) * 40
	height *= Land.ease(NEAREST + 6, NEAREST + 92, far + shore) * (1 - Land.ease(FARTHEST - 50, FARTHEST - 4, far))
	return SEA - 10 + height
end

function Mountains.getCover(x: number, forward: number, height: number, slope: number): (Enum.Material, Enum.Material)
	local rough = math.noise(x * 0.028, forward * 0.028, 14) * 34
	if height < SEA + 5 then
		return M.Sand, M.Rock
	elseif height + rough > 46 and slope < 3.2 then
		return M.Snow, M.Rock
	elseif slope > 1.25 or height + rough * 0.7 > 30 then
		return M.Rock, M.Rock
	end
	return M.Grass, M.Rock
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

-- Everything on the ring that isn't terrain. center faces the way players look when they arrive.
function Mountains.build(parent: Instance, center: CFrame)
	local random = Random.new(11)
	local model = Instance.new("Model")
	model.Name = "Mountains"
	local t = Brush.tool(model, center, 1, random, false)

	local function placeAt(angle: number, far: number, height: number): CFrame
		return A(0, math.rad(-angle), 0) * C(0, height, -far)
	end

	-- Paler peaks far behind, like in a painting.
	for _, peak in FAR_PEAKS do
		local color = RGB(112, 130, 172):Lerp(RGB(146, 164, 202), random:NextNumber(0, 0.5) + math.clamp((peak.Tall - 300) / 340, 0, 0.5))
		local part = t.Model("Peak", V(peak.Wide * 2, peak.Tall * 0.86, peak.Wide * 2), placeAt(peak.Angle, peak.Far, SEA + peak.Tall * 0.43 - 6) * A(0, random:NextNumber(0, 6), 0), color, "Flat", M.SmoothPlastic)
		part.CastShadow = false
	end

	-- Fir woods on the lower slopes.
	local planted = 0
	for _ = 1, 4000 do
		if planted >= 330 then
			break
		end
		local angle, far = random:NextNumber(0, 2 * PI), random:NextNumber(NEAREST + 16, 470)
		local x, forward = math.sin(angle) * far, math.cos(angle) * far
		local height = Mountains.getHeight(x, forward)
		local ahead = Mountains.getHeight(x + 5, forward)
		local beside = Mountains.getHeight(x, forward + 5)
		if not height or not ahead or not beside or height < SEA + 5 or height > 26 or math.noise(x * 0.02, forward * 0.02, 40) < -0.08 then
			continue
		end
		if math.max(math.abs(ahead - height), math.abs(beside - height)) > 6 then
			continue
		end
		local tall = random:NextNumber(17, 30)
		local green = RGB(46, 82, 52):Lerp(RGB(84, 112, 62), random:NextNumber())
		local place = C(x, height, -forward) * A(0, random:NextNumber(0, 6), 0)
		for layer, look in { { 0.26, 0.5 }, { 0.52, 0.38 }, { 0.8, 0.22 } } do
			local part = t.Leaf(V(tall * look[2], tall * 0.44, tall * look[2]), place * C(0, tall * look[1], 0), green:Lerp(Color3.new(1, 1, 1), layer * 0.04))
			part.CastShadow = false
		end
		planted += 1
	end

	-- Clouds between the two rows of peaks.
	for index = 1, 9 do
		local place = placeAt(index * 40 + random:NextNumber(-10, 10), random:NextNumber(540, 600), random:NextNumber(120, 230))
		local wide = random:NextNumber(110, 180)
		Decorations.cloud(Brush.tool(model, center * place, 1, random, false), wide, wide * random:NextNumber(0.26, 0.34))
	end
	addMist(model, center)
	model.Parent = parent
end

return Mountains
