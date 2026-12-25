--!strict
-- Computer racers, for testing and for empty places. They are off unless RaceConfig.Gate.Bots or the
-- attribute RaceBots on Workspace (how many) says so. They run over the roofs with the same speed, jumps,
-- dashes and abilities as players, and fall sometimes too.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local HeroPowers = require(ReplicatedStorage.Shared.Simulation.HeroPowers)
local RaceConfig = require(ReplicatedStorage.Shared.Race.RaceConfig)
local Characters = require(script.Parent.Parent.Characters)
local Maps = require(script.Parent.Maps)

export type Bot = {
	Model: Model,
	Name: string,
	Color: Color3,
	step: (deltaTime: number, track: Maps.Track, along: number, isRivalClose: boolean) -> (),
	reset: (track: Maps.Track, along: number) -> (), -- after a fall
	destroy: () -> (),
}

local NAMES = { "Bot Kiko", "Bot Nori", "Bot Taro", "Bot Miso", "Bot Yuzu", "Bot Koma" }
local COLORS = {
	Color3.fromRGB(255, 122, 92),
	Color3.fromRGB(96, 178, 255),
	Color3.fromRGB(120, 214, 120),
	Color3.fromRGB(255, 200, 84),
	Color3.fromRGB(196, 132, 255),
	Color3.fromRGB(255, 140, 196),
}
local SKILL = NumberRange.new(0.9, 1) -- share of a player's speed. People aren't perfect either.
local THINK = NumberRange.new(1.5, 7) -- seconds until they use an ability that is ready
local REACHED = 4.5 -- studs from the middle of a roof that count as there
local EDGE = 2.2 -- studs ahead that must have a floor, or they jump
local STUCK_TIME, STUCK = 1.6, 4 -- after so many seconds less than this many studs further, they take another route
local FLOOR = 6.5 -- studs down from their middle that still count as a floor
local LANDING = 20 -- the same in the air: with a roof that close below, they need no second jump
local JUMP_SPEED = math.sqrt(2 * Workspace.Gravity * Config.BaseJumpHeight)

local flat = Vector3.new(1, 0, 1)
local random = Random.new()

local Bots = {}

-- How many places computer racers may fill.
function Bots.getCount(): number
	local wanted = Workspace:GetAttribute("RaceBots")
	if type(wanted) == "number" then
		return math.clamp(wanted, 0, RaceConfig.Track.Racers - 1)
	end
	return if RaceConfig.Gate.Bots then RaceConfig.Track.Racers - 1 else 0
end

