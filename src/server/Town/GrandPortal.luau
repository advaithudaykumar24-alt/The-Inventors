--!strict
-- The great portal in town: an old temple of dark stone with a swirl on all four sides, round
-- columns, a two-storey tiled roof, and a crystal on top. Much bigger than the ones at home.
-- On each player's device, Portals paints the swirls, and PortalWorlds adds the lights and fires
-- and colours the banners and crystals like the player's level.
--
-- The frame, the turrets and the roofs are 3D models (Shared/PortalKit). Under them are plain parts
-- that nobody sees, for players to bump into. Without the models, the plain parts are what you see.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PortalKit = require(ReplicatedStorage.Shared.PortalKit)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local addSign = require(script.Parent.addSign)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material

-- Client/PortalWorlds is made for these numbers.
local BLOCK = 2.4 -- how thick the frame is
local COLUMNS, ROWS = 6, 8 -- of those on each side, with the frame
local BASE = 2.4 -- height of the steps
local RECESS = 1.6 -- how deep the swirls sit in the walls

local DARK, DARK_LIGHT = RGB(62, 54, 80), RGB(86, 76, 108)
local STONE, STONE_LIGHT = RGB(132, 124, 140), RGB(160, 152, 164)
local TILE = RGB(94, 66, 130)
local GLAZE = RGB(122, 78, 190) -- the same for the models, whose picture is darker
local BRASS = RGB(196, 154, 82)
local PURPLE, DEEP = RGB(170, 80, 255), RGB(38, 10, 84)

local GrandPortal = {}

