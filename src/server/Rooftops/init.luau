--!strict
-- The courses of worlds 2 to 5: runs over the rooftops, with walls to run along, bars to swing on, lines to slide
-- down and pads to bounce on. What the moves do is in Shared/Simulation/Parkour.
--
-- Layout has the stages as plain numbers, Pieces turns them into parts, and Looks has how each world looks. The
-- old courses are still in CourseLayouts: MapBuilder uses them for a world that has no rooftops.
--
-- NOT IN THE GAME. AsianPo wants the new parkour only in World 1 until the maps of the other worlds are updated
-- (2026-12-25). This is kept on the branch rooftop-worlds to continue later. Layout has all 40 stages, and the looks
-- of Bellfall Dunes and Oddwick are done. Shardmoon and Tidewall still need a look, and then a line in LOOKS.
-- A robot finished 73 of 75 runs over single sections in plain colours. No person has played it yet.

local CourseWorlds = require(script.Parent.CourseWorlds)
local Draw = require(script.Draw)
local Dunes = require(script.Looks.Dunes)
local Layout = require(script.Layout)
local Oddwick = require(script.Looks.Oddwick)
local Pieces = require(script.Pieces)

local LOOKS: { [number]: Draw.Look } = {
	[2] = Dunes,
	[4] = Oddwick,
}

local Rooftops = {}

function Rooftops.has(level: number): boolean
	return LOOKS[level] ~= nil and Layout.has(level)
end

-- start is the middle of the island's front edge. Returns how far the end platform is from there, and how much
-- higher.
function Rooftops.build(parent: Instance, start: Vector3, level: number, stage: number): (number, number)
	local layout = Layout.get(level, stage)
	local folder = Instance.new("Folder")
	folder.Name = "Rooftops" -- Client/LowGraphics looks for this name
	Pieces.build(folder, start, layout, LOOKS[level], level * 100 + stage, function(own, platform, index, kind)
		CourseWorlds.dress(own, level, platform, index, kind)
	end)
	folder.Parent = parent
	return layout.Along, layout.Up
end

return Rooftops