local function pickHeroes(): { string }
	local offensive, defensive = {}, {}
	for id, ability in RaceConfig.Abilities do
		table.insert(if ability.Role == "Offensive" then offensive else defensive, id)
	end
	table.sort(offensive)
	table.sort(defensive)
	local first = if random:NextNumber() < 0.5 then offensive else defensive
	local second = if first == offensive then defensive else offensive
	local ids = {}
	for _, list in { first, second, first } do
		table.insert(ids, table.remove(list, random:NextInteger(1, #list)) :: string)
	end
	return ids
end

local function createModel(index: number): Model
	local description = Instance.new("HumanoidDescription")
	local color = COLORS[index]
	description.HeadColor, description.LeftArmColor, description.RightArmColor = color, color, color
	local dark = color:Lerp(Color3.new(), 0.35)
	description.TorsoColor, description.LeftLegColor, description.RightLegColor = dark, dark:Lerp(Color3.new(), 0.3), dark:Lerp(Color3.new(), 0.3)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	Characters.prepare(model, humanoid)
	model.Name = `RaceBot{index}`
	humanoid.DisplayName = NAMES[index]
	humanoid.UseJumpPower = false
	humanoid.WalkSpeed = Config.BaseWalkSpeed
	humanoid.JumpHeight = Config.BaseJumpHeight
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	model:AddTag("RaceBot") -- Client/PlayerAnimator moves their body
	return model
end

-- Makes one that stands at a place. Waits for Roblox to make its body.
function Bots.create(index: number, place: CFrame, parent: Instance): Bot
	local model = createModel(index)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	for slot, id in pickHeroes() do
		model:SetAttribute(`Ability{slot}`, id)
		model:SetAttribute(`AbilityPower{slot}`, 0)
	end
	model:SetAttribute("Racing", true)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:PivotTo(place)
	model.Parent = parent

	local skill = random:NextNumber(SKILL.Min, SKILL.Max)
	humanoid.WalkSpeed = Config.BaseWalkSpeed * skill
	local path: { Maps.Stop } = {}
	local leg, goal = 0, 1
	local thinkAt: { number } = { 0, 0, 0 }
	local checkedAt, checkedPlace = 0, place.Position
	local dashAt, dashUntil, jumpedTwice, pressed = 0, 0, false, 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	params.RespectCanCollide = true

	local function hasFloor(at: Vector3, down: number?): boolean
		return Workspace:Raycast(at, Vector3.new(0, -(down or FLOOR), 0), params) ~= nil
	end

	-- The next stop, on a random route for each part of the track.
	local function getGoal(track: Maps.Track, along: number, inAir: boolean): Maps.Stop?
		while goal > #path do
			leg += 1
			local routes = track.Routes[leg]
			if not routes then
				return nil
			end
			path, goal = routes[random:NextInteger(1, #routes)], 1
		end
		-- In the air they keep steering to the roof they jumped for.
		while not inAir and path[goal] and path[goal].Along < along - 1 do
			goal += 1
			if goal > #path then
				return getGoal(track, along, inAir)
			end
		end
		return path[goal]
	end

	-- Takes the route that they stand on, or the one closest to it.
	local function changeRoute(track: Maps.Track, isOther: boolean)
		local routes = track.Routes[leg]
		if not routes then
			return
		end
		local old, best, closest = path, path, math.huge
		for _, route in routes do
			for _, stop in route do
				local far = ((stop.Place - root.Position) * flat).Magnitude
				if far < closest and not (isOther and route == old) then
					best, closest = route, far
				end
			end
		end
		path, goal = best, 1
	end

	local function step(_: number, track: Maps.Track, along: number, isRivalClose: boolean)
		local now = time()
		-- Abilities, a while after they are ready. Attacks wait for a rival.
		local held = 0
		for slot = 1, RaceConfig.Loadout.Slots do
			local ability = HeroPowers.getAbility(model, slot)
			if not ability or now < HeroPowers.getReady(model, root, slot) then
				thinkAt[slot] = now + random:NextNumber(THINK.Min, THINK.Max)
			elseif now > thinkAt[slot] and (ability.Target == "Self" or isRivalClose) and pressed == 0 then
				held += bit32.lshift(1, slot - 1)
				thinkAt[slot] = now + 1
			end
		end
		pressed = held
		HeroPowers.step(model, humanoid, root, held)

		local inAir = humanoid.FloorMaterial == Enum.Material.Air
		local stop = getGoal(track, along, inAir)
		if not stop or HeroPowers.isHeld(model, root) then
			humanoid:Move(Vector3.zero)
			checkedAt, checkedPlace = now, root.Position
			return
		end
		if now - checkedAt > STUCK_TIME then
			if (root.Position - checkedPlace).Magnitude < STUCK then
				changeRoute(track, true)
				humanoid.Jump = true
			end
			checkedAt, checkedPlace = now, root.Position
		end
		local offset = (stop.Place - root.Position) * flat
		if offset.Magnitude < REACHED and not inAir then
			goal += 1
			return
		end
		local direction = if offset.Magnitude > 0.1 then offset.Unit else Vector3.new(0, 0, -1)
		humanoid:Move(direction)

		local velocity = root.AssemblyLinearVelocity
		if not inAir then
			jumpedTwice = false
			if not hasFloor(root.Position + direction * EDGE) then
				humanoid.Jump = true
			elseif now > dashAt and offset.Magnitude > 14 then
				dashAt = now + Config.Moves.Dash.Cooldown + random:NextNumber(0, 2)
				dashUntil = now + Config.Moves.Dash.Time
				root:SetAttribute("DashReady", now + Config.Moves.Dash.Cooldown)
			end
		elseif not jumpedTwice and velocity.Y < -18 and offset.Magnitude > 3 and not hasFloor(root.Position + direction * 3, LANDING) then
			jumpedTwice = true
			root.AssemblyLinearVelocity = velocity * flat + Vector3.new(0, JUMP_SPEED * Config.Moves.DoubleJump.Strength, 0)
			root:SetAttribute("AirJumpAt", now)
		end
		if now < dashUntil then
			local fast = direction * Config.Moves.Dash.Speed
			root.AssemblyLinearVelocity = Vector3.new(fast.X, math.max(root.AssemblyLinearVelocity.Y, 0), fast.Z)
		end
		root:SetAttribute("InAir", inAir)
	end

	return {
		Model = model,
		Name = NAMES[index],
		Color = COLORS[index],
		step = step,
		reset = function(track: Maps.Track, along: number)
			leg = math.max(leg, 1)
			-- The part of the track where they stand now: a fall can lead back to the one before.
			while leg > 1 and track.Routes[leg - 1][1][#track.Routes[leg - 1][1]].Along > along do
				leg -= 1
			end
			changeRoute(track, false)
			dashUntil = 0
		end,
		destroy = function()
			model:Destroy()
		end,
	}
end

return Bots
