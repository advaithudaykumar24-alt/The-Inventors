--!strict
-- The PVP portal beside the great portal: a round hole in a giant festival drum, with a throwing star of
-- blades around it. For show only: races aren't in the game yet (#105), so its board says COMING SOON.
--
-- This is only what stands still. Client/RacePortal finds it by the tag RacePortal, fills the hole with a
-- storm and moves the rest by these names: Mouth, Blade and Arrow1 to Arrow3.
--
-- The models are in ReplicatedStorage.ArenaPortalModels, only in the place and not in the repo. Don't delete
-- or rename them. Without them, as in a new test place, there is a much simpler gate of plain parts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local addSign = require(script.Parent.addSign)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material

-- Every model was drawn in studs round a point: most of them round the spot on the ground under the hole. A
-- MeshPart only knows its own middle, so this says how big each is, and how far its middle is from that point.
local MODELS: { [string]: { Size: Vector3, Middle: Vector3 } } = {
	Arrow = { Size = V(3.4255, 0.1800, 2.0134), Middle = V(0.0000, 1.1900, 0.0655) },
	Board = { Size = V(11.0000, 4.4700, 0.5000), Middle = V(0.0000, 18.3500, -1.2000) },
	Cloth = { Size = V(5.5338, 4.0280, 1.2470), Middle = V(2.7669, -2.0140, 0.0328) },
	Drum = { Size = V(16.3796, 16.3796, 5.7800), Middle = V(0.0000, 7.0000, 4.1400) },
	Frame = { Size = V(13.5400, 7.1900, 1.0300), Middle = V(0.0000, 18.3750, -1.2200) },
	Gem = { Size = V(0.8878, 0.8878, 0.2700), Middle = V(0.0000, 0.0000, -0.1350) },
	Lantern = { Size = V(3.1735, 4.8600, 3.6644), Middle = V(0.0000, 2.4300, 0.0000) },
	Line = { Size = V(13.0400, 0.2200, 10.2767), Middle = V(0.0000, 1.1200, -6.4434) },
	Pole = { Size = V(2.0000, 14.5000, 2.0000), Middle = V(0.0000, 7.2500, 0.0000) },
	Ring = { Size = V(18.0921, 20.0000, 3.4954), Middle = V(0.0496, 8.4000, -0.3106) },
	Skin = { Size = V(14.1000, 14.1000, 0.1600), Middle = V(0.0000, 7.0000, 7.0000) },
	Star = { Size = V(24.8000, 24.8000, 0.7200), Middle = V(0.0000, 7.0000, 1.7200) },
	Steps = { Size = V(26.0000, 3.9453, 26.0000), Middle = V(0.0000, 1.4227, -1.5000) },
}
local TURN = A(0, PI, 0) -- Roblox turned the models round when they were uploaded
local NO_SHADOW = { Arrow = true, Gem = true, Line = true, Skin = true }

local AMBER, GEM, PAPER = RGB(255, 150, 46), RGB(150, 16, 22), RGB(255, 206, 130)
local STONE, LACQUER, HOLE = RGB(74, 66, 74), RGB(150, 38, 34), RGB(26, 6, 10)

local FLOOR = 1.1 -- the top of the steps
local MIDDLE = FLOOR + 5.9 -- the middle of the hole
local INNER, OUTER = 6.6, 8.6 -- the ring round the hole. Its lowest part is under the floor, so players walk straight in.
local BACK = 6.7 -- studs from the front of the ring to the back of the drum
local BOARD = 18.35 -- how high the middle of the board is
local BOARD_FRONT = -1.5
local LAMPS, WALLS = 8, 16
local FLAG, LANTERN = V(10.3, FLOOR, -3.2), V(7.4, FLOOR, -9) -- where they stand on the right

