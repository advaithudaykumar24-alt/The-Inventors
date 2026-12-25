--!strict
-- The 3D models of the portals and their fires. Town/GrandPortal and Town/IslandPortal build the
-- frames with them, and Client/PortalWorlds the bowls of fire.
--
-- The models are in ReplicatedStorage.PortalModels, only in the place and not in the repo. Don't
-- delete or rename them. Without them, as in a new test place, everything is built from plain parts.
--
-- Fire is a row of models, Bowl01 to Bowl08, each a moment of the same flames. Only one shows at a time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

-- Every model was drawn in studs round a point, such as the foot of a column. A MeshPart only knows its
-- own middle, so this says how big each was, and how far its middle is from that point.
local MODELS: { [string]: { Size: Vector3, Middle: Vector3 } } = {
	Banner = { Size = V(2.3800, 8.2300, 0.5105), Middle = V(0.0000, -3.8350, 0.0252) },
	Bowl = { Size = V(0.7856, 2.3929, 0.7855), Middle = V(0.0009, 1.1648, 0.0006) },
	Brazier = { Size = V(1.2000, 1.2434, 1.2000), Middle = V(0.0000, 0.6217, 0.0000) },
	Column = { Size = V(4.2000, 19.2000, 4.2000), Middle = V(0.0000, 9.6000, 0.0000) },
	Gate = { Size = V(11.7800, 19.0100, 2.4136), Middle = V(0.0000, 12.1350, -6.7568) },
	HomeGate = { Size = V(8.8300, 14.2575, 3.1277), Middle = V(0.0000, 7.3012, -1.7139) },
	HomeSide = { Size = V(0.7800, 14.4000, 3.0000), Middle = V(-5.0900, 7.2000, 0.0000) },
	RoofSide = { Size = V(24.0414, 9.8944, 13.7914), Middle = V(0.5207, 4.4272, -5.6457) },
	RoomSide = { Size = V(8.5897, 4.7200, 1.4400), Middle = V(0.2948, 2.3600, -3.9000) },
	Turret = { Size = V(4.6000, 10.4500, 4.6000), Middle = V(0.0000, 5.2250, 0.0000) },
	TurretRoof = { Size = V(6.1735, 9.3500, 6.2899), Middle = V(0.0000, 10.2750, 0.0000) },
}
local STEPS = 8 -- moments of a fire
local PACE = 13 -- of those a second
local NO_SHADOW = { Banner = true, Brazier = true, Gate = true, HomeGate = true, HomeSide = true, RoomSide = true } -- they stand in the shadow of a bigger one
local TURN = A(0, math.pi, 0) -- Roblox turned the models round when they were uploaded

export type Fire = { Parts: { BasePart }, Shown: number }

local PortalKit = {}

local function getModels(): Instance?
	return ReplicatedStorage:FindFirstChild("PortalModels")
end

function PortalKit.isHere(): boolean
	return getModels() ~= nil
end

local function move(part: BasePart, kind: string, at: CFrame, size: Vector3)
	part.Size = MODELS[kind].Size * size
	part.CFrame = at * C(MODELS[kind].Middle * size) * TURN
end

local function create(name: string): BasePart
	local part = ((getModels() :: Instance):FindFirstChild(name) :: BasePart):Clone()
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	return part
end

-- Puts a model with its point at a place. Size is how many times bigger it gets.
function PortalKit.put(parent: Instance, name: string, at: CFrame, size: Vector3?, color: Color3?): BasePart
	local part = create(name)
	part.CastShadow = not NO_SHADOW[name]
	move(part, name, at, size or Vector3.one)
	if color then
		PortalKit.paint(part, color)
	end
	part.Parent = parent
	return part
end

-- Colours the tiles or the cloth. Stone, wood and brass keep their own colours.
function PortalKit.paint(part: BasePart, color: Color3)
	part.Color = color
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	if look then
		look.Color = color
	end
end

-- Colours the light of the signs in the stone.
function PortalKit.light(part: BasePart, color: Color3)
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	if look then
		look.EmissiveTint = color
	end
end

-- The fire in a bowl.
function PortalKit.createFire(parent: Instance): Fire
	local fire: Fire = { Parts = {}, Shown = 0 }
	for step = 1, STEPS do
		local part = create(string.format("Bowl%02d", step))
		part.CastShadow = false
		part.Transparency = 1
		part.Parent = parent
		fire.Parts[step] = part
	end
	return fire
end

-- Shows the fire as it is at a moment, in seconds.
function PortalKit.burn(fire: Fire, at: CFrame, size: Vector3, now: number)
	local step = math.floor(now * PACE) % #fire.Parts + 1
	move(fire.Parts[step], "Bowl", at, size)
	if step ~= fire.Shown then
		fire.Parts[step].Transparency = 0
		if fire.Shown > 0 then
			fire.Parts[fire.Shown].Transparency = 1
		end
		fire.Shown = step
	end
end

return PortalKit
