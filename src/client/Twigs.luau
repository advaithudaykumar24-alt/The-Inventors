--!strict
-- Branches, vines, leaves and flowers made of plain frames, for the card of the Wood Ninja (ForestCard).
-- A branch is a row of round pieces, and each one turns a little further than the one before it. A wave
-- runs through those turns, so it sways in the wind, or writhes like a snake when the wave is strong.
--
-- Places and sizes are shares of the square holder that it is in. Ways are in radians: 0 is up, and PI / 2
-- to the right.

local Drawing = require(script.Parent:WaitForChild("Drawing"))

local V2 = Vector2.new
local rgb = Color3.fromRGB
local PI = math.pi
local sin, cos = math.sin, math.cos

local INK = rgb(34, 20, 14)
local INK_WIDE = 0.011 -- the outline
local BARK = {
	{ { 0, rgb(214, 164, 102) }, { 0.35, rgb(166, 114, 66) }, { 1, rgb(104, 66, 40) } },
	{ { 0, rgb(190, 138, 84) }, { 0.35, rgb(140, 94, 56) }, { 1, rgb(86, 54, 34) } },
	{ { 0, rgb(178, 196, 98) }, { 0.35, rgb(120, 138, 62) }, { 1, rgb(78, 82, 40) } }, -- with moss on it
}
local LEAF = {
	{ rgb(120, 200, 70), rgb(176, 232, 104) },
	{ rgb(80, 168, 74), rgb(132, 210, 100) },
	{ rgb(166, 206, 62), rgb(218, 240, 118) },
}

export type Chain = { Ink: { Frame }, Bark: { Frame }, Wide: { number }, Long: number }
export type Leaf = { Holder: Frame, Size: number, Stem: number, Shown: number }
export type Look = {
	X: number,
	Y: number,
	Way: number,
	Long: number,
	Wide: number, -- at its root
	Bend: number, -- how far it turns from its root to its tip
	Pieces: number,
	Bark: number?, -- which colours
	Flat: Color3?, -- or just this one, without an outline
	Leaf: number?, -- the size of a leaf at the tip
	Twigs: { { At: number, Way: number, Long: number, Leaf: number? } }?, -- At is the piece that it grows from
}
export type Branch = { Look: Look, Chain: Chain, Shift: number, Leaf: Leaf?, Twigs: { Branch } }

local Twigs = {}

Twigs.Ink = INK

----------------------------------------------------------------------
-- A row of round pieces
----------------------------------------------------------------------
function Twigs.addChain(parent: Instance, pieces: number, wide: number, thin: number, order: number, bark: number, flat: Color3?): Chain
	local chain: Chain = { Ink = {}, Bark = {}, Wide = {}, Long = -1 }
	for index = 1, pieces do
		chain.Wide[index] = wide + (thin - wide) * (index - 1) / math.max(pieces - 1, 1)
		if not flat then
			chain.Ink[index] = Drawing.draw(parent, "Ink", V2(0.5, 0.5), Vector2.zero, INK, order)
			Drawing.round(chain.Ink[index], Drawing.CIRCLE)
		end
		local piece = Drawing.draw(parent, "Bark", V2(0.5, 0.5), Vector2.zero, flat or Color3.new(1, 1, 1), order + 1)
		Drawing.round(piece, Drawing.CIRCLE)
		if not flat then
			Drawing.addGradient(piece, Enum.GradientType.Linear, BARK[bark])
		end
		chain.Bark[index] = piece
	end
	return chain
end

-- Puts the pieces between these places. long is how long each piece is, about.
function Twigs.setChain(chain: Chain, xs: { number }, ys: { number }, long: number, size: number)
	local key = long * 1000 + size
	local isNew = math.abs(key - chain.Long) > 0.4
	if isNew then
		chain.Long = key
	end
	for index, piece in chain.Bark do
		local x, y = xs[index], ys[index]
		local wayX, wayY = xs[index + 1] - x, ys[index + 1] - y
		local place = UDim2.fromScale(x + wayX / 2, y + wayY / 2)
		local turn = math.deg(math.atan2(wayX, -wayY))
		local ink = chain.Ink[index]
		piece.Position, piece.Rotation = place, turn
		if ink then
			ink.Position, ink.Rotation = place, turn
		end
		if isNew then
			local wide = chain.Wide[index] * size
			piece.Size = UDim2.fromScale(wide, long + wide)
			if ink then
				local more = INK_WIDE * 2 * math.min(size * 2, 1)
				ink.Size = UDim2.fromScale(wide + more, long + wide + more)
			end
		end
	end
end

----------------------------------------------------------------------
-- Leaves and flowers
----------------------------------------------------------------------
-- A leaf is a block with two sharp corners and two round ones, standing on a sharp one. It is only two
-- pieces, because there are about fifty leaves on a card.
local NARROW, TALL = 0.75, 1.08 -- of the block, and how long a leaf is for its size
local TURN = math.atan(NARROW) -- stands it on its corner
local BLOCK = V2(sin(TURN), cos(TURN)) * TALL

local function cutLeaf(piece: Frame)
	local corner = Instance.new("UICorner")
	corner.TopLeftRadius, corner.BottomRightRadius = UDim.new(0, 0), UDim.new(0, 0)
	corner.TopRightRadius, corner.BottomLeftRadius = Drawing.CIRCLE, Drawing.CIRCLE
	corner.Parent = piece
end

