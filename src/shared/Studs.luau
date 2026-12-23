--!strict
-- The old building style. The team dropped the studs, so this only passes parts on to Surfaces,
-- which gives the world its look now. It is kept so that branches made before the change still
-- work. Use Surfaces in new code.

local Surfaces = require(script.Parent.Surfaces)

local Studs = {}

function Studs.apply(part: BasePart, _smoothFace: Enum.NormalId?)
	Surfaces.apply(part)
end

return Studs
