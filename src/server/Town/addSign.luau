--!strict
-- Puts painted writing on the front (-Z) of a part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SignLook = require(ReplicatedStorage.Shared.SignLook)
local Surfaces = require(ReplicatedStorage.Shared.Surfaces)

return function(part: BasePart, text: string)
	Surfaces.apply(part)
	SignLook.write(part, text)
end