-- colors is a number, or the colours of its two halves.
function Twigs.addLeaf(parent: Instance, size: number, order: number, colors: number | { Color3 }): Leaf
	local look = if type(colors) == "number" then LEAF[(colors - 1) % #LEAF + 1] else colors
	local ink = Drawing.draw(parent, "Leaf", V2(0.5, 0.5), BLOCK * size, INK, order)
	cutLeaf(ink)
	local half = Drawing.draw(ink, "Half", V2(0.5, 0.5), V2(0.8, 0.85), Color3.new(1, 1, 1), 1)
	cutLeaf(half)
	Drawing.addGradient(half, Enum.GradientType.Linear, { { 0, look[2] }, { 0.495, look[2] }, { 0.505, look[1] }, { 1, look[1] } }).Rotation = -math.deg(TURN)
	return { Holder = ink, Size = size, Stem = TALL / 2 * size, Shown = 1 }
end

-- With its stem at this place, pointing this way.
function Twigs.setLeaf(leaf: Leaf, x: number, y: number, way: number, size: number)
	local away = leaf.Stem * size
	leaf.Holder.Position = UDim2.fromScale(x + sin(way) * away, y - cos(way) * away)
	leaf.Holder.Rotation = math.deg(way + TURN)
	if math.abs(leaf.Shown - size) > 0.004 then
		leaf.Shown = size
		leaf.Holder.Size = UDim2.fromScale(BLOCK.X * leaf.Size * size, BLOCK.Y * leaf.Size * size)
	end
end

function Twigs.addFlower(parent: Instance, x: number, y: number, size: number, order: number, color: Color3, heart: Color3, petals: number): Frame
	local holder = Drawing.createHolder(parent, "Flower", V2(x, y), size, order)
	for layer, look in { { Size = 0.44, Color = INK }, { Size = 0.36, Color = color } } do
		for petal = 1, petals do
			local way = petal / petals * 2 * PI
			Drawing.round(Drawing.draw(holder, "Petal", V2(0.5 + sin(way) * 0.27, 0.5 - cos(way) * 0.27), V2(look.Size, look.Size), look.Color, layer), Drawing.CIRCLE)
		end
	end
	Drawing.round(Drawing.draw(holder, "HeartInk", V2(0.5, 0.5), V2(0.4, 0.4), INK, 3), Drawing.CIRCLE)
	Drawing.round(Drawing.draw(holder, "Heart", V2(0.5, 0.5), V2(0.32, 0.32), heart, 4), Drawing.CIRCLE)
	return holder
end

----------------------------------------------------------------------
-- Branches
----------------------------------------------------------------------
-- order is for the outline, and order + 1 for the branch. Its leaves are at order + 2.
function Twigs.addBranch(parent: Instance, look: Look, order: number, shift: number): Branch
	local branch: Branch = {
		Look = look,
		Chain = Twigs.addChain(parent, look.Pieces, look.Wide, look.Wide * 0.32, order, look.Bark or 1, look.Flat),
		Shift = shift,
		Leaf = if look.Leaf then Twigs.addLeaf(parent, look.Leaf, order + 2, math.floor(shift * 7) % 3 + 1) else nil,
		Twigs = {},
	}
	for index, twig in look.Twigs or {} do
		table.insert(branch.Twigs, Twigs.addBranch(parent, {
			X = 0,
			Y = 0,
			Way = twig.Way,
			Long = twig.Long,
			Wide = look.Wide * 0.5,
			Bend = twig.Way * -0.7,
			Pieces = 3,
			Bark = look.Bark,
			Flat = look.Flat,
			Leaf = twig.Leaf,
		}, order, shift + index * 1.3))
	end
	return branch
end

local function place(branch: Branch, x: number, y: number, way: number, phase: number, power: number, grown: number, aim: Vector2?, pull: number)
	local look = branch.Look
	local count = look.Pieces
	local long = look.Long / count * grown
	local xs, ys, ways = { x }, { y }, { way }
	for index = 1, count do
		way += look.Bend / count + power * (0.35 + 0.65 * index / count) * sin(phase - index * 0.8 + branch.Shift)
		if aim and pull > 0 then
			local away = math.atan2(aim.X - x, y - aim.Y) - way
			away = (away + PI) % (2 * PI) - PI
			way += math.clamp(away, -0.9, 0.9) * pull * 0.3
		end
		x += sin(way) * long
		y -= cos(way) * long
		xs[index + 1], ys[index + 1], ways[index + 1] = x, y, way
	end
	Twigs.setChain(branch.Chain, xs, ys, long, math.min(grown * 2.5, 1))
	if branch.Leaf then
		Twigs.setLeaf(branch.Leaf, x, y, way + sin(phase * 1.3 + branch.Shift) * (0.12 + power), math.clamp(grown * 3 - 2, 0, 1))
	end
	for index, twig in branch.Twigs do
		local from = (look.Twigs :: any)[index].At
		place(twig, xs[from], ys[from], ways[from] + twig.Look.Way, phase * 1.15, power * 1.3, math.clamp(grown * 2 - from / count, 0.01, 1), nil, 0)
	end
end

-- phase is how far the wave is, and power how far it turns each piece. grown goes from 0 to 1. With an aim,
-- the branch reaches for that place.
function Twigs.move(branch: Branch, phase: number, power: number, grown: number, aim: Vector2?, pull: number?)
	place(branch, branch.Look.X, branch.Look.Y, branch.Look.Way, phase, power, math.max(grown, 0.01), aim, pull or 0)
end

return Twigs
