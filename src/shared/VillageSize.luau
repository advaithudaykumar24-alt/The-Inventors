--!strict
-- How big the Ninja Village (World 1) is. Crisp1237's village has one course of 276 studs, between houses that
-- stand 96 studs apart. AsianPo wanted longer and wider runs, so this makes the same village bigger: the middle of
-- its street is there a few times more, and everything beside the street stands farther away.
--
-- Where Crisp1237 put everything is still in VillageData, which is written by a script. Nothing changes there.

local VillageData = require(script.Parent.VillageData)

local VillageSize = {}

VillageSize.On = true -- false brings back the first village, with the first routes. VillageRoutes.On follows it
VillageSize.Repeats = 4 -- how often the middle of the street is there again. An even number. VillageRoutes needs sections to fit

-- The middle of the street: what Paving2 lies under.
local paving = VillageData.Models.Paving2
local PERIOD = paving.Size.Z
local FROM = -paving.Middle.Z - PERIOD / 2
local OLD_WALL = 48 -- studs from the middle of the course to the invisible walls
local OUTSIDE = 50 -- what stands farther from the middle than this makes room for a wider course
local FLAT_FROM, FLAT_TO = -60, 290 -- where the ground is as low as the street

VillageSize.Longer = if VillageSize.On then VillageSize.Repeats * PERIOD else 0
VillageSize.Wider = if VillageSize.On then 24 else 0 -- studs on each side
local AWAY = if VillageSize.On then 38 else 0 -- how much farther the houses beside the street stand. More than Wider, so none looks like a way around
VillageSize.Wall = OLD_WALL + VillageSize.Wider
VillageSize.Finish = { -- where the end platform begins, like Finish in VillageData
	Along = VillageData.Finish.Along + VillageSize.Longer,
	Up = VillageData.Finish.Up,
	Length = VillageData.Finish.Length,
}

-- Where a piece of the scenery stands now: how far to the side, and one or more places along the course.
function VillageSize.spread(name: string, kind: string, x: number, along: number): (number, { number })
	local repeats = if VillageSize.On then VillageSize.Repeats else 0
	if name == "StreetStrings" then -- as long as two middles
		local places = {}
		for index = 0, repeats, 2 do
			table.insert(places, along + index * PERIOD)
		end
		return x, places
	elseif name == "Paving2" then
		local places = {}
		for index = 0, repeats do
			table.insert(places, along + index * PERIOD)
		end
		return x, places
	elseif name == "Paving3" or string.match(name, "^Cliff") then
		return x, { along + VillageSize.Longer }
	elseif kind == "Flat" and along == 0 then -- the ground, and the start of the street
		return x, { along }
	end
	if math.abs(x) > OUTSIDE and along < 400 then
		if AWAY > 0 and kind == "Fixed" and math.floor((along + 14) / 24) % 2 == 1 then
			return x, {} -- every second house of the row beside the street is gone, so nobody takes it for a way around
		end
		x += math.sign(x) * AWAY
	end
	if along < FROM then
		return x, { along }
	elseif along >= FROM + PERIOD then
		return x, { along + VillageSize.Longer }
	end
	local places = {}
	for index = 0, repeats do
		table.insert(places, along + index * PERIOD)
	end
	return x, places
end

-- The ground is one big model, so it is stretched. The low part of it stays under the street.
function VillageSize.getGround(): (number, number) -- how many times as long, and how far it moves along the course
	local times = 1 + VillageSize.Longer / (FLAT_TO - FLAT_FROM)
	return times, FLAT_FROM - FLAT_FROM * times
end

-- How many times as wide a piece is that hangs over the whole street.
function VillageSize.getWidth(name: string): number
	return if name == "StreetStrings" then VillageSize.Wall / OLD_WALL else 1
end

return VillageSize
