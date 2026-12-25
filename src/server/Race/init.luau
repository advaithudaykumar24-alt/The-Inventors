--!strict
-- The races. Players join at the race portal in town. When enough of them wait, a countdown starts, and
-- everyone who waits is taken to a random track (Maps). There the server alone decides who is where, who
-- falls, who is hit (Hits) and who wins, and pays the prizes. The numbers are in Shared/Race/RaceConfig.
--
-- What screens need is in attributes:
--   Workspace.Race: Waiting (how many), CountsUntil and IsRunning
--   Workspace.Race.Track, only during a race: Map, Start, Length, StartsAt, EndsAt, and whatever the map adds
--   Workspace.Race.Track.Racers: one Configuration for each racer, with Name, UserId (0 for a computer
--   racer), Along, Place and Finished (seconds)
--   Player: Racing (true during a race), RaceQueued, RaceRest and RaceGap (see HeroPowers)
-- Times are in Workspace:GetServerTimeNow(). Everything that happens once goes through Shared.Race.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RaceConfig = require(ReplicatedStorage.Shared.Race.RaceConfig)
local RaceMath = require(ReplicatedStorage.Shared.Race.RaceMath)
local HeroPowers = require(ReplicatedStorage.Shared.Simulation.HeroPowers)
local PlayerData = require(script.Parent.PlayerData)
local Town = require(script.Parent.Town)
local Bots = require(script.Bots)
local Maps = require(script.Maps)
local createHits = require(script.Hits)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent
local event = ReplicatedStorage.Shared:WaitForChild("Race"):WaitForChild("RaceEvent") :: RemoteEvent

type Racer = createHits.Racer & {
	Bot: Bots.Bot?,
	Grid: Vector3,
	Best: number, -- how far they have stood on something
	Checkpoint: Vector3,
	BackAt: number?, -- when they come back after a fall, in time()
	FinishedAt: number?, -- seconds after GO
	Place: number,
	IsReady: boolean, -- their screen has loaded
	IsGone: boolean, -- left the game
}

local START = Vector3.new(0, 60, -5000) -- far from the islands and the town
local STANDING = 3.2 -- studs from the floor to the middle of a racer
local GATE_REACH = 900 -- studs from the gate that a waiting player may walk away
local MOUTH = Vector3.new(4.5, 6.5, 1.6) -- studs from the middle of the portal, for who has stepped into it
local FULL_COUNTDOWN = 5 -- seconds that are left once every place is taken
local LONGEST_LOAD = 14 -- seconds to wait for slow devices before the race starts anyway
local UPDATE = 0.2 -- seconds between places on the screen
local HAS_RUN = 0.2 -- share of the track that somebody must have run to earn Yen without finishing
local NOT_FINISHED = 0.5 -- share of the Yen for them
-- What the server writes on a HumanoidRootPart during a race
local MARKS = { "Used", "UsedToo", "Slow", "Push", "Gain", "Hold", "Spent" }

local Race = {}

local random = Random.new()
local folder = Instance.new("Folder")
folder.Name = "Race"
local queue: { Player } = {}
local inPortal: { [Player]: true } = {}
local countsUntil: number? = nil
local racing: { Racer }? = nil

local function getBody(owner: Instance): (Humanoid?, BasePart?)
	local character = if owner:IsA("Player") then owner.Character else owner
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") and root:IsDescendantOf(Workspace) then
		return humanoid, root
	end
	return nil, nil
end

local function send(...: any)
	for _, racer in racing or {} do
		if racer.Player and not racer.IsGone then
			event:FireClient(racer.Player, ...)
		end
	end
end

-- Waiting at the gate -----------------------------------------------------------------------------

local function isRacing(player: Player): boolean
	return player:GetAttribute("Racing") == true
end

local function canWait(player: Player, gate: Vector3): boolean
	local _, root = getBody(player)
	return player.Parent ~= nil and root ~= nil and (root.Position - gate).Magnitude < GATE_REACH and not player:GetAttribute("Carrying")
end

function Race.leave(player: Player)
	local index = table.find(queue, player)
	if index then
		table.remove(queue, index)
		player:SetAttribute("RaceQueued", nil)
	end
end

local function join(player: Player)
	if table.find(queue, player) then
		Race.leave(player)
		return
	end
	if isRacing(player) then
		return
	elseif not PlayerData.isLoaded(player) then
		notify:FireClient(player, "Fail", "Your save is still loading. Try again in a moment.")
		return
	elseif #queue >= RaceConfig.Track.Racers then
		notify:FireClient(player, "Fail", "The next race is full.")
		return
	end
	table.insert(queue, player)
	player:SetAttribute("RaceQueued", true)