-- place is on the ground, and players come from its front.
return function(parent: Instance, place: CFrame)
	local gate = Instance.new("Model")
	gate.Name = "RaceGate"
	gate.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- Client/RacePortal needs all of it at once

	-- A place on the ring. angle 0 is the top, and it goes round like a clock for whoever stands in front.
	local function around(angle: number, radius: number, z: number): CFrame
		return C(0, MIDDLE, z) * A(0, 0, angle) * C(0, radius, 0)
	end

	-- What players bump into and stand on. Nobody sees it, and the camera looks through it.
	local function core(size: Vector3, at: CFrame, shape: Enum.PartType?): Part
		local part = Instance.new("Part")
		part.Name = "Core"
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = place * at
		part.Anchored = true
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Parent = gate
		return part
	end
	local function post(at: Vector3, high: number, wide: number)
		core(V(high, wide, wide), C(at + V(0, high / 2, 0)) * A(0, 0, PI / 2), Enum.PartType.Cylinder)
	end
	post(V(0, -0.65, -1.5), 1.2, 26)
	post(V(0, FLOOR - 0.6, -1.5), 0.6, 23)
	for index = 1, WALLS do -- round the hole, as deep as the drum
		core(V(3.2, OUTER - INNER, BACK + 1.3), around(index / WALLS * 2 * PI, (INNER + OUTER) / 2, BACK / 2 - 0.65))
	end
	core(V(INNER * 2, INNER * 2, 0.4), C(0, MIDDLE, 1.5)) -- nobody can walk further in than the ring
	for _, side in { -1, 1 } do
		post(FLAG * V(side, 1, 1), 14, 0.9)
		post(LANTERN * V(side, 1, 1), 4.6, 2.2)
	end
	local mouth = core(V(1, 1, 1), C(0, MIDDLE, 0))
	mouth.Name = "Mouth"
	mouth.CanCollide, mouth.CanQuery = false, false
	gate.PrimaryPart = mouth

	local models = ReplicatedStorage:FindFirstChild("ArenaPortalModels")
	local function put(name: string, at: CFrame, called: string?): BasePart
		local part = (models :: any)[name]:Clone() :: BasePart
		part.Name = called or name
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CastShadow = not NO_SHADOW[name]
		part.Size = MODELS[name].Size
		part.CFrame = place * at * C(MODELS[name].Middle) * TURN
		part.Parent = gate
		return part
	end

	local t = Brush.tool(gate, place, 1, Random.new(5), false)
	if models then
		for _, name in { "Ring", "Drum", "Skin", "Board", "Frame", "Steps", "Line" } do
			put(name, C())
		end
		put("Star", C(), "Blade")
		for index = 1, 3 do -- they lead in, and Client/RacePortal lights them up
			local arrow = put("Arrow", C(0, 0, -12.4 + index * 2.1), `Arrow{index}`)
			arrow.Material, arrow.Color = M.Neon, AMBER
		end
		for index = 1, LAMPS do -- dark, up one side and down the other. Races will light them.
			local gem = put("Gem", around((index - (LAMPS + 1) / 2) * PI / 5, 7.55, -1.52), `Lamp{index}`)
			gem.Material, gem.Color, gem.Reflectance = M.Glass, GEM, 0.12
		end
		for _, side in { -1, 1 } do
			local pole = C(FLAG * V(side, 1, 1))
			put("Pole", pole)
			put("Cloth", pole * C(side * 0.2, 12.3, 0) * A(0, if side > 0 then 0 else PI, 0))
			local lantern = C(LANTERN * V(side, 1, 1))
			put("Lantern", lantern)
			Brush.light(t.Oval(V(0.95, 0.95, 0.95), lantern * C(0, 2.92, 0), PAPER, "Glow"), 11)
		end
	else
		t.Round(V(26, 1.2, 26), V(0, -0.06, -1.5), Build.Stone, nil, M.Slate)
		t.Round(V(23, 0.6, 23), V(0, FLOOR - 0.31, -1.5), Build.Stone, nil, M.Cobblestone)
		for index = 1, 20 do
			local angle = index / 20 * 2 * PI
			t.Put(V(2.6, OUTER - INNER, 2.6), around(angle, (INNER + OUTER) / 2, 0), Brush.vary(t, STONE), nil, M.Slate)
			t.Put(V(2.5, 1, 5.4), around(angle, INNER + 0.6, 3.9), Brush.vary(t, LACQUER), nil, M.Wood)
			t.Wedge(V(0.36, 3.6, 3.2), around(angle, OUTER + 1.2, 1.5) * A(0, PI / 2, 0), STONE, "Flat", M.Metal).Name = "Blade"
		end
		t.Put(V(INNER * 2, INNER * 2, 0.4), V(0, MIDDLE, BACK), HOLE, "Flat", M.SmoothPlastic)
		t.Put(V(11, 4.5, 0.5), V(0, BOARD, -1.2), LACQUER, nil, M.Wood)
		for _, side in { -1, 1 } do
			t.Round(V(0.4, 6, 0.4), V(side * 4.5, 14.5, -0.8), Build.DarkWood, nil, M.Wood)
			t.Round(V(0.4, 14, 0.4), C(FLAG * V(side, 1, 1)) * C(0, 7, 0), Build.DarkWood, nil, M.Wood)
			Build.stoneLantern(Brush.inside(t, C(LANTERN * V(side, 1, 1)), 0.8))
		end
	end

	-- The writing is on clear plates in front of the board.
	local title = core(V(9.4, 2.3, 0.05), C(0, BOARD + 0.74, BOARD_FRONT))
	local status = core(V(9.4, 1.05, 0.05), C(0, BOARD - 1.46, BOARD_FRONT))
	title.Name, status.Name = "Title", "Status"
	title.Color, status.Color = LACQUER, LACQUER -- the letters go by this
	title.CanCollide, status.CanCollide = false, false
	addSign(title, "PVP")
	addSign(status, "COMING SOON")

	gate:AddTag("RacePortal")
	gate.Parent = parent
end
