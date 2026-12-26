--!strict
-- The abilities of the ten heroes of the Ninja Village, one each (AsianPo's list). PlayerMovement asks `use` when a
-- player presses the key of a hotbar slot, and this moves them from then on. The older abilities, by class, are
-- still in PlayerMovement and BasicMoves.
--
-- * PowerState: what is going on, on the Humanoid. Every other group and script reads it there.
-- * Numbers: how far, high and fast. Time and Cooldown are in Config.Abilities.
-- * Places: finds the ledge for the wire, the way for the roots, and safe ground for the crows.
-- * Roots: the path of Deep Forest Emergence.
--
-- It runs last of all groups that move a player, so it has the last word. Client/PowerMoves, PowerEffects and
-- PowerFocus show it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent
local Config = require(Shared.Config)
local GiantBeams = require(script.Parent.GiantBeams)
local Parkour = require(script.Parent.Parkour)
local Probe = require(script.Parent.Parkour.Probe)
local PowerState = require(script.Parent.PowerState)
local Shurikens = require(script.Parent.Shurikens)
local Toad = require(script.Parent.Toad)
local VillageData = require(ReplicatedStorage.Shared.VillageData)
local Numbers = require(script.Numbers)
local Places = require(script.Places)
local Roots = require(script.Roots)

local UP, OVER = Vector3.yAxis, Vector3.new(1, 0, 1)
local DO = PowerState.Does
local getNumber = PowerState.getNumber

local group = {}

export type Me = {
	Player: Player,
	Humanoid: Humanoid,
	Root: BasePart,
	Now: number,
	InAir: boolean,
	Way: Vector3, -- where they steer, or look
	More: number, -- how much stronger relics make this ability
	Scene: number, -- seconds of cutscene before it begins
}

-- Whether the player holds the key of an input action.
local function isHeld(player: Player, context: string, name: string): boolean
	local contexts = player:FindFirstChild("InputContexts")
	local home = if context == "CharacterContext" then contexts and contexts:FindFirstChild(context) else player:FindFirstChild(context)
	local action = home and home:FindFirstChild(name)
	return action ~= nil and (action :: InputAction):GetState() == true
end

local function getWay(humanoid: Humanoid, root: BasePart): Vector3
	local way = humanoid.MoveDirection * OVER
	if way.Magnitude < 0.1 then
		way = root.CFrame.LookVector * OVER
	end
	return if way.Magnitude > 0.01 then way.Unit else -Vector3.zAxis
end

-- 1 for the hero without relics, up to 1 + Numbers.Relics.
local function getMore(id: string, power: number): number
	local ability = (Config.Abilities :: any)[id]
	local own: number = (Config.AbilityPower :: any)[ability.Rarity] or 1
	local most = Config.MaxAbilityPower / own
	return 1 + Numbers.Relics * math.clamp((power / own - 1) / math.max(most - 1, 0.01), 0, 1)
end

local function fly(root: BasePart, humanoid: Humanoid, velocity: Vector3, deltaTime: number)
	humanoid.EvaluateStateMachine = false
	root.AssemblyAngularVelocity = Vector3.zero
	-- Gravity pulls until the next step.
	root.AssemblyLinearVelocity = velocity + UP * (Workspace.Gravity * deltaTime / 2)
end

local function face(root: BasePart, way: Vector3)
	if (way * OVER).Magnitude > 0.05 then
		root.CFrame = CFrame.lookAlong(root.Position, (way * OVER).Unit)
	end
end

local function begin(humanoid: Humanoid, what: number, a: Vector3?, b: Vector3?, c: Vector3?)
	humanoid:SetAttribute("PwDo", what)
	humanoid:SetAttribute("PwAt", time())
	humanoid:SetAttribute("PwA", a or Vector3.zero)
	humanoid:SetAttribute("PwB", b or Vector3.zero)
	humanoid:SetAttribute("PwC", c or Vector3.zero)
end

-- The ability doesn't move them any more.
local function finish(humanoid: Humanoid, root: BasePart, velocity: Vector3)
	humanoid:SetAttribute("PwDo", DO.None)
	humanoid:SetAttribute("PwSoft", time())
	humanoid.EvaluateStateMachine = true
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = velocity
end

local function guard(humanoid: Humanoid, seconds: number)
	humanoid:SetAttribute("PwGuard", math.max(getNumber(humanoid, "PwGuard"), time() + seconds))
end

-- Holds them still for the cutscene, where they are. Afterwards they fly, if there is a middle of the course for that, or
-- go on as fast as before.
local function beginScene(me: Me, middle: number?)
	local after = if middle then Vector3.new(middle, 0, 0) else me.Root.AssemblyLinearVelocity
	begin(me.Humanoid, DO.Scene, me.Root.Position, after, Vector3.new(me.Scene, if middle then 1 else 0, 0))
	guard(me.Humanoid, me.Scene + 0.3)
end

local function launch(humanoid: Humanoid, root: BasePart, velocity: Vector3)
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall) -- or the ground would hold them
	root.AssemblyLinearVelocity = velocity
