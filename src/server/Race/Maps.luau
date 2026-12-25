--!strict
-- The race tracks. Every race picks one of these at random. To add a world's track, add an entry to List
-- with a build function that returns the same things, and a look with the same Name in Client/RaceScenes.
--
-- Tracks run along -Z. "Along" is how many studs that is from the start.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local VillageData = require(ReplicatedStorage.Shared.VillageData)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local VillageCourse = require(script.Parent.Parent.VillageCourse)
local addSign = require(script.Parent.Parent.Town.addSign)

export type Stop = { Along: number, Place: Vector3 } -- on the floor
export type Track = {
	Start: Vector3, -- the middle of the front edge
	Length: number, -- how far the finish line is
	Grid: { Vector3 }, -- where each racer starts, on the floor
	Checkpoints: { Stop }, -- in order
	Routes: { { { Stop } } }, -- ways to run for computer racers: for each part of the track, a few to choose from
}
export type Map = {
	Name: string,
	World: number, -- the number in Config.Levels. Its chests are the winner's prize.
	isReady: () -> boolean,
	build: (folder: Folder, start: Vector3, racers: number, random: Random) -> Track,
}

local V = Vector3.new
local Maps = {}

-- Finds the floor under a place.
local function findFloor(place: Vector3): Vector3
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(place + V(0, 14, 0), V(0, -30, 0), params)
	return if hit then hit.Position else place
end

-- A gate over the whole track, with a sign.
local function addFinish(folder: Instance, middle: Vector3)
	local model = Instance.new("Model")
	model.Name = "FinishLine"
	local t = Brush.tool(model, CFrame.new(middle), 1, Random.new(3), false)
	Build.torii(t, 38, 19)
	for column = 1, 30 do
		for row = 0, 1 do
			local color = if (column + row) % 2 == 0 then Color3.fromRGB(34, 31, 38) else Color3.fromRGB(240, 236, 226)
			t.Put(V(1.3, 0.12, 1.3), V((column - 15.5) * 1.3, 0.06, (row - 0.5) * 1.3), color, "Flat", Enum.Material.Marble)
		end
	end
	addSign(t.Put(V(15, 3.6, 0.4), CFrame.new(0, 11.4, 0.2) * CFrame.Angles(0, math.pi, 0), UiStyle.Colors.Red:Lerp(Color3.new(), 0.18)), "FINISH")
	model.Parent = folder
end

-- Ninja Village: three of its stages in a row, each harder than the one before, and other ones every time. The
-- last one is the burning village at night. Shurikens, wet spots and trap doors stay home: here the rivals
-- are the danger.
local VILLAGE_LEGS = { { 1, 2 }, { 3, 4 }, { 5, 6, 7 } } -- the stages that each part can be
local LEG = VillageData.Finish.Along + VillageData.Finish.Length
local LINE = VillageData.Finish.Along + 12 -- where the finish line is, on the last court
local HUB = 147 -- the market roof in the middle of every stage, with a tower on it that racers go around

local function buildVillage(folder: Folder, start: Vector3, racers: number, random: Random): Track
	local checkpoints: { Stop }, routes: { { { Stop } } } = {}, {}
	folder:SetAttribute("Legs", #VILLAGE_LEGS)
	folder:SetAttribute("LegLength", LEG)
	for leg, stages in VILLAGE_LEGS do
		local stage = stages[random:NextInteger(1, #stages)]
		local before = (leg - 1) * LEG
		local edge = start - V(0, 0, before)
		folder:SetAttribute(`Stage{leg}`, stage) -- Client/RaceScenes draws the village around it
		folder:SetAttribute(`Sky{leg}`, if stage >= 5 then "1 night" else 1) -- one of the LOOKS in Client/WorldSky
		VillageCourse.build(folder, edge, stage, leg < #VILLAGE_LEGS)
		local finish = VillageData.Finish
		local court = Instance.new("Part")
		court.Name = "Roof"
		court.Anchored = true
		court.Transparency = 1
		court.CastShadow = false
		court.Size = V(52, 4, finish.Length)
		court.Position = edge + V(0, finish.Up - 2, -finish.Along - finish.Length / 2)
		court.Parent = folder

		local function stop(x: number, along: number, up: number): Stop
			return { Along = before + along, Place = findFloor(edge + V(x, up, -along)) }
		end
		-- The roofs of each route, in order.
		local ways: { { Stop } } = { {}, {}, {} }
		for _, roof in VillageData.Stages[stage] do
			local way = if roof.Model == "Start" or roof.Model == "Hub" then nil elseif roof.X < -18 then 1 elseif roof.X > 18 then 3 elseif math.abs(roof.X) < 9 then 2 else nil
			if way then
				table.insert(ways[way], stop(roof.X, roof.Along, roof.Up))
			end
		end
		for way, side in { -25, -11, 25 } do
			local list = ways[way]
			table.insert(list, stop(0, 12, 0))
			table.insert(list, stop(side, HUB - 9, 4))
			table.insert(list, stop(side, HUB + 9, 4))
			table.insert(list, stop(math.clamp(side, -15, 15), finish.Along + 6, finish.Up))
			table.insert(list, stop(0, finish.Along + 34, finish.Up))
			table.sort(list, function(a: Stop, b: Stop)
				return a.Along < b.Along
			end)
		end
		table.insert(routes, ways)

		-- One at the start, one on the way to the market roof, one on it, one after it, and one on the court.
		table.insert(checkpoints, stop(0, 10, 0))
		for _, wanted in { 78, 214 } do
			local best: Stop? = nil
			for _, one in ways[2] do
				if not best or math.abs(one.Along - before - wanted) < math.abs(best.Along - before - wanted) then
					best = one
				end
			end
			table.insert(checkpoints, best :: Stop)
		end
		table.insert(checkpoints, stop(-11, HUB - 9, 4))
		table.insert(checkpoints, stop(0, finish.Along + 6, finish.Up))
	end
	table.sort(checkpoints, function(a: Stop, b: Stop)
		return a.Along < b.Along
	end)

	local grid = {}
	for racer = 1, racers do
		table.insert(grid, findFloor(start + V((racer - (racers + 1) / 2) * 4.6, 0, -8)))
	end
	local length = (#VILLAGE_LEGS - 1) * LEG + LINE
	addFinish(folder, start + V(0, VillageData.Finish.Up, -length))
	-- Nobody runs backwards off the start.
	local back = Instance.new("Part")
	back.Name = "Barrier"
	back.Anchored = true
	back.Transparency = 1
	back.CastShadow, back.CanQuery, back.CanTouch = false, false, false
	back.Size = V(98, 60, 2)
	back.Position = start + V(0, 20, 0)
	back.Parent = folder
	return { Start = start, Length = length, Grid = grid, Checkpoints = checkpoints, Routes = routes }
end

Maps.List = {
	{ Name = "Ninja Village", World = 1, isReady = VillageCourse.isReady, build = buildVillage },
} :: { Map }

-- A random one that can be built, or nil.
function Maps.pick(random: Random): Map?
	local ready: { Map } = {}
	for _, map in Maps.List do
		if map.isReady() then
			table.insert(ready, map)
		end
	end
	return if #ready > 0 then ready[random:NextInteger(1, #ready)] else nil
end

return Maps