end

-- Stepping into the portal joins too. Only the step itself counts, so whoever leaves the queue in there isn't
-- added again.
local function updatePortal(mouth: BasePart)
	for _, player in Players:GetPlayers() do
		local _, root = getBody(player)
		local at = root and mouth.CFrame:PointToObjectSpace(root.Position)
		local isIn = at ~= nil and math.abs(at.X) < MOUTH.X and math.abs(at.Y) < MOUTH.Y and math.abs(at.Z) < MOUTH.Z
		if isIn and not inPortal[player] and not table.find(queue, player) then
			join(player)
		end
		inPortal[player] = if isIn then true else nil
	end
end

-- A racer's screen says that the track is there.
function Race.setReady(player: Player)
	for _, racer in racing or {} do
		if racer.Player == player then
			racer.IsReady = true
		end
	end
end

-- During a race -----------------------------------------------------------------------------------

local function clearMarks(root: BasePart)
	for _, name in MARKS do
		root:SetAttribute(name, nil)
	end
end

local function putAt(racer: Racer, floor: Vector3)
	local humanoid, root = getBody(racer.Owner)
	if humanoid and root then
		(root.Parent :: Model):PivotTo(CFrame.new(floor + Vector3.new(0, STANDING, 0)))
		root.AssemblyLinearVelocity = Vector3.zero
		root:SetAttribute("Push", nil)
	end
end

local function createRacer(index: number, owner: Instance, name: string, grid: Vector3, parent: Instance, bot: Bots.Bot?): Racer
	local entry = Instance.new("Configuration")
	entry.Name = tostring(index)
	entry:SetAttribute("Name", name)
	entry:SetAttribute("UserId", if owner:IsA("Player") then owner.UserId else 0)
	entry:SetAttribute("Along", 0)
	entry:SetAttribute("Color", if bot then bot.Color else nil)
	entry:SetAttribute("Place", index)
	entry.Parent = parent
	return {
		Index = index,
		Name = name,
		Owner = owner,
		Player = if owner:IsA("Player") then owner else nil,
		Bot = bot,
		Entry = entry,
		Target = RaceMath.newTarget(),
		Along = 0,
		IsOut = false,
		getBody = function()
			return getBody(owner)
		end,
		Grid = grid,
		Best = 0,
		Checkpoint = grid,
		BackAt = nil,
		FinishedAt = nil,
		Place = index,
		IsReady = bot ~= nil,
		IsGone = false,
	}
end

-- Only two heroes of the same role may race together. The third one sits this race out.
local function chooseResting(owner: Instance)
	local ids: { string | false } = {}
	for slot = 1, RaceConfig.Loadout.Slots do
		local id = owner:GetAttribute(`Ability{slot}`)
		ids[slot] = if type(id) == "string" then id else false
	end
	owner:SetAttribute("RaceRest", RaceMath.getResting(ids))
end

-- Fell off the track. The All-Seeing's undo puts them back at once, on the last roof they stood on.
local function fall(racer: Racer, root: BasePart, track: Maps.Track, now: number)
	if HeroPowers.findActive(racer.Owner, root, "Undo") then
		root:SetAttribute("Spent", now)
		send("Miss", racer.Index, "Undo")
		putAt(racer, racer.Checkpoint)
	else
		racer.BackAt = now + RaceConfig.Hits.RespawnTime
		racer.IsOut = true
		send("Fall", racer.Index)
		putAt(racer, racer.Checkpoint) -- at once, so nobody sees the empty space under the map
		racer.Along = math.max(track.Start.Z - racer.Checkpoint.Z, 0)
		HeroPowers.hold(root, nil, nil, now + RaceConfig.Hits.RespawnTime)
	end
	racer.Target.ShieldUntil = now + RaceConfig.Hits.RespawnTime + RaceConfig.Hits.ShieldAfterFall
end

local function comeBack(racer: Racer, track: Maps.Track)
	racer.BackAt, racer.IsOut = nil, false
	if racer.Bot then
		racer.Bot.reset(track, racer.Along)
	end
end