end

local function getJump(high: number): number
	return math.sqrt(2 * Workspace.Gravity * high)
end

-- Blows away everything that can be moved: a shuriken, the toad's tongue, and spinning bars. BossChase sees PwBlast
-- and pushes the Lantern Maw back. way is for a blast that only goes forward.
local function blast(player: Player, humanoid: Humanoid, root: BasePart, reach: number, way: Vector3?)
	local now, place = time(), root.Position
	local function isHit(at: Vector3): boolean
		local offset = at - place
		if offset.Magnitude > reach then
			return false
		end
		return way == nil or offset.Magnitude < 8 or (offset * OVER).Unit:Dot(way) > 0.35
	end
	local hasHit = false
	local count, side = getNumber(root, "ShurikenCount"), getNumber(root, "ShurikenWay")
	local middle = Shurikens.getMiddle(player)
	if middle then
		local from = root:GetAttribute("ShurikenFrom")
		if count >= 1 and side ~= 0 and typeof(from) == "Vector3" and (from - place).Magnitude < reach then
			root:SetAttribute("ShurikenHit", count)
			root:SetAttribute("ShurikenWay", 0) -- 0 means that it was knocked away: see CarryService
			hasHit = true
		end
		local stage = player:GetAttribute("PlayStage")
		if type(stage) == "number" and stage >= Toad.FROM_STAGE then
			for index = 1, Toad.getCount(stage) do
				local spot, age = Toad.getSpot(stage, index, now)
				local tongue = Vector3.new(place.X, VillageData.Start.Y + spot.Up, VillageData.Start.Z - spot.Along)
				if age < Toad.PULLS and age > Toad.OPENS and isHit(tongue) and getNumber(humanoid, "PwToad") ~= spot.Visit then
					humanoid:SetAttribute("PwToad", spot.Visit)
					hasHit = true
				end
			end
		end
	end
	for _, part in CollectionService:GetTagged("MovingPart") do
		if part:IsA("BasePart") and part:GetAttribute("Motion") == "Spin" and now >= getNumber(part, "Away") then
			local home = part:GetAttribute("Home")
			if typeof(home) == "CFrame" and isHit(home.Position) then
				part:SetAttribute("Away", now + Numbers.Bounced) -- see CourseMotion
				hasHit = true
			end
		end
	end
	humanoid:SetAttribute("PwBlast", now)
	if hasHit then
		PowerState.bounce(humanoid)
	end
end

----------------------------------------------------------------------
-- Pressing the key. Each returns false if it can't be used here, which costs nothing.
----------------------------------------------------------------------
local USES: { [string]: (Me, any) -> boolean } = {}

USES.RescueRush = function(me: Me, ability: any): boolean
	me.Humanoid:SetAttribute("PwRush", me.Way)
	guard(me.Humanoid, ability.Time * me.More + Numbers.RescueRush.Safe)
	return true
end

USES.ChakraPunch = function(me: Me): boolean
	local numbers = Numbers.ChakraPunch
	me.Humanoid:SetAttribute("PwPunch", me.Way)
	guard(me.Humanoid, numbers.Guard * me.More)
	blast(me.Player, me.Humanoid, me.Root, numbers.Reach * me.More, me.Way)
	return true
end

