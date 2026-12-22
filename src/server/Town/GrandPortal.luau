--!strict
-- The great portal in town: a square temple of dark blocks on a stepped base, with a swirl on
-- all four sides, a two-storey roof, and a crystal on top. Much bigger than the ones at home.
-- On each player's device, Portals paints the swirls, and PortalWorlds adds the lights and fires
-- and colours the banners and crystals like the player's level.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)
local addSign = require(script.Parent.addSign)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

-- Client/PortalWorlds is made for these numbers.
local BLOCK = 2.4
local COLUMNS, ROWS = 6, 8 -- blocks on each side, with the frame
local BASE = 2.4 -- height of the steps
local RECESS = 1.6 -- how deep the swirls sit in the walls

local OBSIDIAN = { RGB(40, 30, 62), RGB(58, 43, 88) }
local DARK, STONE, STONE_LIGHT = RGB(28, 20, 46), RGB(96, 84, 128), RGB(128, 114, 164)
local ROOF, ROOF_LIGHT = RGB(112, 44, 176), RGB(146, 66, 214)
local GOLD = RGB(235, 172, 60)
local PURPLE, DEEP = RGB(170, 80, 255), RGB(38, 10, 84)

local GrandPortal = {}

-- Returns a part for each side, where its prompt goes. The place is in the middle, on the ground.
function GrandPortal.build(parent: Instance, place: CFrame, text: string): { BasePart }
	local portal = Instance.new("Model")
	portal.Name = "Portal"

	local function put(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.CFrame = place * at
		part.Color = color
		Studs.apply(part)
		if material then
			part.Material = material
		end
		part.Parent = portal
		return part
	end

	local half, high = COLUMNS * BLOCK / 2, ROWS * BLOCK
	local top = BASE + high

	-- Three wide steps all the way round.
	for step = 0, 2 do
		local wide = 27 - step * 3.6
		put("Step", V(wide, 0.8, wide), C(0, 0.4 + step * 0.8, 0), if step == 1 then STONE_LIGHT else STONE)
	end

	-- The walls, block by block, round a solid middle.
	put("Core", V(half * 2 - 2 * RECESS - 0.4, high, half * 2 - 2 * RECESS - 0.4), C(0, BASE + high / 2, 0), DEEP, Enum.Material.SmoothPlastic)
	for column = 1, COLUMNS do
		for depth = 1, COLUMNS do
			local sides = (if column == 1 or column == COLUMNS then 1 else 0) + (if depth == 1 or depth == COLUMNS then 1 else 0)
			for row = 1, ROWS do
				if sides == 2 or (sides == 1 and (row == 1 or row == ROWS)) then
					local at = C((column - 0.5) * BLOCK - half, BASE + (row - 0.5) * BLOCK, (depth - 0.5) * BLOCK - half)
					put("GrandBlock", Vector3.one * BLOCK, at, OBSIDIAN[(column + depth + row) % 2 + 1])
				end
			end
		end
	end

	local markers: { BasePart } = {}
	for side = 0, 3 do
		local turn = A(0, side * math.pi / 2, 0)
		local opening = V((COLUMNS - 2) * BLOCK, (ROWS - 2) * BLOCK, 0.4)
		local surface = put("Surface", opening, turn * C(0, BASE + high / 2, RECESS - half), PURPLE)
		surface.Transparency = 1
		surface.CanCollide = false
		surface:SetAttribute("Grand", side + 1)
		local light = Instance.new("PointLight")
		light.Color = PURPLE
		light.Range = 20
		light.Parent = surface
		CollectionService:AddTag(surface, "PortalSurface")
		table.insert(markers, surface)

		-- A golden rim round the opening, and golden feet and caps on the corners.
		for _, x in { -1, 1 } do
			put("Rim", V(0.4, opening.Y + 0.8, 0.5), turn * C(x * (opening.X / 2 + 0.2), BASE + high / 2, -half - 0.1), GOLD)
		end
		for _, y in { -1, 1 } do
			put("Rim", V(opening.X, 0.4, 0.5), turn * C(0, BASE + high / 2 + y * (opening.Y / 2 + 0.2), -half - 0.1), GOLD)
		end
		local corner = turn * C(half - BLOCK / 2, 0, BLOCK / 2 - half)
		put("Foot", V(3.6, 1.2, 3.6), corner * C(0, BASE + 0.6, 0), DARK)
		put("Foot", V(3.1, 0.4, 3.1), corner * C(0, BASE + 1.4, 0), GOLD)
		put("Cap", V(3.3, 0.8, 3.3), corner * C(0, top - 0.4, 0), GOLD)

		-- A pointed tower off each corner, joined to the roof by an arm, with a floating crystal.
		local tower = turn * C(11.4, 0, -11.4)
		for index, wide in { 3.4, 2.8, 2.4, 2, 1.5 } do
			put("Tower", V(wide, 3, wide), tower * C(0, index * 3 - 1.5, 0), OBSIDIAN[index % 2 + 1])
		end
		put("Tower", V(3.8, 0.7, 3.8), tower * C(0, 3.1, 0), GOLD)
		put("Tower", V(2.4, 0.6, 2.4), tower * C(0, 12.1, 0), GOLD)
		local crystal = put("WorldGlow", V(1.5, 1.5, 1.5), tower * C(0, 17.2, 0) * A(math.rad(45), 0, math.rad(35)), PURPLE, Enum.Material.Neon)
		crystal.CanCollide = false
		-- Banners on the walls beside the opening.
		for _, x in { -1, 1 } do
			local banner = put("WorldBanner", V(1.5, 7, 0.25), turn * C(x * (half - BLOCK / 2), BASE + 11.5, -half - 0.3), PURPLE)
			banner.CanCollide = false
			put("BannerEnd", V(1.9, 0.35, 0.45), turn * C(x * (half - BLOCK / 2), BASE + 15.1, -half - 0.35), GOLD).CanCollide = false
		end

		-- The writing, over the front and the back.
		if side % 2 == 0 then
			put("SignEdge", V(15.4, 4.2, 0.8), turn * C(0, top + 2.6, -half - 1.7), GOLD)
			addSign(put("WorldSign", V(14.6, 3.4, 1), turn * C(0, top + 2.6, -half - 1.9), PURPLE), text)
		end
		-- The roof's corners turn up.
		for storey, reach in { 10.4, 7.2 } do
			local height = if storey == 1 then top + 1.2 else top + 8.6
			for index = 0, 2 do
				put("RoofCorner", V(2 - index * 0.4, 0.9, 2 - index * 0.4), turn * C(reach + index * 0.8, height + index * 0.7, -reach - index * 0.8), if index == 2 then GOLD else ROOF_LIGHT)
			end
		end
	end

	-- Two roofs, with a small room between them.
	for index, wide in { 21.6, 18, 14.4 } do
		put("Roof", V(wide, 0.9, wide), C(0, top - 0.05 + index * 0.9, 0), if index == 2 then ROOF_LIGHT else ROOF)
	end
	put("Room", V(9.6, 4.8, 9.6), C(0, top + 5.4, 0), OBSIDIAN[1])
	for side = 0, 3 do
		put("WorldGlow", V(3, 3, 0.3), A(0, side * math.pi / 2, 0) * C(0, top + 5.6, -4.85), PURPLE, Enum.Material.Neon)
	end
	for index, wide in { 15, 11.4, 7.8, 4.2 } do
		put("Roof", V(wide, 0.9, wide), C(0, top + 7.4 + index * 0.9, 0), if index % 2 == 0 then ROOF_LIGHT else ROOF)
	end
	put("Spire", V(2.4, 1.8, 2.4), C(0, top + 12.3, 0), GOLD)

	portal.Parent = parent
	return markers
end

return GrandPortal