local function updatePlaces(racers: { Racer })
	local order = table.clone(racers)
	table.sort(order, function(a: Racer, b: Racer)
		if a.FinishedAt and b.FinishedAt then
			return a.FinishedAt < b.FinishedAt
		elseif a.FinishedAt or b.FinishedAt then
			return a.FinishedAt ~= nil
		elseif a.IsGone ~= b.IsGone then
			return b.IsGone
		elseif math.abs(a.Best - b.Best) > 0.01 then
			return a.Best > b.Best
		end
		return a.Index < b.Index
	end)
	for place, racer in order do
		racer.Place = place
		racer.Entry:SetAttribute("Place", place)
		racer.Entry:SetAttribute("Along", math.round(racer.Along))
	end
	local lead = order[1].Along
	for _, racer in racers do
		-- In steps of 10, so it doesn't change all the time.
		racer.Owner:SetAttribute("RaceGap", math.clamp(math.floor((lead - racer.Along) / 10) * 10, 0, 1000))
	end
end

-- Puts them back after a fall, also while the results are on the screen. Returns true while they are out.
local function catchFall(racer: Racer, root: BasePart, track: Maps.Track, now: number): boolean
	if racer.BackAt then
		if now >= racer.BackAt then
			comeBack(racer, track)
		end
		return true
	end
	local ground = root:GetAttribute("GroundY")
	local level = if type(ground) == "number" then ground else track.Start.Y
	if root.Position.Y < math.min(level, track.Start.Y + 14) - RaceConfig.Track.FallDepth then
		fall(racer, root, track, now)
		return true
	end
	return false
end

-- One step of the race for one racer.
local function follow(racer: Racer, track: Maps.Track, startedAt: number, now: number)
	local humanoid, root = getBody(racer.Owner)
	if not humanoid or not root or catchFall(racer, root, track, now) then
		return -- a player who reset comes back below, once they have a new body
	end
	racer.Along = math.clamp(track.Start.Z - root.Position.Z, 0, track.Length + 30)
	if humanoid.FloorMaterial == Enum.Material.Air or root.Position.Y < track.Start.Y - 4 then
		return
	end
	racer.Best = math.max(racer.Best, racer.Along)
	-- The last checkpoint they passed, or with an undo the place where they stand.
	if HeroPowers.findActive(racer.Owner, root, "Undo") then
		racer.Checkpoint = root.Position - Vector3.new(0, STANDING, 0)
	else
		for _, stop in track.Checkpoints do
			if stop.Along <= racer.Best then
				racer.Checkpoint = stop.Place
			end
		end
	end
	if not racer.FinishedAt and racer.Along >= track.Length then
		racer.FinishedAt = now - startedAt
		racer.IsOut = true
		racer.Entry:SetAttribute("Finished", math.floor((now - startedAt) * 100) / 100)
		send("Finish", racer.Index)
	end
end

