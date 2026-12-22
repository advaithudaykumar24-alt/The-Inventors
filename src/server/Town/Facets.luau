--!strict
-- Rock with flat, sharp sides, like folded paper: the mountains around the town, and the
-- undersides of the floating islands. Every triangle is two thin wedges. Triangles that face
-- away from the whole town are left out, because nobody can get behind them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Surfaces = require(ReplicatedStorage.Shared.Surfaces)

-- One ring of corners. The last row of a rock is its point.
export type Row = {
	Height: number,
	Radius: number,
	Jag: number?, -- studs that every other corner goes up, while the rest go down
	Color: Color3, -- from here to the next row
}
export type Tool = {
	-- Any three corners. It faces away from inside.
	Triangle: (a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color3) -> (),
	-- Stands on its place, or hangs from it if the heights are below 0. rough goes from 0 (round)
	-- to about 0.4 (deep folds). lean moves the point sideways. Returns the first row's corners.
	Rock: (place: CFrame, sides: number, rough: number, rows: { Row }, lean: Vector3?) -> { Vector3 },
}

local V = Vector3.new
local PI = math.pi

local THICK = 0.5
-- Where the town's players can look from, as x (to the right), height and forward. The high ones
-- are for players who zoom out.
local EYES = {
	V(0, 9, 0), V(0, 14, 130), V(0, 14, -122), V(125, 9, 20), V(-125, 9, 20), V(90, 9, 100), V(-90, 9, 100), V(90, 9, -75), V(-90, 9, -75),
	V(0, 120, 0), V(0, 110, 150), V(0, 110, -140), V(150, 100, 20), V(-150, 100, 20),
}
local SUN = V(0.81, 0.59, 0) -- also as x, height and forward. Where Client/WorldSky puts it in Town.
local SUNLIT, SHADOW = Color3.fromRGB(255, 232, 214), Color3.fromRGB(74, 62, 134)

local Facets = {}

-- center faces the way players look when they arrive. Rock that isFar gets no studs, because
-- they are too small to see from there, and only flicker.
function Facets.tool(parent: Instance, center: CFrame, random: Random, isFar: boolean?): Tool
	local eyes = {}
	for index, eye in EYES do
		eyes[index] = center:PointToWorldSpace(V(eye.X, eye.Y, -eye.Z))
	end
	local sun = center:VectorToWorldSpace(V(SUN.X, SUN.Y, -SUN.Z)).Unit

	local function wedge(size: Vector3, place: CFrame, color: Color3)
		local part = Instance.new("WedgePart")
		part.Name = "Rock"
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CastShadow = false
		part.Size = size
		part.CFrame = place
		part.Color = color
		if isFar then
			part.Material = Enum.Material.SmoothPlastic
		else
			Surfaces.apply(part, Enum.Material.Rock)
		end
		part.Parent = parent
	end

	local function triangle(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color3)
		local cross = (b - a):Cross(c - a)
		if cross.Magnitude < 0.5 then
			return
		end
		local middle = (a + b + c) / 3
		local normal = cross.Unit
		if normal:Dot(middle - inside) < 0 then
			normal = -normal
		end
		local isSeen = false
		for _, eye in eyes do
			isSeen = isSeen or normal:Dot(eye - middle) > 0
		end
		if not isSeen then
			return
		end

		-- Warm where the sun reaches it, and violet in the shade. Snow stays light.
		local light = normal:Dot(sun)
		local depth = 0.5 - 0.32 * (color.R + color.G + color.B) / 3
		local shade = if light > 0 then color:Lerp(SUNLIT, light * 0.24) else color:Lerp(SHADOW, -light * depth)

		-- Cut from the corner across the longest side, so both halves have a right angle.
		local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
		if ab > bc and ab > ca then
			a, b, c = c, a, b
		elseif ca > bc and ca > ab then
			a, b, c = b, c, a
		end
		local along = (c - b).Unit
		local foot = b + along * (a - b):Dot(along)
		local up = (a - foot).Unit
		local tall = (a - foot).Magnitude
		local back = normal * (THICK / 2)
		for _, corner in { b, c } do
			local wide = (corner - foot).Magnitude
			if wide > 0.05 then
				-- A wedge is tall at its +Z end.
				local toFoot = (foot - corner).Unit
				local place = CFrame.fromMatrix((a + corner) / 2 - back, up:Cross(toFoot), up, toFoot)
				wedge(V(THICK, tall, wide), place, shade)
			end
		end
	end

	local function rock(place: CFrame, sides: number, rough: number, rows: { Row }, lean: Vector3?): { Vector3 }
		local start = random:NextNumber(0, 2 * PI)
		local angles, reaches = {}, {}
		for index = 1, sides do
			angles[index] = start + (index + random:NextNumber(-0.2, 0.2)) * 2 * PI / sides
			reaches[index] = 1 + (if index % 2 == 0 then rough else -rough) + random:NextNumber(-0.5, 0.5) * rough
		end
		local tip = rows[#rows].Height
		local corners: { { Vector3 } } = {}
		for level, row in rows do
			corners[level] = {}
			local offset = (lean or Vector3.zero) * (row.Height / tip)
			for index = 1, sides do
				local jag = (row.Jag or 0) * (if index % 2 == 0 then 1 else -1) * random:NextNumber(0.5, 1.2)
				local far = row.Radius * reaches[index] * random:NextNumber(0.93, 1.07)
				corners[level][index] = place * (offset + V(math.sin(angles[index]) * far, row.Height + jag, math.cos(angles[index]) * far))
			end
		end
		for level = 1, #rows - 1 do
			local color = rows[level].Color
			local inside = place * ((lean or Vector3.zero) * (rows[level].Height / tip) + V(0, (rows[level].Height + rows[level + 1].Height) / 2, 0))
			for index = 1, sides do
				local next = index % sides + 1
				local a, b = corners[level][index], corners[level][next]
				local c, d = corners[level + 1][index], corners[level + 1][next]
				if level == #rows - 1 then
					triangle(a, b, c, inside, color)
				elseif index % 2 == 0 then
					triangle(a, b, c, inside, color)
					triangle(b, d, c, inside, color)
				else
					triangle(a, b, d, inside, color)
					triangle(a, d, c, inside, color)
				end
			end
		end
		return corners[1]
	end

	return { Triangle = triangle, Rock = rock }
end

return Facets
