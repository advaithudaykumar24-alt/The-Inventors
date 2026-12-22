--!strict
-- Makes the blocks that heroes are built from. The first block becomes the body.
-- Styles: Neon glows, Metal shines, Flat has no studs, and Face also keeps its colour when a
-- hero has a modifier, so you can still tell who it is. Big blocks get studs by themselves.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)

export type Kit = {
	Block: (size: Vector3, at: Vector3 | CFrame, color: Color3, style: string?) -> BasePart,
	Ball: (diameter: number, at: Vector3 | CFrame, color: Color3, style: string?) -> BasePart,
	Disc: (diameter: number, thickness: number, at: Vector3 | CFrame, color: Color3, style: string?) -> BasePart,
	Spike: (at: CFrame, width: number, length: number, thickness: number, color: Color3, flip: boolean?, style: string?) -> BasePart,
	Spin: (part: BasePart, speed: number, pivot: Vector3, axis: Vector3?) -> (),
}

local STUD_SIZE = 0.9 -- studs look messy on anything narrower than this
local SHADOW_SIZE = 0.8

local Kit = {}

function Kit.new(model: Model, anchored: boolean): Kit
	local function finish(part: BasePart, at: Vector3 | CFrame, color: Color3, style: string?): BasePart
		local size = part.Size
		local middle = size.X + size.Y + size.Z - math.max(size.X, size.Y, size.Z) - math.min(size.X, size.Y, size.Z)
		if style == nil and middle >= STUD_SIZE then
			Studs.apply(part)
		else
			part.Material = if style == "Neon" then Enum.Material.Neon elseif style == "Metal" then Enum.Material.Metal else Enum.Material.Plastic
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
		end
		part.Name = if not model.PrimaryPart then "Body" else style or "Piece"
		part.CFrame = if typeof(at) == "CFrame" then at else CFrame.new(at)
		part.Color = color
		part.Anchored = anchored
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		part.CastShadow = style ~= "Neon" and style ~= "Face" and math.max(size.X, size.Y, size.Z) > SHADOW_SIZE
		part.Parent = model
		if not model.PrimaryPart then
			model.PrimaryPart = part
		end
		return part
	end

	return {
		Block = function(size, at, color, style)
			local part = Instance.new("Part")
			part.Size = size
			return finish(part, at, color, style)
		end,
		Ball = function(diameter, at, color, style)
			local part = Instance.new("Part")
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.one * diameter
			return finish(part, at, color, style or "Flat")
		end,
		-- A round plate that faces forwards.
		Disc = function(diameter, thickness, at, color, style)
			local part = Instance.new("Part")
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(thickness, diameter, diameter)
			local place = if typeof(at) == "CFrame" then at else CFrame.new(at)
			return finish(part, place * CFrame.Angles(0, math.pi / 2, 0), color, style or "Flat")
		end,
		-- A point that grows out of its place along +Y. It leans to +X, or to -X if flipped.
		Spike = function(at, width, length, thickness, color, flip, style)
			local part = Instance.new("WedgePart")
			part.Size = Vector3.new(thickness, length, width)
			local turn = CFrame.Angles(0, if flip then -math.pi / 2 else math.pi / 2, 0)
			return finish(part, at * CFrame.new(0, length / 2, 0) * turn, color, style or "Flat")
		end,
		-- Turns around a point of the hero. HeroEffects does it on each player's device.
		Spin = function(part, speed, pivot, axis)
			part:SetAttribute("Speed", speed)
			part:SetAttribute("Pivot", pivot)
			part:SetAttribute("Axis", axis or Vector3.zAxis)
			part:SetAttribute("Rest", part.CFrame)
			CollectionService:AddTag(part, "HeroSpin")
		end,
	}
end

return Kit
