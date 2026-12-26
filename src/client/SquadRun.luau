--!strict
-- The hero squad on its way over the player's own course. For show only, and only on this device: the heroes can't
-- be touched, and the server knows nothing about where they are. Shared/Squad says where they are at each moment.
--
-- In low graphics and with reduced motion only the marker moves along the course.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BeastIdles = require(Shared:WaitForChild("BeastIdles"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local HeroIdles = require(Shared:WaitForChild("HeroIdles"))
local Shurikens = require(Shared:WaitForChild("Simulation"):WaitForChild("Shurikens"))
local Squad = require(Shared:WaitForChild("Squad"))
local SquadBox = require(Shared:WaitForChild("SquadBox"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local VillageData = require(Shared:WaitForChild("VillageData"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local Numbers = Config.Squad
local player = Players.LocalPlayer

local BEHIND = 0.42 -- seconds from one hero to the next
local BESIDE = { 0, -3.2, 3.2 } -- studs from the first hero while they rest
local FEET = 3 -- studs from the feet to the middle of a hero
local DRAW_DISTANCE = 420 -- studs. Farther away only the marker shows
local STEP = 5.4 -- studs for one stride with both legs
local BOX_SCALE = 0.72
local FALL_TIME, CHEER_TIME = 2.2, 3 -- seconds
local GRAVITY = 70
local LONGEST_FRAME = 1 / 20
local REST_TIME = 0.32 -- seconds to stop, and to set off
local AIR_SPEED = 13 -- how fast they get into a jump, and out of it
local GIVE_PULL, GIVE_CALM, GIVE_MOST = 260, 17, 0.55 -- the spring in their legs, and how far they give way at most

type Runner = {
	Model: Model,
	Pieces: HeroIdles.Pieces,
	Idle: string?, -- nothing for heroes without joints, which hop
	Lift: number,
	Facing: CFrame,
	Last: Vector3?,
	Stride: number,
	Box: Model?,
	Rest: number, -- from 0, running, to 1, standing still
	Air: number, -- the same for a jump
	Give: number, -- how far the legs give way after it, in studs, and how fast that changes
	GiveSpeed: number,
	Bank: number, -- how far it leans into a turn
	Height: number?, -- of its feet in the last frame, and how fast they rose
	Rise: number,
}

local SquadRun = {}
local mix = math.lerp

local function smooth(part: number): number
	return part * part * (3 - 2 * part)
end

local folder = Instance.new("Folder")
folder.Name = "SquadRun"

local runners: { Runner } = {}
local built = "" -- the heroes that are drawn
local wanted: { string } = {} -- the names of their pictures (Economy.getPicture)
local startedAt: number? = nil
local stage, whole = 1, Numbers.TripTime -- of the last trip, and how many seconds it takes
local boxCount = 0 -- how many of them carry one
local now = 0
local ending: { Kind: string, Section: number, Since: number }? = nil

local function hide(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			item.CastShadow = false
			-- HeroIdle would move these too.
			CollectionService:RemoveTag(item, "HeroLimb")
			CollectionService:RemoveTag(item, BeastIdles.Tag)
		elseif item:IsA("Light") then
			item:Destroy()
		elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
			(item :: any).Enabled = false
		end
	end
end

local function clear()
	for _, runner in runners do
		runner.Model:Destroy()
		if runner.Box then
			runner.Box:Destroy()
		end
	end
	table.clear(runners)
	built = ""
end

local function build()
	local name = `{boxCount} {table.concat(wanted, ",")}`
	if built == name then
		return
	end
	clear()
	local pictures = ReplicatedStorage:FindFirstChild("FighterPictures")
	if not pictures then
		return
	end
	built = name
	for index, id in wanted do
		local source = pictures:FindFirstChild(id)
		if not source or not source:IsA("Model") or not source.PrimaryPart then
			continue
		end
		local model = source:Clone()
		hide(model)
		local pieces: HeroIdles.Pieces = {}
		local idle = model:GetAttribute("Idle")
		local hasIdle = type(idle) == "string" and HeroIdles.has(idle)
		if hasIdle then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part:GetAttribute("Limb") then
					HeroIdles.addPiece(pieces, part)
				end
			end
		end
		local box: Model? = nil
		if index <= boxCount then
			local new = SquadBox.create(true)
			new:ScaleTo(BOX_SCALE)
			new.Parent = folder
			box = new
		end
		model.Parent = folder
		table.insert(runners, {
			Model = model,
			Pieces = pieces,
			Idle = if hasIdle and next(pieces) then idle :: string else nil,
			Lift = if hasIdle then HeroIdles.getRest(idle :: string).Torso.Position.Y else 0,
			Facing = CFrame.identity,
			Last = nil,
			Stride = index * 0.3,
			Box = box,
			Rest = 0,
			Air = 0,
			Give = 0,
			GiveSpeed = 0,
			Bank = 0,
			Height = nil,
			Rise = 0,
		})
	end
end

-- The limbs of a hero that runs, or jumps, with or without a box in its arms. The hips lead, the arms come a little
-- later and the head last. In a jump they stretch into a long stride. falls is for how wildly they swing their arms.
local function getRun(runner: Runner, falls: number): HeroIdles.Places
	local phase, air = runner.Stride * 2 * math.pi, runner.Air
	local rise = math.clamp(runner.Rise / 30, -1, 1)
	local wild = math.sin(now * 15) * falls
	local step, late, last = math.sin(phase), math.sin(phase - 0.45), math.sin(phase - 0.8)
	local bob = runner.Lift - runner.Give + mix(0.1 - 0.4 * step * step, 0.05, air)
	local lean = math.rad(mix(-19, -14 + 16 * rise, air)) - runner.Give * 0.35
	local torso = CFrame.new(0, bob, 0) * CFrame.Angles(lean, mix(step * 0.24, 0.2, air), runner.Bank + mix(late * 0.05, 0, air))
	local function arm(side: number, forward: number, out: number): CFrame
		return torso * CFrame.new(side * 1.45, 0.5, 0) * CFrame.Angles(0, 0, side * out) * CFrame.Angles(forward, 0, 0) * CFrame.new(0, -0.5, 0)
	end
	local function leg(side: number, forward: number): CFrame
		return CFrame.new(side * 0.5, bob - 1, 0) * CFrame.Angles(forward, 0, runner.Bank * 0.5) * CFrame.new(0, -1, 0)
	end
	-- One leg far ahead, and the arms thrown up and back like wings. They close again on the way down.
	local stride = mix(0.7, 1.15, (rise + 1) / 2)
	local spread = math.acos(1 - math.max(runner.Give, 0) / 2) -- straight legs have to go apart to get lower
	local carries = runner.Box ~= nil
	local held = math.rad(80) + 0.05 * late
	return {
		Torso = torso,
		Head = torso * CFrame.new(0, 1, 0) * CFrame.Angles(-lean * 0.8, mix(-last * 0.2, -0.16, air), -runner.Bank * 0.6) * CFrame.new(0, 0.5, 0),
		["Right Arm"] = arm(1, if carries then held else mix(-late * 1.25, -0.9 + 0.5 * rise + wild, air), if carries then 0 else mix(0.12, 0.75, air)),
		["Left Arm"] = arm(-1, if carries then held else mix(late * 1.25, 1.5 + 0.6 * rise - wild, air), if carries then 0 else mix(0.12, 0.5, air)),
		["Right Leg"] = leg(1, mix(step * 1.05 + spread, stride + 0.5 * wild, air)),
		["Left Leg"] = leg(-1, mix(-step * 1.05 - spread, -stride * 0.85 - 0.5 * wild, air)),
	}
end

-- Both arms up, waving, after they made it.
local function addCheer(limbs: HeroIdles.Places, index: number)
	local torso = limbs.Torso
	for _, side in { 1, -1 } do
		local wave = math.sin(now * 9 + index + side * 0.6) * 0.3
		limbs[if side == 1 then "Right Arm" else "Left Arm"] = torso * CFrame.new(side * 1.45, 0.5, 0)
			* CFrame.Angles(0, 0, side * (0.35 + wave)) * CFrame.Angles(math.rad(172), 0, 0) * CFrame.new(0, -0.5, 0)
	end
end

local parts: { BasePart }, places: { CFrame } = {}, {}

-- Puts one hero somewhere. feet is where it stands, and still says whether it is resting there. falls and cheers go
-- from 0 to 1.
local function draw(runner: Runner, feet: Vector3, facing: CFrame, isInAir: boolean, isStill: boolean, spin: CFrame, deltaTime: number, falls: number, cheers: number)
	local last = runner.Last
	local moved = if last then ((feet - last) * Vector3.new(1, 0, 1)).Magnitude else 0
	runner.Last = feet
	runner.Stride += math.min(moved, 4) / STEP
	local frame = math.clamp(deltaTime, 1e-3, LONGEST_FRAME)
	local turned = runner.Facing.LookVector:Cross(facing.LookVector).Y
	runner.Facing = runner.Facing:Lerp(facing, 1 - math.exp(-9 * frame))
	runner.Bank += (math.clamp(turned, -1, 1) * 0.45 * (1 - runner.Rest) - runner.Bank) * (1 - math.exp(-8 * frame))
	runner.Rest = math.clamp(runner.Rest + (if isStill then 1 else -1) * frame / REST_TIME, 0, 1)
	local rest = smooth(runner.Rest)

	-- The legs give way when they come down, and spring back.
	local wasRising = runner.Rise
	local height = runner.Height or feet.Y
	runner.Height = feet.Y
	runner.Rise += ((feet.Y - height) / frame - runner.Rise) * (1 - math.exp(-20 * frame))
	if wasRising < -6 and not isInAir and runner.Air > 0.5 then
		runner.GiveSpeed = math.min(-wasRising * 0.3, 8)
		runner.Rise = 0
	end
	runner.GiveSpeed += (-runner.Give * GIVE_PULL - runner.GiveSpeed * GIVE_CALM) * frame
	runner.Give = math.clamp(runner.Give + runner.GiveSpeed * frame, -0.15, GIVE_MOST)
	runner.Air += ((if isInAir then 1 else 0) - runner.Air) * (1 - math.exp(-AIR_SPEED * frame))

	local hop = if runner.Idle then 0 else (1 - rest) * (1 - runner.Air) * (1 - math.cos(runner.Stride * 4 * math.pi)) * 0.35
	local body = CFrame.new(feet + Vector3.new(0, FEET + hop, 0)) * runner.Facing * spin
	local model = runner.Model
	local root = model.PrimaryPart :: BasePart
	if runner.Idle then
		local limbs = getRun(runner, falls)
		if rest > 0 then
			limbs = HeroIdles.mix(limbs, HeroIdles.getPlaces(runner.Idle, now), rest)
		end
		if cheers > 0 then
			local calm = table.clone(limbs)
			addCheer(limbs, runner.Lift * 5)
			limbs = HeroIdles.mix(calm, limbs, cheers)
		end
		model:PivotTo(body)
		HeroIdles.addLimbs(model, root, runner.Pieces, limbs, parts, places)
	else
		model:PivotTo(body)
	end
	local box = runner.Box
	if box then
		-- In the arms, and beside the hero while it rests.
		local held = body * CFrame.new(0, 0.35 - runner.Give, -1.75)
		local ground = CFrame.new(feet) * runner.Facing * CFrame.new(1.9, 0.78, -0.6)
		box:PivotTo(held:Lerp(ground, rest))
	end
end

-- The way from one place to a slightly later one.
local function getFacing(time: number, before: CFrame): CFrame
	local way = Squad.getPlan(stage, whole)
	local from, to = Squad.getPlace(way, time - 0.05), Squad.getPlace(way, time + 0.1)
	local step = (to - from) * Vector3.new(1, 0, 1)
	return if step.Magnitude > 0.05 then CFrame.lookAt(Vector3.zero, Vector3.new(step.X, 0, -step.Z)) else before
end

----------------------------------------------------------------------
-- The marker above the first hero
----------------------------------------------------------------------
local pin = Instance.new("Part")
pin.Name = "Marker"
pin.Size = Vector3.one * 0.2
pin.Transparency = 1
pin.Anchored = true
pin.CanCollide, pin.CanQuery, pin.CanTouch = false, false, false
local sign = Instance.new("BillboardGui")
sign.Name = "SquadMarker"
sign.Size = UDim2.fromOffset(30, 30)
sign.AlwaysOnTop = true
sign.LightInfluence = 0
sign.Parent = pin
local plate = Instance.new("Frame")
plate.Size = UDim2.fromScale(1, 1)
UiStyle.box(plate, UiStyle.Colors.Purple, 14, 2)
UiStyle.round(plate)
plate.Parent = sign
local symbol = UiStyle.icon(plate, "person-running", "隊", 18)
symbol.AnchorPoint = Vector2.new(0.5, 0.5)
symbol.Position = UDim2.fromScale(0.5, 0.5)

-- The middle of the player's own course while they are at home on the stage of the squad.
local function getMiddle(): number?
	local camera = Workspace.CurrentCamera
	if player:GetAttribute("PlayStage") ~= stage or not camera or (camera.CFrame.Position * Vector3.new(1, 0, 1)).Magnitude > 2000 then
		return nil
	end
	return Shurikens.getMiddle(player)
end

local function toWorld(middle: number, place: Vector3): Vector3
	local start = VillageData.Start
	return Vector3.new(middle + place.X, start.Y + place.Y, start.Z - place.Z)
end

local function update(deltaTime: number)
	now += math.min(deltaTime, LONGEST_FRAME)
	local middle = getMiddle()
	local plan = Squad.getPlan(stage, whole)
	local time: number? = if startedAt then Workspace:GetServerTimeNow() - startedAt else nil
	local after = 0 -- seconds since the trip ended
	local last = ending
	if last then
		after = now - last.Since
		time = if last.Kind == "Fell" then plan.Falls[last.Section].Time else whole
		if after > (if last.Kind == "Fell" then FALL_TIME else CHEER_TIME) then
			ending, last = nil, nil
			time = if startedAt then Workspace:GetServerTimeNow() - startedAt else nil
		end
	end
	local moment = time or 0
	if not middle or not time or #wanted == 0 then
		folder.Parent = nil
		if not time then
			clear()
		end
		return
	end
	folder.Parent = Workspace

	-- It never goes on past the end while the server hasn't said how it went.
	local first = Squad.getPlace(plan, math.clamp(moment, 0, whole))
	pin.Position = toWorld(middle, first) + Vector3.new(0, 8.5, 0)
	pin.Parent = if last then nil else folder

	local camera = Workspace.CurrentCamera :: Camera
	local isPlain = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	if isPlain or (camera.CFrame.Position - pin.Position).Magnitude > DRAW_DISTANCE then
		if built ~= "" then
			clear()
		end
		return
	end
	build()

	table.clear(parts)
	table.clear(places)
	for index, runner in runners do
		-- They stand beside each other while they rest, and run behind each other.
		local own = math.clamp(moment - (index - 1) * BEHIND, 0, whole)
		local place, leg = Squad.getPlace(plan, own)
		local cheers = 0
		local isStill = leg.Kind == "Rest" or own >= whole
		local side = BESIDE[(index - 1) % #BESIDE + 1]
		local edge = 0.6 -- seconds to walk to and from that place
		local spread = 0
		if own >= whole then
			spread = 1
		elseif isStill then
			spread = smooth(math.clamp(math.min(own - leg.Starts, leg.Ends - own) / edge, 0, 1))
			isStill = spread >= 1
		end
		local feet = toWorld(middle, place + Vector3.new(side * spread, 0, 0))
		local facing = getFacing(own, if leg.Kind == "Rest" then CFrame.identity else runner.Facing)
		local spin = CFrame.identity
		if last and last.Kind == "Fell" then
			-- Down between the houses, a little apart from each other.
			local fallen = math.max(after - (index - 1) * 0.12, 0)
			feet = toWorld(middle, plan.Falls[last.Section].At + Vector3.new(side * math.min(fallen * 1.5, 1), 0, fallen * 7 - (index - 1) * 1.5))
				- Vector3.new(0, GRAVITY / 2 * fallen * fallen, 0)
			spin = CFrame.Angles(-fallen * (3 + index), 0, fallen * side * 0.4)
			draw(runner, feet, runner.Facing, true, false, spin, deltaTime, math.min(fallen * 4, 1), 0)
			local box = runner.Box
			if box then
				box:PivotTo(CFrame.new(feet + Vector3.new(side * 0.4, 4 + fallen * 5, -2 - fallen * 3)) * CFrame.Angles(fallen * 5, fallen * 3, 0))
			end
			continue
		elseif last then
			local share = (after * 1.9 + index * 0.32) % 1 -- of one jump
			cheers = smooth(math.clamp(after / 0.3, 0, 1))
			feet += Vector3.new(0, 4 * share * (1 - share) * 1.9 * cheers, 0)
		end
		draw(runner, feet, facing, leg.Kind == "Leap" and not isStill, isStill, spin, deltaTime, 0, cheers)
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- How far along the course the last hero of the squad is, and which stage they run, while the player can see them.
-- Client/BossClient lets the Lantern Maw chase them too.
function SquadRun.getLast(): (number?, number)
	if not startedAt or ending or folder.Parent == nil then
		return nil, stage
	end
	local own = Workspace:GetServerTimeNow() - startedAt - (Numbers.Size - 1) * BEHIND
	return if own > 0 and own < whole then Squad.getPlace(Squad.getPlan(stage, whole), own).Z else nil, stage
end

function SquadRun.start()
	RunService.PreRender:Connect(update)
end

function SquadRun.update(state: Squad.State)
	local news = state.News
	local wasWaiting = startedAt ~= nil and Workspace:GetServerTimeNow() - startedAt > whole + CHEER_TIME
	if news and not news.Away and (news.Kind == "Fell" or (news.Kind == "Back" and not wasWaiting)) then
		ending = { Kind = news.Kind, Section = news.Section or 1, Since = now }
	end
	local trip = state.Trip
	startedAt = if trip then trip.StartedAt else nil
	if trip then
		ending = nil
		stage, whole = trip.Stage, trip.Time
		local pictures: { string }, heroes: { Squad.Hero } = {}, {}
		for _, key in trip.Heroes do
			for _, hero in state.Owned do
				if hero.Key == key then
					table.insert(pictures, Economy.getPicture(hero :: Squad.Hero))
					table.insert(heroes, hero :: Squad.Hero)
				end
			end
		end
		boxCount = math.min(Squad.getCarried(trip.Row, heroes), Numbers.MostCarried)
		wanted = pictures
	end
end

return SquadRun
