--!strict
-- Low graphics mode: turns off particles, trails, beams, lights, shadows and screen effects,
-- and hides scenery that isn't needed to play. Platforms, players and heroes always stay.
-- Solid parts stay too, so nobody bumps into something they can't see.
-- It only changes what this device draws, and puts everything back when it is turned off.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local BATCH = 1500 -- how many things to change before waiting a moment
local CLEAN_EVERY = 30 -- seconds

local player = Players.LocalPlayer

-- What this script changed, so it can be put back.
local stopped: { [Instance]: boolean } = {}
local hidden: { [BasePart]: boolean } = {}
local lighting: { [Instance]: boolean } = {}
local shadows = Lighting.GlobalShadows
local atmosphere: Instance? = nil
local isLow = false
local run = 0 -- goes up with every change, so an older one stops
local added: RBXScriptConnection? = nil

local function isEffect(item: Instance): boolean
	return item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("Light")
end

-- The scenery beside every course goes, and on other players' islands the decorations and the
-- dressing of the platforms too. The platforms themselves stay.
local function isScenery(part: BasePart, map: Instance, mine: unknown): boolean
	local top: Instance = part
	local names = {}
	while top.Parent and top.Parent ~= map do
		top = top.Parent
		names[top.Name] = true
	end
	if top.Parent ~= map then
		return false
	end
	if names.World then
		return true
	end
	if top.Name == mine or type(mine) ~= "string" then
		return false
	end
	if names.Decorations or names.Rooftops then
		return true
	end
	local holder = part.Parent
	return holder ~= nil and string.match(holder.Name, "^Step%d+Look$") ~= nil
end

local function lower(item: Instance)
	if isEffect(item) then
		if (item :: any).Enabled then
			stopped[item] = true
			;(item :: any).Enabled = false
		end
	elseif item:IsA("BasePart") and not item.CanCollide then
		local map = Workspace:FindFirstChild("Map")
		if map and not hidden[item] and isScenery(item, map, player:GetAttribute("Island")) then
			hidden[item] = true
			item.LocalTransparencyModifier = 1
		end
	elseif item:IsA("Decal") and hidden[item.Parent :: any] then
		item.LocalTransparencyModifier = 1 -- the painted shade on a wall doesn't go with it by itself
	elseif item:IsA("SurfaceGui") and item.Enabled and hidden[item.Parent :: any] then
		stopped[item] = true
		item.Enabled = false
	end
end

local function showParts()
	for part in hidden do
		part.LocalTransparencyModifier = 0
		for _, item in part:GetChildren() do
			if item:IsA("Decal") then
				item.LocalTransparencyModifier = 0
			end
		end
	end
	table.clear(hidden)
end

local function lowerAll()
	run += 1
	local mine = run
	for index, item in Workspace:GetDescendants() do
		lower(item)
		if index % BATCH == 0 then
			task.wait()
			if run ~= mine then
				return
			end
		end
	end
end

local function turnOn()
	shadows = Lighting.GlobalShadows
	Lighting.GlobalShadows = false
	for _, item in Lighting:GetChildren() do
		if item:IsA("PostEffect") and item.Enabled then
			item.Enabled = false
			lighting[item] = true
		elseif item:IsA("Atmosphere") then
			atmosphere = item
			item.Parent = nil
		end
	end
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds and clouds.Enabled then
		clouds.Enabled = false
		lighting[clouds] = true
	end
	added = Workspace.DescendantAdded:Connect(function(item)
		-- Later in the frame, once the rest of a new model is there too.
		task.defer(function()
			if isLow then
				lower(item)
			end
		end)
	end)
	lowerAll()
end

local function turnOff()
	run += 1
	if added then
		added:Disconnect()
		added = nil
	end
	Lighting.GlobalShadows = shadows
	for item in lighting do
		(item :: PostEffect).Enabled = true
	end
	table.clear(lighting)
	if atmosphere then
		atmosphere.Parent = Lighting
		atmosphere = nil
	end
	for item in stopped do
		(item :: any).Enabled = true
	end
	table.clear(stopped)
	showParts()
end

local function update(low: boolean)
	if low ~= isLow then
		isLow = low
		if low then
			turnOn()
		else
			turnOff()
		end
	end
end
Settings.onChanged("LowGraphics", update)
update(Settings.get("LowGraphics"))

-- Their own island can be given out after the setting is on.
player:GetAttributeChangedSignal("Island"):Connect(function()
	if isLow then
		showParts()
		lowerAll()
	end
end)

-- Forgets things that no longer exist, such as an old course.
while true do
	task.wait(CLEAN_EVERY)
	for item in stopped do
		if not item:IsDescendantOf(game) then
			stopped[item] = nil
		end
	end
	for part in hidden do
		if not part:IsDescendantOf(game) then
			hidden[part] = nil
		end
	end
end