USES.CloneBoost = function(me: Me): boolean
	local speed = me.Root.AssemblyLinearVelocity
	local up = getJump(me.Humanoid.JumpHeight * Numbers.CloneBoost.High * me.More)
	launch(me.Humanoid, me.Root, speed * OVER + UP * math.max(up, speed.Y))
	me.Humanoid:SetAttribute("PwSoft", me.Now)
	return true
end

USES.ByakuganFocus = function(): boolean
	return true
end

USES.WireShuriken = function(me: Me): boolean
	local to, by = Places.getLedge(me.Root.Position, me.Way, me.InAir, me.More, Probe.getParams(me.Root))
	if not to then
		return false
	end
	begin(me.Humanoid, DO.Wire, me.Root.Position, by, to)
	return true
end

USES.HeavenlyStomp = function(me: Me): boolean
	local dive = 0
	if me.InAir then
		local hit = Workspace:Raycast(me.Root.Position, -UP * Numbers.HeavenlyStomp.Deepest, Probe.getParams(me.Root))
		dive = if hit then 1 else 2 -- over a gap they stomp on the air
	end
	begin(me.Humanoid, DO.Stomp, me.Root.Position, me.Root.AssemblyLinearVelocity * OVER, Vector3.new(dive, me.More, 0))
	guard(me.Humanoid, Numbers.HeavenlyStomp.Guard + Numbers.HeavenlyStomp.Longest)
	return true
end

USES.CrowSubstitution = function(me: Me): boolean
	local safe = me.Humanoid:GetAttribute("PwSafe")
	if typeof(safe) ~= "Vector3" or not Places.getCourse(me.Player, me.Root.Position) or (safe - me.Root.Position).Magnitude < Numbers.CrowSubstitution.Least then
		return false
	end
	begin(me.Humanoid, DO.Crows, me.Root.Position, safe)
	guard(me.Humanoid, Numbers.CrowSubstitution.Time + 0.4)
	return true
end

USES.NineTailsRampage = function(me: Me, ability: any): boolean
	if me.Scene > 0 then
		beginScene(me)
	end
	guard(me.Humanoid, me.Scene + ability.Time * me.More)
	blast(me.Player, me.Humanoid, me.Root, 24)
	return true
end