-- Pays everyone, and tells their screens who won what.
local function payAll(racers: { Racer }, track: Maps.Track, world: number)
	local lines, prizes = {}, {}
	local spread = (#RaceConfig.Yen - 1) / math.max(#racers - 1, 1) -- the last one is always the last prize
	for _, racer in racers do
		local hasRun = racer.Best > track.Length * HAS_RUN
		local share = if racer.FinishedAt then 1 elseif hasRun then NOT_FINISHED else 0
		local prize: PlayerData.RacePrize? = nil
		if racer.Player and not racer.IsGone then
			local isWinner = racer.Place == 1 and racer.FinishedAt ~= nil
			prize = PlayerData.finishRace(racer.Player, 1 + (racer.Place - 1) * spread, share, isWinner, world)
			prizes[racer] = prize
		end
		lines[racer.Place] = {
			Name = racer.Name,
			UserId = if racer.Player then racer.Player.UserId else 0,
			Time = racer.FinishedAt,
			Trophies = if prize then prize.Trophies else nil,
		}
	end
	for _, racer in racers do
		if racer.Player and not racer.IsGone then
			event:FireClient(racer.Player, "Results", lines, racer.Place, prizes[racer], RaceConfig.Gate.Results)
		end
	end
end

local function goBack(player: Player)
	player:SetAttribute("Racing", nil)
	player:SetAttribute("RaceRest", nil)
	player:SetAttribute("RaceGap", nil)
	local _, root = getBody(player)
	if root then
		clearMarks(root)
	end
	event:FireClient(player, "Travel", "Town", "Festival Plaza")
	local arrival = Town.getArrival(player)
	if arrival then
		Town.travel(player, arrival.Position, function()
			return true
		end, function(character)
			character:PivotTo(arrival)
		end)
	end
end

-- Runs one race from start to finish. Waits until it is over.
local function run(entrants: { Player }, botCount: number)
	local map = Maps.pick(random)
	if not map then
		for _, player in entrants do
			notify:FireClient(player, "Fail", "There is no race track right now.")
		end
		return
	end
	local place = Instance.new("Folder")
	place.Name = "Track"
	place:SetAttribute("Map", map.Name)
	place:SetAttribute("Start", START)
	place.Parent = folder
	local track = map.build(place, START, #entrants + botCount, random)
	place:SetAttribute("Length", track.Length)
	local list = Instance.new("Folder")
	list.Name = "Racers"
	list.Parent = place

	local racers: { Racer } = {}
	racing = racers
	local links: { RBXScriptConnection } = {}
	for _, player in entrants do
		local racer = createRacer(#racers + 1, player, player.DisplayName, track.Grid[#racers + 1], list)
		table.insert(racers, racer)
		-- The attribute turns the boosts off (CarryService), and keeps them away from their island.
		player:SetAttribute("Racing", true)
		chooseResting(player)
		event:FireClient(player, "Travel", "Race", map.Name)
		task.spawn(function()
			Town.travel(player, racer.Grid, function()
				return isRacing(player)
			end, function(_, root)
				clearMarks(root)
				HeroPowers.hold(root, nil, nil, time() + 120) -- until GO
				putAt(racer, racer.Grid)
			end)
		end)
		-- Someone who resets starts again from their checkpoint.
		table.insert(links, player.CharacterAdded:Connect(function(character)
			character:WaitForChild("HumanoidRootPart", 10)
			task.wait(0.3)
			if player.Character == character and racing == racers then
				racer.BackAt = nil
				racer.IsOut = racer.FinishedAt ~= nil
				putAt(racer, racer.Checkpoint)
				local startsAt = place:GetAttribute("StartsAt")
				local _, root = getBody(player)
				if root and (type(startsAt) ~= "number" or Workspace:GetServerTimeNow() < startsAt) then
					HeroPowers.hold(root, nil, nil, time() + (if type(startsAt) == "number" then startsAt - Workspace:GetServerTimeNow() else 120))
				end
			end
		end))
	end
	for number = 1, botCount do
		local grid = track.Grid[#racers + 1]
		local success, bot = pcall(Bots.create, number, CFrame.new(grid + Vector3.new(0, STANDING, 0)), place)
		if success then
			local racer = createRacer(#racers + 1, bot.Model, bot.Name, grid, list, bot)
			bot.Model:SetAttribute("Racer", racer.Index)
			table.insert(racers, racer)
			local _, root = getBody(bot.Model)
			if root then
				HeroPowers.hold(root, nil, nil, time() + 120)
			end
		else
			warn(`A computer racer could not be made: {bot}`)
		end
	end
	table.insert(links, Players.PlayerRemoving:Connect(function(player)
		for _, racer in racers do
			if racer.Player == player then
				racer.IsGone, racer.IsOut = true, true
			end
		end
	end))

	-- Everyone's screen has to be open before the countdown starts.
	local loadedAt = os.clock() + LONGEST_LOAD
	local function areReady(): boolean
		for _, racer in racers do
			if not racer.IsReady and not racer.IsGone then
				return false
			end
		end
		return true
	end
	while not areReady() and os.clock() < loadedAt do
		task.wait(0.1)
	end

	local ready = RaceConfig.Gate.Ready
	local startedAt = time() + ready
	place:SetAttribute("StartsAt", Workspace:GetServerTimeNow() + ready)
	place:SetAttribute("EndsAt", Workspace:GetServerTimeNow() + ready + RaceConfig.Track.TimeLimit)
	for _, racer in racers do
		local _, root = getBody(racer.Owner)
		if root then
			putAt(racer, racer.Grid) -- nobody gets a head start
			HeroPowers.hold(root, nil, nil, startedAt)
		end
	end

	local endsAt = startedAt + RaceConfig.Track.TimeLimit
	local isOver = false
	local hits = createHits(racers :: any, startedAt, track.Length, function()
		return isOver
	end, send)
	local used: { [Racer]: { number } } = {}
	for _, racer in racers do
		used[racer] = {}
	end

	-- The computer racers move in the simulation, like everybody else.
	table.insert(links, RunService.PreSimulation:Connect(function(deltaTime)
		for _, racer in racers do
			local bot = racer.Bot
			if bot and bot.Model.Parent then -- also after a fall, or they keep walking and fall again
				local isClose = false
				for _, other in racers do
					isClose = isClose or (other ~= racer and not other.IsOut and math.abs(other.Along - racer.Along) < 60)
				end
				bot.step(deltaTime, track, racer.Along, isClose)
			end
		end
	end))

	local updatedAt = 0
	while not isOver do
		RunService.Heartbeat:Wait()
		local now = time()
		local hasPlayers, isRunning = false, false
		for _, racer in racers do
			if racer.IsGone then
				continue
			end
			follow(racer, track, startedAt, now)
			hasPlayers = hasPlayers or racer.Player ~= nil
			isRunning = isRunning or (racer.Player ~= nil and racer.FinishedAt == nil)
			if racer.FinishedAt then
				endsAt = math.min(endsAt, startedAt + racer.FinishedAt + RaceConfig.Track.EndAfterFirst)
			end
			-- An ability was used since the last step.
			local _, root = getBody(racer.Owner)
			for slot = 1, RaceConfig.Loadout.Slots do
				local at = if root then HeroPowers.getUsed(root, slot) else 0
				if at > (used[racer][slot] or 0) + 0.5 then
					local id, power = HeroPowers.getHero(racer.Owner, slot)
					if id and now > startedAt then
						hits.cast(racer :: any, id, RaceMath.getAbility(id, power))
					end
				end
				used[racer][slot] = at
			end
		end
		hits.step()
		if now - updatedAt > UPDATE then
			updatedAt = now
			updatePlaces(racers)
			place:SetAttribute("EndsAt", Workspace:GetServerTimeNow() + (endsAt - now))
		end
		isOver = not hasPlayers or not isRunning or now > endsAt
	end

	updatePlaces(racers)
	payAll(racers, track, map.World)
	local shown = time()
	while time() - shown < RaceConfig.Gate.Results do
		RunService.Heartbeat:Wait()
		for _, racer in racers do
			local _, root = getBody(racer.Owner)
			if root and not racer.IsGone then
				catchFall(racer, root, track, time())
			end
		end
	end
	for _, link in links do
		link:Disconnect()
	end
	racing = nil
	for _, racer in racers do
		if racer.Player and not racer.IsGone then
			task.spawn(goBack, racer.Player)
		end
	end
	task.wait(4) -- until they are gone
	place:Destroy() -- with the computer racers in it
end

function Race.start()
	folder:SetAttribute("Waiting", 0)
	folder.Parent = Workspace
	local prompt = CollectionService:GetTagged("RaceGate")[1] :: ProximityPrompt?
	if not prompt then
		warn("The town has no race portal")
		return
	end
	local mouth = (prompt.Parent :: Attachment).Parent :: BasePart
	local gate = mouth.Position
	prompt.Triggered:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		inPortal[player] = nil
		Race.leave(player)
	end)

	task.spawn(function()
		while true do
			task.wait(0.25)
			updatePortal(mouth)
			for index = #queue, 1, -1 do
				if not canWait(queue[index], gate) then
					Race.leave(queue[index])
				end
			end
			local bots = math.min(Bots.getCount(), RaceConfig.Track.Racers - #queue)
			local now = Workspace:GetServerTimeNow()
			if #queue == 0 or #queue + bots < RaceConfig.Gate.Least then
				countsUntil = nil
			elseif not countsUntil then
				countsUntil = now + RaceConfig.Gate.Countdown
			elseif #queue >= RaceConfig.Track.Racers then
				countsUntil = math.min(countsUntil :: number, now + FULL_COUNTDOWN)
			end
			folder:SetAttribute("Waiting", #queue)
			folder:SetAttribute("CountsUntil", countsUntil)
			if countsUntil and now >= (countsUntil :: number) then
				local entrants = table.clone(queue)
				for _, player in entrants do
					Race.leave(player)
				end
				countsUntil = nil
				folder:SetAttribute("Waiting", 0)
				folder:SetAttribute("CountsUntil", nil)
				folder:SetAttribute("IsRunning", true)
				local success, problem = pcall(run, entrants, bots)
				if not success then
					warn(`The race broke: {problem}`)
					racing = nil
					local track = folder:FindFirstChild("Track")
					for _, player in entrants do
						if player.Parent and isRacing(player) then
							task.spawn(goBack, player)
						end
					end
					task.wait(6)
					if track then
						track:Destroy()
					end
				end
				folder:SetAttribute("IsRunning", nil)
			end
		end
	end)
end

return Race
