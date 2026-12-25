--!strict
-- What stands around a race track, only on this device and only for show. The roofs that racers stand on
-- come from the server (Server/Race/Maps). A track is as long as a few courses, so only the part where the
-- player is and the next one are there. To add a map, add a scene with its name to SCENES.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local VillageData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VillageData"))
local VillageDrama = require(script.Parent:WaitForChild("VillageDrama"))

local BATCH = 25 -- pieces to place before waiting for the next frame
local BEHIND = 70 -- studs behind the player where a part of the track is put away

type IsCurrent = () -> boolean
type Scene = {
	-- Draws one part of the track. It may wait, and stops when isCurrent says no.
	drawLeg: (folder: Folder, track: Instance, leg: number, isLow: boolean, isCurrent: IsCurrent) -> (),
	clear: () -> (),
}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local player = Players.LocalPlayer

----------------------------------------------------------------------
-- Ninja Village: its own streets, houses and forest, once for each part. The cliff is behind the last one.
----------------------------------------------------------------------
local LOW = { Tree = 3, House = 2 } -- in low graphics, one in so many
local SIDE = { First = 260, Middle = 190 } -- studs to the side where trees still stand, or there are too many
local SHADOWS = 90
local RUINED: { [number]: number } = { [5] = 0.55, [6] = 0.66, [7] = 0.76 }
local BURNING: { [number]: number } = { [5] = 0.2, [6] = 0.28, [7] = 0.36 }
local FIRES, LOW_FIRES, LIGHTS = 26, 8, 8
-- The ground of the village is a valley with hills around it. For a race the same one is stretched, so the
-- hills lie behind the start and behind the cliff, and not across the track.
local VALLEY = { From = -200, To = 541 } -- the flat part of the model, along the course

local function isWanted(name: string, kind: string, along: number, leg: number, legs: number, long: number): boolean
	if name == "Ground" then
		return leg == 1 -- one for the whole track
	elseif name == "CliffDetails" or name == "GreatHall" or string.match(name, "^Cliff") or string.match(name, "^Face") then
		return leg == legs
	elseif kind == "Flat" or name == "StreetStrings" then
		return true
	elseif along < 0 then
		return leg == 1
	elseif along >= long then
		return leg == legs
	end
	return true
end

