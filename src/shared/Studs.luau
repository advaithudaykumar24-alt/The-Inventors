--!strict
-- The game's building style: classic plastic bricks with studs. Use this on every part of the
-- world, so everything matches. Studs only show on blocks and wedges, not balls or cylinders.

local Studs = {}

local FACES = { "Top", "Bottom", "Left", "Right", "Front", "Back" }

-- smoothFace is a side to leave flat, such as one with writing on it.
function Studs.apply(part: BasePart, smoothFace: Enum.NormalId?)
	part.Material = Enum.Material.Plastic
	for _, face in FACES do
		local smooth = smoothFace and smoothFace.Name == face
		;(part :: any)[face .. "Surface"] = if smooth then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
	end
end

return Studs
