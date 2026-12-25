--!strict
-- Builds the parkour routes of the Ninja Village (World 1). Where everything stands is in Shared/VillageRoutes,
-- and what the small things look like in Look. MapBuilder uses it.
--
-- The houses are Crisp1237's models, in other sizes and colours. The start roof, the finish and the walls beside
-- the course are still built by VillageCourse. To bring back its own roofs, the first routes, set On to false in
-- Shared/VillageSize.
--
-- Only invisible parts are solid, and everything players see is walk-through, so the camera never gets stuck.
-- The solid parts are called Roof, like in VillageCourse. Bars and ropes have a tag for Simulation/Parkour.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VillageData = require(ReplicatedStorage.Shared.VillageData)
local VillageRoutes = require(ReplicatedStorage.Shared.VillageRoutes)
local VillageSize = require(ReplicatedStorage.Shared.VillageSize)
local VillageCourse = require(script.Parent.VillageCourse)
local Look = require(script.Look)

type Piece = VillageRoutes.Piece

local V, C = Vector3.new, CFrame.new
local rgb = Color3.fromRGB

local BOTTOM = 28 -- how high the solid walls of houses begin. Players who are lower have fallen
local FENCE_HIGH = 3.2
local BEAM_ABOVE, BEAM_THICK = 3.8, 0.8 -- players slide under it, or jump over it
local BRIDGE_THICK = 1.2
local WALL_DEEP = 9 -- the houses behind a wall to run along
local MARKET = 64 -- how wide the big market roof is

-- The solid part of the roof of each model, and of its walls, as wide and as long as it is made.
local MODELS: { [string]: { Roof: Vector3, Walls: Vector3 } } = {
	Deck = { Roof = V(14, 0, 14), Walls = V(14, 0, 14) },
	M1 = { Roof = V(17, 0, 15.56), Walls = V(14, 0, 12.6) },
	M5 = { Roof = V(16, 0, 14.52), Walls = V(13, 0, 11.6) },
	Q1 = { Roof = V(17, 0, 14.82), Walls = V(14, 0, 11.8) },
	Q5 = { Roof = V(17, 0, 13.84), Walls = V(14, 0, 10.8) },
	CrossAL = { Roof = V(7.4, 0, 7.4), Walls = V(4.6, 0, 4.6) },
	CrossZR = { Roof = V(7.4, 0, 7.4), Walls = V(4.6, 0, 4.6) },
	Hub = { Roof = V(64, 0, 28), Walls = V(61, 0, 25) },
}
local TILED, TOWERS = { "M1", "Q5", "M5", "Q1" }, { "CrossAL", "CrossZR" }

-- The colours of the models are multiplied by these.
local TINTS = {
	rgb(170, 168, 172), rgb(214, 158, 140), rgb(156, 166, 214), rgb(216, 190, 158), rgb(202, 144, 176),
	rgb(144, 198, 204), rgb(212, 204, 194), rgb(176, 128, 112),
}

local VillageRoofs = {}

local function getModels(): any
	return (ReplicatedStorage :: any).NinjaVillageModels
end

