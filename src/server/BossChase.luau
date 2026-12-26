--!strict
-- The Lantern Maw, the boss of the last stage of the Ninja Village. It follows a player who carries heroes, and
-- CarryService asks here whether it has caught them. It is only a number: how many studs along the course it is.
-- Client/BossClient draws it from these attributes of the player's folder Display:
-- BossAt (where it is, nothing without a chase) and BossBite (when it caught them, in server time).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Display = require(ReplicatedStorage.Shared.Display)
local PowerState = require(ReplicatedStorage.Shared.Simulation.PowerState)
local Shurikens = require(ReplicatedStorage.Shared.Simulation.Shurikens)
local Toad = require(ReplicatedStorage.Shared.Simulation.Toad)
local VillageData = require(ReplicatedStorage.Shared.VillageData)
local VillageSize = require(ReplicatedStorage.Shared.VillageSize)

local Numbers = Config.Boss

local SHOW_TIME = 0.2 -- seconds between two updates for the screen
local LONGEST_STEP = 0.5 -- seconds. A server that stops for a moment doesn't make it jump
local FIRST = 6 -- studs along the course where it wakes up

type Chase = { At: number, Clock: number, ShownAt: number, Blast: number }

local BossChase = {}

local chases: { [Player]: Chase } = {}

-- The chase is over: they fell, gave up or arrived.
function BossChase.clear(player: Player)
	if chases[player] then
		chases[player] = nil
		Display.set(player, "BossAt", nil)
	end
end

function BossChase.isOn(player: Player): boolean
	return chases[player] ~= nil
end

-- Moves it. Call this again and again while the player carries heroes. Returns whether it has caught them.
function BossChase.step(player: Player, root: BasePart, level: number, stage: number): boolean
	if not Numbers.On or not VillageSize.On or level ~= Numbers.Level or stage ~= Numbers.Stage or not Shurikens.getMiddle(player) then
		BossChase.clear(player)
		return false
	end
	-- A giant toad spits them back to the start, so it begins again there.
	local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid and Toad.getCaught(humanoid) > 0 then
		BossChase.clear(player)
		return false
	end
	local along = VillageData.Start.Z - root.Position.Z
	local now = os.clock()
	local chase = chases[player]
	if not chase then
		if along < FIRST then
			return false
		end
		chase = { At = along - Numbers.Behind, Clock = now, ShownAt = 0, Blast = 0 }
		chases[player] = chase
	end
	local isScene = humanoid ~= nil and PowerState.getScene(humanoid) > 0 -- the clock of the run stands still then too
	local passed = if isScene then 0 else math.min(now - chase.Clock, LONGEST_STEP)
	chase.Clock = now
	chase.At = math.min(math.max(chase.At + Numbers.Speed * passed, along - Numbers.Behind), VillageSize.Finish.Along - Numbers.StopBefore)
	if humanoid then
		-- An ability that blows things away pushes it back as well, and it can't bite through a guard.
		local blast = PowerState.getNumber(humanoid, "PwBlast")
		if blast > chase.Blast then
			chase.Blast = blast
			chase.At = math.min(chase.At, along - Numbers.Behind)
		elseif PowerState.isGuarded(humanoid) then
			chase.At = math.min(chase.At, along - Numbers.Reach - 2)
		end
	end
	if along - chase.At < Numbers.Reach then
		BossChase.clear(player)
		Display.set(player, "BossBite", Workspace:GetServerTimeNow())
		return true
	end
	if now - chase.ShownAt >= SHOW_TIME then
		chase.ShownAt = now
		Display.set(player, "BossAt", math.round(chase.At * 10) / 10)
	end
	return false
end

return BossChase
