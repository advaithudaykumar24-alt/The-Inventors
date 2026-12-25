--!strict
-- Turns the numbers of a Layout into parts. Only what is made here is solid: whatever a look draws around it is
-- walk-through, so players never bump into something they can't see, or stand where nobody planned it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Surfaces = require(ReplicatedStorage.Shared.Surfaces)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Draw = require(script.Parent.Draw)
local Layout = require(script.Parent.Layout)

type Piece = Layout.Piece
type Tool = Brush.Tool

local V, C = Vector3.new, CFrame.new
local M = Enum.Material

local PLANK_THICK = 1.2
local FENCE_HIGH = 3.2
local BEAM_ABOVE, BEAM_THICK = 3.8, 0.8 -- players slide under it, or jump over it
local LINE_THICK = 0.3
local GROUND = 44 -- studs below the start, about where the land is
-- What a moving platform is called in CourseWorlds.
local MOVING = { Raft = "Slide", Blink = "Vanish", Clock = "Spinner" }

local Pieces = {}

local function part(folder: Instance, name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material, new: BasePart?): BasePart
	local made: BasePart = new or Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.Size = size
	made.CFrame = at
	made.Color = color
	Surfaces.apply(made, material)
	made.Parent = folder
	return made
end

-- Solid, but drawn by the look.
local function solid(folder: Instance, name: string, size: Vector3, at: CFrame): BasePart
	local made = part(folder, name, size, at, Color3.new(1, 1, 1), M.SmoothPlastic)
	made.Transparency = 1
	made.CastShadow = false
	return made
end

-- What only a tag makes special: a bar, a line or a pad.
local function tag(item: BasePart, name: string, isSolid: boolean)
	item.CanCollide, item.CanQuery, item.CanTouch = isSolid, isSolid, false
	CollectionService:AddTag(item, name)
end

-- Something to land on. Client/WorldEffects plays a burst there, and Client/EventEffects makes it icy.
local function ground(item: BasePart)
	CollectionService:AddTag(item, "Rooftop")
end

-- For Simulation/CourseMotion.
local function move(item: BasePart, motion: string, piece: Piece)
	item:SetAttribute("Motion", motion)
	item:SetAttribute("Home", item.CFrame)
	item:SetAttribute("Color", item.Color)
	item:SetAttribute("Period", piece.Period or 4)
	item:SetAttribute("Phase", piece.Phase or 0)
	item:SetAttribute("Distance", piece.Slide or 0)
	CollectionService:AddTag(item, "MovingPart")
end