USES.DeepForest = function(me: Me, ability: any): boolean
	if me.InAir or not Places.getCourse(me.Player, me.Root.Position) then
		return false
	end
	local path = Places.getPath(me.Player, me.Root.Position, Probe.getParams(me.Root))
	local wait = (if me.Scene > 0 then Numbers.Flips.Scene else Numbers.Flips.Plain).Fist
	if not path or not Roots.grow(me.Player, path, me.Now + wait, math.max(me.Scene, wait) - wait + ability.Time * me.More) then
		return false
	end
	if me.Scene > 0 then
		face(me.Root, path[math.min(4, #path)] - path[1])
		beginScene(me)
	end
	guard(me.Humanoid, me.Scene + ability.Time * me.More)
	blast(me.Player, me.Humanoid, me.Root, 40)
	return true
end

USES.PerfectSusanoo = function(me: Me, ability: any): boolean
	local middle = Places.getCourse(me.Player, me.Root.Position)
	if not middle then
		return false
	end
	if me.Scene > 0 then
		beginScene(me, middle)
	else
		begin(me.Humanoid, DO.Fly, Vector3.new(middle, me.Root.Position.Y, 0), Vector3.zero)
	end
	guard(me.Humanoid, me.Scene + ability.Time * me.More)
	return true
end

-- Whether the player can be held still for a cutscene. Not if they turned those off, in the middle of a parkour move, or
-- on a floor that moves away or crumbles.
local function canHold(player: Player, humanoid: Humanoid, root: BasePart): boolean
	if isHeld(player, "GameplayContext", "PlainPowerAction") or Parkour.isBusy(humanoid) then
		return false
	end
	local floor = Workspace:Raycast(root.Position, -UP * (Places.Feet + 1.5), Probe.getParams(root))
	return not floor or not (CollectionService:HasTag(floor.Instance, "MovingPart") or CollectionService:HasTag(floor.Instance, "CrumbleStep"))
end

-- Whether this kind of ability is made here.
function group.has(id: string): boolean
	return USES[id] ~= nil
end

-- A press of its key. Returns whether it was used.
function group.use(player: Player, humanoid: Humanoid, root: BasePart, id: string, power: number, inAir: boolean): boolean
	local now, ability = time(), (Config.Abilities :: any)[id]
	local use = USES[id]
	if not use or humanoid.Health <= 0 or root.Anchored or humanoid.Sit then
		return false
	end
	if id == "PerfectSusanoo" and PowerState.getDo(humanoid) == DO.Fly then
		if now - getNumber(humanoid, "PwAt") > Numbers.PerfectSusanoo.Cancel then
			local used = PowerState.get(humanoid, id)
			humanoid:SetAttribute("PwPerfectSusanoo", Vector2.new(used, now))
			humanoid:SetAttribute("PwGuard", now + 0.3)
		end
		return false
	end
	if now < PowerState.getReady(root.Parent, id) or PowerState.isHeld(humanoid) or Parkour.isHeld(humanoid, root) then
		return false
	end
	-- Focus and the cloak don't move them, so those also work in the middle of a move.
	if Parkour.isBusy(humanoid) and id ~= "ByakuganFocus" and id ~= "NineTailsRampage" then
		return false
	end
	local more = getMore(id, power)
	local scene = if canHold(player, humanoid, root) then (Numbers.Scenes :: any)[id] or 0 else 0
	local me: Me = { Scene = scene, Player = player, Humanoid = humanoid, Root = root, Now = now, InAir = inAir, Way = getWay(humanoid, root), More = more }
	if not use(me, ability) then
		return false
	end
	humanoid:SetAttribute(`Pw{id}`, Vector2.new(now, now + scene + ability.Time * more))
	root:SetAttribute("GlideEnds", 0)
	return true
end

----------------------------------------------------------------------
-- What moves the player, step by step
----------------------------------------------------------------------
local GOES: { [number]: (Player, Humanoid, BasePart, number, number) -> () } = {}

GOES[DO.Wire] = function(_: Player, humanoid: Humanoid, root: BasePart, age: number, deltaTime: number)
	local numbers = Numbers.WireShuriken
	local from, by, to = humanoid:GetAttribute("PwA") :: Vector3, humanoid:GetAttribute("PwB") :: Vector3, humanoid:GetAttribute("PwC") :: Vector3
	local long = (by - from).Magnitude + (to - by).Magnitude
	local whole = math.clamp(long / numbers.Speed, numbers.Least, numbers.Most)
	local share = math.min((age + deltaTime) / whole, 1)
	local place = Places.getCurve(from, by, to, share)
	local velocity = (place - root.Position) / deltaTime
	if age >= whole or (age > 0.1 and velocity.Magnitude > 260) then -- there, or something is in the way
		finish(humanoid, root, ((to - from) * OVER).Unit * 8)
		return
	end
	face(root, to - from)
	fly(root, humanoid, velocity, deltaTime)
end

GOES[DO.Stomp] = function(player: Player, humanoid: Humanoid, root: BasePart, age: number, deltaTime: number)
	local numbers = Numbers.HeavenlyStomp
	local over, how = humanoid:GetAttribute("PwB") :: Vector3, humanoid:GetAttribute("PwC") :: Vector3
	local isDiving = how.X == 1
	local lands = age >= numbers.Raise
	if isDiving and lands then
		local floor = Probe.floor(root.Position, Places.Feet + 0.5 + numbers.Dive * deltaTime, Probe.getParams(root))
		if not floor and age < numbers.Raise + numbers.Longest then
			fly(root, humanoid, -UP * numbers.Dive, deltaTime)
			return
		end
	end
	if not lands then
		fly(root, humanoid, UP * (if isDiving then 10 else 0), deltaTime)
		return
	end
	blast(player, humanoid, root, numbers.Reach * how.Y)
	guard(humanoid, numbers.Guard)
	finish(humanoid, root, over * 0.8 + UP * getJump(numbers.High * how.Y))
end

GOES[DO.Crows] = function(_: Player, humanoid: Humanoid, root: BasePart, age: number, deltaTime: number)
	local numbers = Numbers.CrowSubstitution
	local from, to = humanoid:GetAttribute("PwA") :: Vector3, humanoid:GetAttribute("PwB") :: Vector3
	local place = if age < numbers.Moves then from else to
	root.CFrame += place - root.Position
	fly(root, humanoid, Vector3.zero, deltaTime)
	if age >= numbers.Time then
		finish(humanoid, root, Vector3.zero)
	end
end

GOES[DO.Scene] = function(_: Player, humanoid: Humanoid, root: BasePart, age: number, deltaTime: number)
	local how = humanoid:GetAttribute("PwC") :: Vector3
	root.CFrame += (humanoid:GetAttribute("PwA") :: Vector3) - root.Position
	fly(root, humanoid, Vector3.zero, deltaTime)
	if age < how.X then
		return
	end
	if how.Y == 1 then
		local middle = (humanoid:GetAttribute("PwB") :: Vector3).X
		begin(humanoid, DO.Fly, Vector3.new(middle, root.Position.Y, 0), Vector3.zero)
	else
		finish(humanoid, root, humanoid:GetAttribute("PwB") :: Vector3)
	end
end

GOES[DO.Fly] = function(player: Player, humanoid: Humanoid, root: BasePart, age: number, deltaTime: number)
	local numbers = Numbers.PerfectSusanoo
	local middle = Places.getCourse(player, root.Position)
	if not PowerState.isOn(humanoid, "PerfectSusanoo") or not middle then
		finish(humanoid, root, root.AssemblyLinearVelocity * OVER * 0.6)
		return
	end
	local start = humanoid:GetAttribute("PwA") :: Vector3
	local now = humanoid:GetAttribute("PwB") :: Vector3
	local up = (if isHeld(player, "CharacterContext", "JumpAction") then 1 else 0) - (if isHeld(player, "GameplayContext", "RollAction") then 1 else 0)
	-- They rise as it grows around them, and by themselves over a wall that is in the way.
	local lift = if age < 0.45 then 14 else up * numbers.Up
	if up == 0 and humanoid.MoveDirection.Magnitude > 0.1 then
		local ahead = (humanoid.MoveDirection * OVER).Unit * numbers.Sees
		local params = Probe.getParams(root)
		if Workspace:Raycast(root.Position - UP * Places.Feet, ahead, params) or Workspace:Raycast(root.Position + UP * 2, ahead, params) then
			lift = numbers.Up
		end
	end
	local floor = Workspace:Raycast(root.Position, -UP * (Places.Feet + numbers.Hover), Probe.getParams(root))
	if floor then
		lift = math.max(lift, (Places.Feet + numbers.Hover - floor.Distance) * numbers.Float)
	end
	local wanted = humanoid.MoveDirection * OVER * numbers.Speed + UP * lift
	now = now:Lerp(wanted, 1 - math.exp(-deltaTime * numbers.Quick))
	if root.Position.Y > start.Y + numbers.High and now.Y > 0 then
		now *= OVER
	end
	humanoid:SetAttribute("PwB", now)
	face(root, humanoid.MoveDirection)
	fly(root, humanoid, now, deltaTime)
	if math.floor(age / numbers.Sweep) ~= math.floor((age - deltaTime) / numbers.Sweep) then
		blast(player, humanoid, root, numbers.Reach, getWay(humanoid, root))
	end
end

-- Twice the jump height during the rampage. PwJump holds the normal height, and the one that was set here. If it
-- is another one now, CarryService has just changed it.
local function boostJump(humanoid: Humanoid, factor: number)
	local last = humanoid:GetAttribute("PwJump")
	local isSet = typeof(last) == "Vector2" and last.Y > 0
	if factor == 1 and not isSet then
		return
	end
	local height = humanoid.JumpHeight
	local base = if typeof(last) == "Vector2" and last.Y > 0 and math.abs(height - last.Y) < 0.01 then last.X else height
	humanoid.JumpHeight = base * factor
	humanoid:SetAttribute("PwJump", Vector2.new(base, if factor > 1 then base * factor else 0))
end

local function hasAbility(player: Player, id: string): boolean
	for slot = 1, 5 do
		if player:GetAttribute(`Ability{slot}`) == id then
			return true
		end
	end
	return false
end

-- World 2: a beam of a giant that fires at a guarded player bounces off. It counts as used up, so GiantBeams, which
-- runs later, leaves them alone.
local function shieldFromBeam(player: Player, humanoid: Humanoid, root: BasePart, now: number)
	local period = GiantBeams.getPeriod(player)
	local count, start = getNumber(root, "ShurikenCount"), getNumber(root, "ShurikenStart")
	if not period or start == 0 or count < 1 or getNumber(root, "ShurikenHit") == count or getNumber(root, "ShurikenWay") == 0 then
		return
	end
	if now - GiantBeams.getTime(start, count, period) < GiantBeams.WARNING - 0.05 then
		return
	end
	root:SetAttribute("ShurikenHit", count)
	local place = root:GetAttribute("ShurikenFrom")
	if typeof(place) == "Vector3" and (place - root.Position).Magnitude < 9 then
		PowerState.bounce(humanoid)
	end
end

-- How many times faster the player runs, for PlayerMovement.
function group.getSpeed(humanoid: Humanoid): number
	return if PowerState.isOn(humanoid, "NineTailsRampage") then Numbers.NineTailsRampage.Speed else 1
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, deltaTime: number)
	local now, inAir = time(), humanoid.FloorMaterial == Enum.Material.Air
	local isRampage = PowerState.isOn(humanoid, "NineTailsRampage")
	boostJump(humanoid, if isRampage then Numbers.NineTailsRampage.Jump else 1)

	if PowerState.isGuarded(humanoid) then
		shieldFromBeam(player, humanoid, root, now)
	end

	local what = PowerState.getDo(humanoid)
	if what ~= DO.None then
		if humanoid.Health <= 0 or root.Anchored or Parkour.isHeld(humanoid, root) then
			finish(humanoid, root, root.AssemblyLinearVelocity)
		else
			GOES[what](player, humanoid, root, now - getNumber(humanoid, "PwAt"), deltaTime)
		end
		return
	end
	if humanoid.Health <= 0 or Parkour.isBusy(humanoid) or Parkour.isHeld(humanoid, root) then
		return
	end

	local speed = root.AssemblyLinearVelocity
	if PowerState.isOn(humanoid, "RescueRush") then
		local way = humanoid:GetAttribute("PwRush")
		if typeof(way) == "Vector3" then
			local _, ends = PowerState.get(humanoid, "RescueRush")
			local numbers = Numbers.RescueRush
			local fast = if now + deltaTime >= ends then numbers.After else numbers.Speed
			root.AssemblyLinearVelocity = way * fast + UP * (math.max(if inAir then 0 else speed.Y, numbers.Rise) + Workspace.Gravity * deltaTime / 2)
			if not inAir then
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			end
			humanoid:SetAttribute("PwSoft", now)
		end
	elseif now < PowerState.get(humanoid, "ChakraPunch") + Numbers.ChakraPunch.Lunge then
		local way = humanoid:GetAttribute("PwPunch")
		if typeof(way) == "Vector3" then
			root.AssemblyLinearVelocity = way * Numbers.ChakraPunch.Speed + UP * math.max(speed.Y, 0)
		end
	elseif isRampage and inAir then
		local wanted = humanoid.MoveDirection * OVER * humanoid.WalkSpeed
		local away = wanted - speed * OVER
		local most = Numbers.NineTailsRampage.Control * deltaTime
		root.AssemblyLinearVelocity = speed + (if away.Magnitude > most then away.Unit * most else away)
	end
	if isRampage then
		humanoid:SetAttribute("PwSoft", now)
	elseif not inAir and PowerState.isSoft(humanoid) and now - getNumber(humanoid, "PwSoft") > 0.15 then
		humanoid:SetAttribute("PwSoft", 0) -- they have landed
	end

	-- Five times a second is often enough to remember safe ground.
	if not inAir and math.floor(now * 5) ~= math.floor((now - deltaTime) * 5) and hasAbility(player, "CrowSubstitution") then
		if Places.getCourse(player, root.Position) then
			local safe = Places.getSafe(root.Position, getWay(humanoid, root), Probe.getParams(root))
			if safe then
				humanoid:SetAttribute("PwSafe", safe)
			end
		else
			humanoid:SetAttribute("PwSafe", nil)
		end
	end
end

function group.Simulate()
	Roots.step()
end

function group.Start()
	Roots.start()
end

return group