-- Returns a part for each side, where its prompt goes. The place is in the middle, on the ground.
function GrandPortal.build(parent: Instance, place: CFrame, text: string): { BasePart }
	local portal = Instance.new("Model")
	portal.Name = "Portal"
	local t = Brush.tool(portal, place, 1, Random.new(9), true)
	local function name(part: BasePart, called: string): BasePart
		part.Name = called
		return part
	end
	local hasModels = PortalKit.isHere()
	local function put(model: string, at: CFrame, size: number?, color: Color3?): BasePart
		return name(PortalKit.put(portal, model, place * at, if size then Vector3.one * size else nil, color), "Frame")
	end
	-- For players to bump into. The model is in front of it.
	local function core(part: BasePart)
		if hasModels then
			part.Transparency = 1
			part.CastShadow = false
		end
	end

	local half, high = COLUMNS * BLOCK / 2, ROWS * BLOCK
	local top = BASE + high

	-- Three wide round steps, worn at the edges.
	for step = 0, 2 do
		local wide = 38 - step * 3.4
		t.Round(V(wide, 0.8, wide), V(0, 0.4 + step * 0.8, 0), if step == 1 then STONE_LIGHT else STONE, "Solid", if step == 2 then M.Cobblestone else M.Slate)
		for index = 1, 9 do
			local turn = A(0, index * 0.7 + step * 1.3, 0)
			if index % 3 == 0 then
				Brush.crack(t, turn * C(0, 0.8 + step * 0.8 + 0.02, wide / 2 - 1.1) * A(PI / 2, 0, 0), 2.2, RGB(70, 64, 76))
			else
				local size = t.Random:NextNumber(0.9, 1.9)
				t.Leaf(V(size * 1.7, size * 0.6, size), turn * C(0, step * 0.8 + 0.1, wide / 2 + 0.1), Brush.vary(t, Brush.Moss))
			end
		end
	end

	-- The walls round a solid middle.
	t.Put(V(half * 2 - 2 * RECESS - 0.4, high, half * 2 - 2 * RECESS - 0.4), V(0, BASE + high / 2, 0), DEEP, "Solid", M.SmoothPlastic)

	local markers: { BasePart } = {}
	for side = 0, 3 do
		local turn = A(0, side * PI / 2, 0)
		local opening = V((COLUMNS - 2) * BLOCK, (ROWS - 2) * BLOCK, 0.4)
		local surface = name(t.Put(opening, turn * C(0, BASE + high / 2, RECESS - half), PURPLE, "Flat", M.SmoothPlastic), "Surface")
		surface.Transparency = 1
		surface:SetAttribute("Grand", side + 1)
		local light = Instance.new("PointLight")
		light.Color = PURPLE
		light.Range = 20
		light.Parent = surface
		CollectionService:AddTag(surface, "PortalSurface")
		table.insert(markers, surface)

		-- The beams above and below the opening, with rounded edges and a brass rim.
		for _, y in { BLOCK / 2, high - BLOCK / 2 } do
			core(t.Put(V(half * 2 - BLOCK * 2, BLOCK, BLOCK - 0.3), turn * C(0, BASE + y, BLOCK / 2 - half + 0.15), DARK, "Solid", M.Slate))
		end
		if hasModels then
			put("Gate", turn)
		else
			Brush.bar(t, (turn * C(-half + BLOCK, top - 0.7, 0.55 - half)).Position, (turn * C(half - BLOCK, top - 0.7, 0.55 - half)).Position, 1.3, DARK_LIGHT, nil, M.Slate)
			for _, x in { -1, 1 } do
				t.Round(V(0.45, opening.Y + 0.6, 0.45), turn * C(x * (opening.X / 2 + 0.1), BASE + high / 2, -half + 0.1), BRASS, nil, M.Metal)
			end
			for _, y in { -1, 1 } do
				local at = BASE + high / 2 + y * (opening.Y / 2 + 0.1)
				Brush.bar(t, (turn * C(-opening.X / 2, at, -half + 0.1)).Position, (turn * C(opening.X / 2, at, -half + 0.1)).Position, 0.45, BRASS, nil, M.Metal)
			end
		end

		-- A great column on the corner.
		local corner = turn * C(half - BLOCK / 2, 0, BLOCK / 2 - half)
		core(t.Round(V(2.9, high, 2.9), corner * C(0, BASE + high / 2, 0), DARK_LIGHT, "Solid", M.Slate))
		if hasModels then
			put("Column", corner * C(0, BASE, 0))
		else
			-- Rings around it: height, thickness and width.
			for index, ring in { V(0.5, 1, 4), V(1.25, 0.5, 3.6), V(1.8, 0.6, 3.4), V(high * 0.5, 0.4, 3.3), V(high - 2.1, 0.5, 3.4), V(high - 1.4, 0.9, 3.7), V(high - 0.5, 0.9, 4.1) } do
				local isBrass = index == 2 or index == 5
				t.Round(V(ring.Z, ring.Y, ring.Z), corner * C(0, BASE + ring.X, 0), if isBrass then BRASS else DARK, nil, if isBrass then M.Metal else M.Slate)
			end
			Brush.crack(t, corner * C(0.2, BASE + 6.4, -1.47), 4, RGB(34, 28, 46))
		end
		Brush.ivy(t, corner * A(0, if side % 2 == 0 then -PI / 2 else PI, 0) * C(0, top - 3, -1.5), 2.2, if side % 2 == 0 then 11 else 6)

		-- A round turret off each corner, with a floating crystal.
		local tower = turn * C(11.4, 0, -11.4)
		core(t.Round(V(4.4, 1, 4.4), tower * C(0, 2.2, 0), DARK, "Solid", M.Slate))
		core(t.Round(V(3.1, 9.6, 3.1), tower * C(0, 6.6, 0), DARK_LIGHT, "Solid", M.Slate))
		if hasModels then
			put("Turret", tower * C(0, 1.7, 0))
			put("TurretRoof", tower * C(0, 1.7, 0), nil, GLAZE)
		else
			t.Round(V(3.6, 0.5, 3.6), tower * C(0, 3.1, 0), BRASS, nil, M.Metal)
			t.Round(V(3.9, 0.9, 3.9), tower * C(0, 11.2, 0), DARK, nil, M.Slate)
			t.Round(V(4.6, 0.4, 4.6), tower * C(0, 11.8, 0), BRASS, nil, M.Metal)
			for index = 0, 6 do -- a pointed roof of round tiles
				local wide = 4.9 * (1 - index / 7) ^ 1.25 + 0.3
				t.Round(V(wide, 0.55, wide), tower * C(0, 12.2 + index * 0.48, 0), TILE:Lerp(Color3.new(), index % 2 * 0.1), nil, M.ClayRoofTiles)
			end
			for window = 0, 2 do
				local pane = tower * A(0, PI * 0.75 + window * PI * 0.5, 0)
				t.Oval(V(1, 2, 0.3), pane * C(0, 8, -1.48), DARK, "Flat", M.Slate)
				t.Oval(V(0.55, 1.35, 0.3), pane * C(0, 7.9, -1.56), Build.Paper, "Glow")
			end
		end
		Brush.moss(t, tower * C(0, 2.7, -2.2), 2.6)
		local crystal = name(t.Oval(V(1.1, 2.6, 1.1), tower * C(0, 18, 0), PURPLE, "Glow"), "WorldGlow")
		crystal.Transparency = 0.1

		-- Cloth banners on the columns beside the opening.
		for _, x in { -1, 1 } do
			local hook = turn * C(x * (half - BLOCK / 2), BASE + 15.1, -half - 0.75)
			if hasModels then
				name(put("Banner", hook, nil, PURPLE), "WorldBanner")
			else
				name(t.Put(V(1.5, 7, 0.14), hook * C(0, -3.6, 0) * A(0.02, 0, 0), PURPLE, "Flat", M.Fabric), "WorldBanner")
				name(t.Round(V(1.5, 0.14, 1.5), hook * C(0, -7.1, 0.07) * A(PI / 2, 0, 0), PURPLE, "Flat", M.Fabric), "WorldBanner")
				Brush.bar(t, (hook * C(-1.1, 0, 0)).Position, (hook * C(1.1, 0, 0)).Position, 0.3, BRASS, "Flat", M.Metal)
			end
		end

		-- The writing, over the front and the back.
		if side % 2 == 0 then
			local board = turn * C(0, top + 2.6, -half - 4)
			t.Put(V(15.6, 4.3, 0.6), board * C(0, 0, 0.3), Build.DarkWood, nil, M.Wood)
			for _, x in { -7.8, 7.8 } do
				t.Round(V(0.8, 5, 0.8), board * C(x, 0, 0.1), BRASS, nil, M.Metal)
			end
			addSign(name(t.Put(V(14.6, 3.4, 0.9), board, PURPLE), "WorldSign"), text)
		end
	end

	-- Two roofs, with a small room between them.
	for side = 0, 3 do
		local turn = A(0, side * PI / 2, 0)
		name(t.Round(V(2.8, 0.3, 2.8), turn * C(0, top + 7.9, -4.05) * A(PI / 2, 0, 0), PURPLE, "Glow"), "WorldGlow")
		if hasModels then
			put("RoofSide", turn * C(0, top - 0.1, 0), nil, GLAZE)
			put("RoomSide", turn * C(0, top + 5, 0))
			put("RoofSide", turn * C(0, top + 9.4, 0), 12.6 / 23, GLAZE)
		else
			t.Round(V(1, 4.6, 1), turn * C(4, top + 7.3, 4), DARK_LIGHT, nil, M.Slate)
			t.Round(V(3.3, 0.2, 3.3), turn * C(0, top + 7.9, -4) * A(PI / 2, 0, 0), BRASS, "Flat", M.Metal)
		end
	end
	if not hasModels then
		Build.templeRoof(t, top - 0.1, 23, 23, TILE, true)
		t.Put(V(8, 4.6, 8), V(0, top + 7.3, 0), DARK, nil, M.Slate)
		Build.templeRoof(t, top + 9.4, 12.6, 12.6, TILE)
	end
	t.Oval(V(1.7, 1.7, 1.7), V(0, top + 14.4, 0), BRASS, nil, M.Metal)

	portal.Parent = parent
	return markers
end

return GrandPortal