-- Builds everything in a layout. start is the middle of the island's front edge. dress draws a moving platform.
function Pieces.build(parent: Instance, start: Vector3, layout: Layout.Layout, look: Draw.Look, seed: number, dress: (folder: Instance, platform: BasePart, index: number, kind: string) -> ())
	local function at(x: number, up: number, along: number): CFrame
		return C(start.X + x, start.Y + up, start.Z - along)
	end
	for index, piece in layout.Pieces do
		local folder = Instance.new("Folder")
		folder.Name = piece.Kind
		local random = Random.new(seed * 1000 + index)
		local wide, long, up = piece.Wide, piece.Long, piece.Up
		local top = at(piece.X, up, piece.Along + long / 2) -- the middle of what begins at Along
		local wall = look.Walls[index % #look.Walls + 1]
		local function tool(place: CFrame): Tool
			return Brush.tool(folder, place, 1, random, false)
		end

		if piece.Kind == "Roof" or piece.Kind == "Hub" then
			local size = V(wide, math.max(look.Tall, piece.Tall or 0), long)
			local house = part(folder, "Roof", size, top * C(0, -size.Y / 2, 0), wall, look.WallMaterial)
			Brush.gloom(house)
			ground(house)
			look.Roof(tool(top), size, index, piece.Kind)
		elseif piece.Kind == "Plank" then
			local size = V(wide, PLANK_THICK, long)
			ground(part(folder, "Plank", size, top * C(0, -PLANK_THICK / 2, 0), wall, M.WoodPlanks))
			look.Roof(tool(top), size, index, "Plank")
		elseif piece.Kind == "Slope" then
			-- A ramp that is tall at its +Z end, where players come from, on top of a house.
			local fall = up - (piece.ToUp :: number)
			local low = top * C(0, -fall, 0)
			ground(part(folder, "Slope", V(wide, fall, long), top * C(0, -fall / 2, 0), wall, look.WallMaterial, Instance.new("WedgePart")))
			local size = V(wide, look.Tall - fall, long)
			Brush.gloom(part(folder, "Roof", size, low * C(0, -size.Y / 2, 0), wall, look.WallMaterial))
			look.Slope(tool(low), V(wide, fall, long), index)
		elseif piece.Kind == "Fence" then
			local size = V(wide, FENCE_HIGH, long)
			local place = at(piece.X, up + FENCE_HIGH, piece.Along)
			solid(folder, "Fence", size, place * C(0, -FENCE_HIGH / 2, 0))
			look.Fence(tool(place), size, index)
		elseif piece.Kind == "Block" then
			local size = V(wide, piece.High :: number, long)
			local place = at(piece.X, up + size.Y, piece.Along)
			solid(folder, "Block", size, place * C(0, -size.Y / 2, 0))
			look.Block(tool(place), size, index)
		elseif piece.Kind == "Beam" then
			local size = V(wide, BEAM_THICK, long)
			local place = at(piece.X, up + BEAM_ABOVE + BEAM_THICK, piece.Along)
			solid(folder, "Beam", size, place * C(0, -BEAM_THICK / 2, 0))
			look.Beam(tool(place), size, index, BEAM_ABOVE)
		elseif piece.Kind == "Panel" then
			local size = V(wide, piece.High :: number, long)
			solid(folder, "Panel", size, top * C(0, -size.Y / 2, 0))
			look.Panel(tool(top), size, index, piece.Side :: number, -Layout.PanelHigh)
		elseif piece.Kind == "Bar" then
			local place = at(piece.X, up, piece.Along)
			local bar = part(folder, "Bar", V(wide, long, long), place, look.Sign, M.Metal)
			Surfaces.glow(bar)
			tag(bar, "SwingBar", false)
			look.Bar(tool(place), wide, index, up + GROUND)
		elseif piece.Kind == "Line" then
			local from = at(piece.X, up, piece.Along)
			local to = at(piece.ToX :: number, piece.ToUp :: number, piece.ToAlong :: number)
			local way = to.Position - from.Position
			local line = part(folder, "Line", V(LINE_THICK, LINE_THICK, way.Magnitude), CFrame.lookAt((from.Position + to.Position) / 2, to.Position), look.Sign, M.Fabric)
			Surfaces.glow(line)
			tag(line, "Zipline", false)
			look.Line(tool(from), way, index, Layout.LineAbove)
		elseif piece.Kind == "Pad" then
			local thick = if piece.Floats then 1 else 0.7
			local size = V(wide, thick, long)
			local place = at(piece.X, up, piece.Along)
			tag(solid(folder, "Pad", size, place * C(0, -thick / 2, 0)), "Bounce", true)
			look.Pad(tool(place), size, index, if piece.Floats then up + GROUND else nil)
		elseif piece.Kind == "Mark" then
			-- Arrows on the roof that point at the next move.
			local t = tool(at(piece.X, up + 0.04, piece.Along))
			for arrow = -1, 1 do
				Draw.arrow(t, C(0, 0, -arrow * 1.7), wide * 0.62, look.Sign)
			end
		else -- a platform that moves, or one with something that turns on it
			local kind = MOVING[piece.Kind]
			local platform = part(folder, piece.Kind, V(wide, 2, long), top * C(0, -1, 0), wall, look.WallMaterial)
			ground(platform)
			dress(folder, platform, index, kind)
			if kind == "Spinner" then
				local turning = part(folder, "Spinner", V(math.min(wide, long) - 1, 2.5, 1), top * C(0, 1.25, 0), look.Sign, M.Metal)
				move(turning, "Spin", piece)
			else
				move(platform, kind, piece)
			end
		end
		folder.Parent = parent
	end
end

return Pieces