-- One of the models. at is the middle of its roof, as high as the edge.
local function place(parent: Instance, model: string, name: string, at: CFrame, scale: Vector3, isSolid: boolean, tint: Color3?)
	local info = VillageData.Models[model]
	local part = getModels()[model]:Clone() :: MeshPart
	part.Name = name
	part.Anchored = true
	part.Size = info.Size * scale
	part.CFrame = at * C(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
	part.CanCollide, part.CanQuery, part.CanTouch = isSolid, isSolid, false
	part.CastShadow = not isSolid
	part.Transparency = if isSolid then 1 else 0
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	if tint and surface then
		surface.Color = tint
	end
	part.Parent = parent
end

-- An invisible shape that players stand on or run into. at is the middle of its top.
local function solid(parent: Instance, size: Vector3, at: CFrame, shape: BasePart?): BasePart
	local part: BasePart = shape or Instance.new("Part")
	part.Name = "Roof"
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanTouch = false
	part.Size = size
	part.CFrame = at * C(0, -size.Y / 2, 0)
	part.Parent = parent
	return part
end

-- A house whose roof is exactly this wide and long. Flat ones are solid from top to bottom, and tiled ones have
-- a solid roof on slightly smaller walls.
local function house(parent: Instance, model: string, at: CFrame, wide: number, long: number, tint: Color3?, isTurned: boolean?)
	local info = MODELS[model]
	local scale = V(wide / info.Roof.X, 1, long / info.Roof.Z)
	local frame = if isTurned then at * CFrame.Angles(0, math.pi, 0) else at
	place(parent, model, "House", frame, scale, false, tint)
	local solids = VillageData.Solids[model]
	for _, name in solids or {} do
		place(parent, name, "Roof", frame, scale, true)
	end
	local under = if solids then 0.5 else 0
	local walls = info.Walls * scale
	solid(parent, V(walls.X, math.max(at.Y - under - BOTTOM, 2), walls.Z), at * C(0, -under, 0))
end

-- A bar or a rope: only its tag makes it special. Look draws the rest.
local function mark(part: BasePart, tag: string, color: Color3, isSolid: boolean)
	part.CanCollide, part.CanQuery, part.CanTouch = isSolid, isSolid, false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	CollectionService:AddTag(part, tag)
end

function VillageRoofs.isOn(): boolean
	return VillageRoutes.On
end

-- start is the middle of the island's front edge. Returns how far away the finish begins, and how much higher it
-- is, like VillageCourse.build.
function VillageRoofs.build(folder: Instance, start: Vector3, stage: number): (number, number)
	local finish, finishUp = VillageCourse.build(folder, start, stage, VillageSize)

	local extras = Instance.new("Folder") -- LowGraphics hides what is in it
	extras.Name = "World"
	local function at(x: number, up: number, along: number): CFrame
		return C(start.X + x, start.Y + up, start.Z - along)
	end
	local function getTint(index: number): Color3
		return TINTS[(index * 3 + stage) % #TINTS + 1]
	end

	for index, piece in VillageRoutes.get(stage).Pieces do
		local kind, x, up, along, wide, long = piece.Kind, piece.X, piece.Up, piece.Along, piece.Wide, piece.Long
		local top = at(x, up, along + long / 2) -- the middle of what begins at Along
		local isInAlley = piece.Route == "Alley"
		local function tool(base: CFrame): Look.Tool
			return Look.tool(folder, extras, base)
		end

		if kind == "Deck" then
			house(folder, "Deck", top, wide, long, getTint(index), index % 2 == 0)
			if wide > 9 then
				-- At an outer corner, where nobody has to run.
				local side = if x == 0 then (if index % 2 == 0 then 1 else -1) else math.sign(x)
				Look.thing(tool(at(x + side * (wide / 2 - 1), up, along + long - 1.6)), index)
			end
		elseif kind == "Terrace" then
			local count = math.round(wide / 16)
			local each = wide / count
			for part = 1, count do
				house(folder, "Deck", top * C((part - 0.5 - count / 2) * each, 0, 0), each, long, getTint(index + part), part % 2 == 0)
			end
			-- In the middle between two routes, at the first and the last edge: nobody runs there, and they are never
			-- in front of the camera.
			for side = -1, 1, 2 do
				for edge = -1, 1, 2 do
					Look.lamp(tool(top * C(side * 23, 0, edge * (long / 2 - 1.4))))
				end
			end
		elseif kind == "Market" then
			-- The market in the middle, with flat roofs on both sides of it.
			local beside = (wide - MARKET) / 4
			house(folder, "Hub", top, MARKET, long)
			for part = 0, 3 do
				local x2 = (if part < 2 then -1 else 1) * (MARKET / 2 + (part % 2 + 0.5) * beside)
				house(folder, "Deck", top * C(x2, 0, 0), beside, long, getTint(index + part), part % 2 == 0)
			end
		elseif kind == "Tiles" then
			house(folder, TILED[index % #TILED + 1], top, wide, long, getTint(index))
		elseif kind == "Tower" then
			house(folder, TOWERS[index % #TOWERS + 1], top, wide, long, nil)
		elseif kind == "Bridge" then
			solid(folder, V(wide, BRIDGE_THICK, long), top)
			Look.bridge(tool(at(x, up, along)), wide, long)
		elseif kind == "Plank" then
			solid(folder, V(wide, BRIDGE_THICK, long), top)
			Look.plank(tool(at(x, up, along)), wide, long)
		elseif kind == "Slope" then
			local fall = up - (piece.ToUp :: number)
			solid(folder, V(wide, fall, long), top, Instance.new("WedgePart"))
			-- The wall below the slanted roof, and two houses under it.
			local wedge = Instance.new("WedgePart")
			wedge.Name = "Look"
			wedge.Anchored = true
			wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = false, false, false
			wedge.Material = Enum.Material.SmoothPlastic
			wedge.Color = rgb(196, 178, 150)
			wedge.Size = V(wide - 0.8, fall, long)
			wedge.CFrame = top * C(0, -fall / 2 - 0.1, 0)
			wedge.Parent = folder
			for part = 0, 1 do
				house(folder, "Deck", at(x, up - fall, along + long * (part * 0.5 + 0.25)), wide, long / 2, getTint(index + part), part == 1)
			end
			Look.slope(tool(at(x, up, along)), wide, long, fall, index)
		elseif kind == "Fence" then
			local rail = solid(folder, V(wide, FENCE_HIGH, long), at(x, up + FENCE_HIGH, along))
			if not piece.Route then
				rail:SetAttribute("NoParkour", true) -- at a gorge, where nobody should jump over it by accident
			end
			Look.fence(tool(at(x, up, along)), wide, FENCE_HIGH)
		elseif kind == "Block" then
			local size = V(wide, piece.High :: number, long)
			solid(folder, size, at(x, up + size.Y, along))
			Look.block(tool(at(x, up, along)), size, index)
		elseif kind == "Beam" then
			solid(folder, V(wide, BEAM_THICK, long), at(x, up + BEAM_ABOVE + BEAM_THICK, along))
			Look.beam(tool(at(x, up, along)), wide, BEAM_ABOVE, BEAM_THICK)
		elseif kind == "Panel" then
			local high, side = piece.High :: number, piece.Side :: number
			solid(folder, V(wide, high, long), top)
			-- On the outside of the course the wall belongs to tall houses. In an alley it stands on its own posts.
			local isOutside = not isInAlley and side == math.sign(x)
			if isOutside then
				local count = math.max(math.round(long / 13), 1)
				for part = 1, count do
					local lower = part % 2 * 1.2
					house(folder, "Deck", at(x + side * (wide / 2 + WALL_DEEP / 2 - 0.3), up - lower, along + (part - 0.5) * long / count), WALL_DEEP, long / count - 0.3, getTint(index + part), side < 0)
				end
			end
			local above = VillageRoutes.PanelHigh
			Look.panel(tool(at(x, up - above, along)), long, above - high, above, wide, side, index, isOutside)
		elseif kind == "Bar" then
			local bar = Instance.new("Part")
			bar.Name = "Bar"
			bar.Anchored = true
			bar.Size = V(wide, long, long)
			bar.CFrame = at(x, up, along)
			mark(bar, "SwingBar", rgb(190, 168, 92), false)
			bar.Parent = folder
			Look.bar(tool(bar.CFrame), wide, isInAlley)
		elseif kind == "Line" then
			local from = at(x, up, along)
			local to = at(piece.ToX :: number, piece.ToUp :: number, piece.ToAlong :: number)
			local way = to.Position - from.Position
			local rope = Instance.new("Part")
			rope.Name = "Rope"
			rope.Anchored = true
			rope.Size = V(wide, wide, way.Magnitude)
			rope.CFrame = CFrame.lookAt((from.Position + to.Position) / 2, to.Position)
			mark(rope, "Zipline", rgb(236, 220, 186), false)
			rope.Parent = folder
			Look.line(tool(from), way, VillageRoutes.LineAbove)
		elseif kind == "Pad" then
			local floats = piece.Floats == true
			local thick = if floats then 1 else 0.7
			-- On a roof the solid part is almost level with it. At a step, runners lost their speed and hardly flew.
			local pad = if floats then solid(folder, V(wide, thick, long), at(x, up, along)) else solid(folder, V(wide, 0.2, long), at(x, up - 0.5, along))
			CollectionService:AddTag(pad, "Bounce")
			Look.pad(tool(at(x, up, along)), wide, thick, floats)
		elseif kind == "Seals" then
			local spots = piece.Spots :: { Vector3 }
			local seen = {}
			for number, spot in spots do
				seen[number] = V(spot.X - x, spot.Y - up, spot.Z - along)
			end
			Look.seals(tool(at(x, up, along)), seen, VillageRoutes.Dive)
			VillageRoofs.addSeals(folder, piece, function(spot: Vector3): Vector3
				return at(spot.X, spot.Y, spot.Z).Position
			end)
		elseif kind == "Gate" then
			local feet = VillageRoutes.Feet
			local gate = Instance.new("Part")
			gate.Name = "Gate"
			gate.Anchored = true
			gate.Transparency = 1
			gate.CastShadow = false
			gate.CanCollide, gate.CanQuery, gate.CanTouch = false, false, false
			gate.Size = V(wide, 10, 1)
			gate.CFrame = at(x, up + 5, along)
			gate:SetAttribute("From", at(x, up + feet, along).Position)
			gate:SetAttribute("To", at(piece.ToX :: number, (piece.ToUp :: number) + feet, piece.ToAlong :: number).Position)
			gate:SetAttribute("High", piece.High)
			gate:SetAttribute("Seconds", piece.Time)
			gate:SetAttribute("Wide", wide)
			gate:SetAttribute("Keys", piece.Keys)
			CollectionService:AddTag(gate, "GreatLeap")
			gate.Parent = folder
			Look.gate(tool(at(x, up, along)), wide)
			Look.target(tool(at(piece.ToX :: number, piece.ToUp :: number, piece.ToAlong :: number)))
		elseif kind == "Mark" then
			Look.mark(tool(at(x, up, along)), wide, long)
		end
	end
	extras.Parent = folder
	return finish, finishUp
end

-- What Simulation/Parkour needs to know about the quick time event, on an invisible part at its first seal.
function VillageRoofs.addSeals(folder: Instance, piece: Piece, getPlace: (spot: Vector3) -> Vector3)
	local spots = piece.Spots :: { Vector3 }
	local part = Instance.new("Part")
	part.Name = "Seals"
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Size = Vector3.one
	part.Position = getPlace(spots[1])
	for number, spot in spots do
		part:SetAttribute(`Spot{number}`, getPlace(spot))
	end
	part:SetAttribute("Exit", getPlace(piece.Exit :: Vector3))
	part:SetAttribute("Seconds", piece.Time)
	part:SetAttribute("Keys", piece.Keys)
	CollectionService:AddTag(part, "SealChain")
	part.Parent = folder
end

return VillageRoofs