local village: Scene = {
	drawLeg = function(folder, track, leg, isLow, isCurrent)
		local models = ReplicatedStorage:FindFirstChild("NinjaVillageModels")
		local start = track:GetAttribute("Start") :: Vector3
		local legs, long = track:GetAttribute("Legs") :: number, track:GetAttribute("LegLength") :: number
		local stage = track:GetAttribute(`Stage{leg}`) :: number
		if not models or not start or not legs or not long or not stage then
			return
		end
		local edge = start - V(0, 0, (leg - 1) * long)
		local ruined, burning = RUINED[stage] or 0, BURNING[stage] or 0
		local fires, count, line_ = 0, 0, 0
		local skipped: { [string]: number } = { Tree = 0, House = 0 }
		for line in string.gmatch(VillageData.Scenery, "[^\n]+") do
			line_ += 1
			local piece = string.split(line, ",")
			local name, kind = piece[1], piece[2]
			local x, along, up = tonumber(piece[3]) :: number, tonumber(piece[4]) :: number, tonumber(piece[5]) :: number
			local turn, scale = tonumber(piece[6]) :: number, tonumber(piece[7]) :: number
			if not isWanted(name, kind, along, leg, legs, long) then
				continue
			elseif kind == "Tree" and leg < legs and math.abs(x) > (if leg == 1 then SIDE.First else SIDE.Middle) then
				continue
			elseif isLow and skipped[kind] then
				skipped[kind] += 1
				if skipped[kind] % (LOW :: any)[kind] ~= 0 then
					continue
				end
			end
			local spots = VillageData.Fires[name]
			local isRuin = spots ~= nil and line_ * 0.618034 % 1 < ruined
			if isRuin then
				name = `Ruin{name}`
			end
			local template = models:FindFirstChild(name)
			local info = VillageData.Models[name]
			if not template or not info then
				continue
			end
			local part = template:Clone() :: MeshPart
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			local size, middle = info.Size * scale, info.Middle * scale
			if name == "Ground" then
				local stretch = ((legs - 1) * long + VALLEY.To - VALLEY.From) / (VALLEY.To - VALLEY.From)
				size *= V(1, 1, stretch)
				middle *= V(1, 1, stretch)
				along = VALLEY.From - VALLEY.From * stretch
			end
			part.Size = size
			-- The paving of each part overlaps a little with the one before, so each lies slightly lower.
			local frame = C(edge + V(x, up - (if kind == "Flat" then leg * 0.05 else 0), -along)) * A(0, turn, 0)
			part.CFrame = frame * C(middle) * A(0, math.pi, 0) -- the models are turned half around, see NinjaVillage
			part.CastShadow = not isLow and kind ~= "Flat" and (kind == "Fixed" or math.abs(x) < SHADOWS)
			part.Parent = folder
			if isRuin and spots and fires < (if isLow then LOW_FIRES else FIRES) and math.abs(x) < 130 and line_ * 0.754878 % 1 < burning then
				fires += 1
				VillageDrama.addFire(folder, frame * C(spots[line_ % #spots + 1] * scale), 1.5 + line_ % 3 * 0.35, not isLow and fires % 2 == 1, not isLow and fires <= LIGHTS, not isLow)
			end
			count += 1
			if count % BATCH == 0 then
				task.wait()
				if not isCurrent() then
					return
				end
			end
		end
	end,
	clear = VillageDrama.clear,
}

local SCENES: { [string]: Scene } = { ["Ninja Village"] = village }

----------------------------------------------------------------------
-- Which parts of the track are there
----------------------------------------------------------------------
local run = 0 -- goes up with every race, so an older one stops
local folders: { [number]: Folder } = {}
local shownTrack: Instance? = nil
local shownScene: Scene? = nil

local function clear()
	run += 1
	for leg, folder in folders do
		folder:Destroy()
		folders[leg] = nil
	end
	if shownScene then
		shownScene.clear()
	end
	shownTrack, shownScene = nil, nil
end

-- A few at a time, because taking away hundreds of parts at once takes too long for one frame.
local function putAway(folder: Folder)
	for index, item in folder:GetChildren() do
		item:Destroy()
		if index % BATCH == 0 then
			task.wait()
		end
	end
	folder:Destroy()
end

local function showLeg(track: Instance, scene: Scene, leg: number)
	local folder = Instance.new("Folder")
	folder.Name = `RaceScene{leg}`
	folder.Parent = Workspace
	folders[leg] = folder
	local mine = run
	local success, problem = pcall(scene.drawLeg, folder, track, leg, Settings.get("LowGraphics"), function()
		return run == mine and folders[leg] == folder
	end)
	if not success then
		warn(`RaceScenes: {problem}`)
	end
	folder:SetAttribute("IsDone", true) -- the loading screen waits for this
end

local function update()
	local races = Workspace:FindFirstChild("Race")
	local track = if player:GetAttribute("Racing") and races then races:FindFirstChild("Track") else nil
	local camera = Workspace.CurrentCamera
	if track ~= shownTrack then
		-- It stays while the player is still there, until the loading screen covers it.
		if shownTrack and not track and camera and camera.CFrame.Z < -3000 then
			return
		end
		clear()
		local map = track and track:GetAttribute("Map")
		local scene = if type(map) == "string" then SCENES[map] else nil
		if track and track:GetAttribute("Length") and scene then
			shownTrack, shownScene = track, scene
		end
	end
	local shown, scene = shownTrack, shownScene
	if not shown or not scene or not camera then
		return
	end
	local start = shown:GetAttribute("Start") :: Vector3
	local long, legs = shown:GetAttribute("LegLength") :: number, shown:GetAttribute("Legs") :: number
	local along = if camera.CFrame.Z < -3000 then math.max(start.Z - camera.CFrame.Z, 0) else 0
	local current = math.clamp(math.floor(along / long) + 1, 1, legs)
	for leg = current, math.min(current + 1, legs) do
		if not folders[leg] then
			task.spawn(showLeg, shown, scene, leg)
		end
	end
	for leg, folder in folders do
		if leg > 1 and leg < current and along > leg * long + BEHIND then -- the first one also has the ground
			folders[leg] = nil
			task.spawn(putAway, folder)
		elseif leg == 1 and along > long + BEHIND and not folder:GetAttribute("IsThin") then
			folder:SetAttribute("IsThin", true)
			task.spawn(function()
				for index, item in folder:GetChildren() do
					if item.Name ~= "Ground" then
						item:Destroy()
					end
					if index % BATCH == 0 then
						task.wait()
					end
				end
			end)
		end
	end
end

Settings.onChanged("LowGraphics", function()
	clear()
	update()
end)
while true do
	update()
	task.wait(0.2)
end
