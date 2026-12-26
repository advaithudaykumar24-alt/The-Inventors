--!strict
-- Runs the tutorial of Shared/Tutorial for new players. It looks at what a player has really done, so a device can only
-- ask to skip it or to play it again. A save remembers the step. A replay isn't saved, and pays nothing.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local PlayerData = require(script.Parent.PlayerData)

local CHECK_TIME = 0.25 -- seconds
local LEAST_TIME = 1 -- seconds that a step stays, so players see what they did
local REPLAY_TIME = 5 -- the same in a replay, where most of it is already done
local FINISHED_TIME = 12 -- seconds that the last message stays

type Course = {
	Step: number,
	Since: number,
	IsReplay: boolean,
	Deliveries: number, -- how many there were when the step began
	Tries: number,
	WasCarrying: boolean,
}

local TutorialService = {}

local courses: { [Player]: Course } = {}
local endings: { [Player]: number } = {} -- when the last message goes away

local function show(player: Player, id: string)
	local progress = player:FindFirstChild("Progress")
	local value = progress and progress:FindFirstChild("Tutorial")
	if value and value:IsA("StringValue") then
		value.Value = id
	end
end

-- Step 1 is joining.
local function log(player: Player, place: number, name: string)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, place, name)
	end)
end

-- So that nobody has to wait for the Yen of their first reroll or level.
local function givePrice(player: Player, id: string)
	local cheapest = math.huge
	for _, fighter in PlayerData.getFighters(player) do
		cheapest = math.min(cheapest, if id == "Level" then Economy.getLevelPrice(fighter :: Economy.Owned) or math.huge else Economy.getRollPrice(fighter.Id))
	end
	local yen = player:GetAttribute("Yen")
	if cheapest < math.huge and type(yen) == "number" and yen < cheapest then
		PlayerData.addYen(player, cheapest - yen)
	end
end

local function begin(player: Player, step: number, isReplay: boolean)
	courses[player] = {
		Step = step,
		Since = os.clock(),
		IsReplay = isReplay,
		Deliveries = PlayerData.getDeliveries(player),
		Tries = 0,
		WasCarrying = player:GetAttribute("Carrying") == true,
	}
	local id = Tutorial.Steps[step].Id
	if not isReplay then
		PlayerData.setTutorial(player, id)
		if id == "Reroll" or id == "Level" then
			givePrice(player, id)
		end
	end
	show(player, id)
end

local function finish(player: Player, course: Course)
	courses[player] = nil
	if course.IsReplay then
		show(player, "")
		return
	end
	PlayerData.setTutorial(player, Tutorial.Done)
	PlayerData.addGolden(player, 1)
	endings[player] = os.clock() + FINISHED_TIME
	show(player, Tutorial.Finished)
end

local function hasFighter(player: Player, isIt: (PlayerData.OwnedFighter) -> boolean): boolean
	for _, fighter in PlayerData.getFighters(player) do
		if isIt(fighter) then
			return true
		end
	end
	return false
end

local CHECKS: { [string]: (Player, Course) -> boolean } = {
	Portal = function(player)
		return player:GetAttribute("InTown") == false and not player:GetAttribute("Travelling")
	end,
	PickUp = function(player)
		return player:GetAttribute("Carrying") == true
	end,
	Deliver = function(player, course)
		return PlayerData.getDeliveries(player) > course.Deliveries or course.Tries >= Tutorial.Tries
	end,
	Place = function(player)
		return hasFighter(player, function(fighter)
			return fighter.Spot ~= nil
		end)
	end,
	Ability = function(player)
		return hasFighter(player, function(fighter)
			return fighter.Ability ~= nil
		end)
	end,
	Reroll = function(player)
		return hasFighter(player, function(fighter)
			return fighter.Stats ~= nil
		end)
	end,
	Level = function(player)
		return hasFighter(player, function(fighter)
			return Levels.get(fighter) > 1
		end)
	end,
	Squad = function(player)
		local squad = PlayerData.getSquad(player)
		return not squad or not Squad.isOn() or squad.Trip ~= nil or squad.Sent > 0
	end,
}

local function update(player: Player)
	local course = courses[player]
	if not course then
		local ends = endings[player]
		if ends and os.clock() > ends then
			endings[player] = nil
			show(player, "")
		end
		return
	end
	local step = Tutorial.Steps[course.Step]
	local isCarrying = player:GetAttribute("Carrying") == true
	if course.WasCarrying and not isCarrying and PlayerData.getDeliveries(player) == course.Deliveries then
		course.Tries += 1
	end
	course.WasCarrying = isCarrying
	if os.clock() - course.Since < (if course.IsReplay then REPLAY_TIME else LEAST_TIME) or not CHECKS[step.Id](player, course) then
		return
	end

	if not course.IsReplay then
		log(player, course.Step + 1, step.Id)
		PlayerData.addYen(player, step.Yen)
	end
	if course.Step < #Tutorial.Steps then
		begin(player, course.Step + 1, course.IsReplay)
	else
		finish(player, course)
	end
end

-- Ends the tutorial without its rewards.
function TutorialService.skip(player: Player)
	local course = courses[player]
	if course then
		courses[player] = nil
		if not course.IsReplay then
			PlayerData.setTutorial(player, Tutorial.Done)
			log(player, #Tutorial.Steps + 2, "Skipped")
		end
		show(player, "")
	end
end

-- Shows it again to someone who has finished it.
function TutorialService.replay(player: Player)
	if PlayerData.isLoaded(player) and not courses[player] then
		endings[player] = nil
		begin(player, 1, true)
	end
end

function TutorialService.start()
	local seen: { [Player]: boolean } = {}
	Players.PlayerRemoving:Connect(function(player)
		seen[player], courses[player], endings[player] = nil, nil, nil
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				if seen[player] then
					update(player)
				elseif PlayerData.isLoaded(player) then
					seen[player] = true
					local place = Tutorial.find(PlayerData.getTutorial(player))
					if place then
						if place == 1 then
							log(player, 1, "Joined")
						end
						begin(player, place, false)
					end
				end
			end
			task.wait(CHECK_TIME)
		end
	end)
end

return TutorialService
