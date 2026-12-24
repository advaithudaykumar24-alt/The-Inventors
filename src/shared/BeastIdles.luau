--!strict
-- How heroes move that are one mesh with bones inside, such as the nine-tailed fox. HeroIdles does
-- the same for R6 rigs. Client/HeroIdle plays these in the world, and Client/HeroCards in menus.
--
-- To give another hero like this an idle, add a function with its id to IDLES. Angles are in degrees
-- and seen from the whole hero, so it doesn't matter how a bone is turned: up, to its own left, and
-- tilted to its left. Heroes face -Z.

local HeroIdles = require(script.Parent.HeroIdles)

local wave, sometimes, ease = HeroIdles.wave, HeroIdles.sometimes, HeroIdles.ease

type Rest = { Place: Vector3, Axes: CFrame, Back: CFrame }

export type Beast = {
	Id: string,
	Scale: number,
	Bones: { [string]: { Bone } }, -- by name. With a modifier there are two meshes with the same bones.
	Rest: { [string]: Rest }, -- where they are in the mesh, as it was made
}

-- A pose in the making. Frames says how far each bone took along what hangs on it.
type Pose = { Beast: Beast, Frames: { [string]: CFrame }, Share: number }

local BeastIdles = {}

BeastIdles.Tag = "HeroBeast" -- on the meshes

local function turn(up: number, left: number?, tilt: number?): CFrame
	return CFrame.fromOrientation(math.rad(up), math.rad(left or 0), math.rad(tilt or 0))
end

-- The smallest turn from one direction to another.
local function between(from: Vector3, to: Vector3): CFrame
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-5 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, from:Dot(to)))
end

local function place(pose: Pose, name: string, parent: string?, change: CFrame)
	local beast = pose.Beast
	local rest = beast.Rest[name]
	if not rest then
		return
	end
	local frame = parent and pose.Frames[parent] or CFrame.identity
	pose.Frames[name] = frame * CFrame.new(rest.Place) * change * CFrame.new(-rest.Place)
	local transform = rest.Back * change * rest.Axes
	for _, bone in beast.Bones[name] do
		bone.Transform = transform
	end
end

-- Turns a bone around its joint, and can also move it by some studs. parent is the bone it hangs on.
local function set(pose: Pose, name: string, parent: string?, rotation: CFrame, move: Vector3?)
	local change = rotation + (move or Vector3.zero)
	place(pose, name, parent, if pose.Share < 1 then CFrame.identity:Lerp(change, pose.Share) else change)
end

-- Bends a leg, so its paw stays on its place whatever the body does. step is how many studs that
-- place is away from where the paw was made.
local function plant(pose: Pose, body: string, upper: string, lower: string, foot: string, step: Vector3)
	local rest = pose.Beast.Rest
	local top, middle, bottom = rest[upper], rest[lower], rest[foot]
	if not top or not middle or not bottom then
		return
	end
	local goal = bottom.Place + step * pose.Share
	local frame = pose.Frames[body] or CFrame.identity
	local thigh, shin = middle.Place - top.Place, bottom.Place - middle.Place
	local reach = goal - frame * top.Place
	local ahead = reach.Unit
	local far = math.min(reach.Magnitude, (thigh.Magnitude + shin.Magnitude) * 0.999)
	-- The knee keeps pointing where it does at rest.
	local straight = (bottom.Place - top.Place).Unit
	local knee = thigh - straight * thigh:Dot(straight)
	knee -= ahead * knee:Dot(ahead)
	knee = if knee.Magnitude > 1e-4 then knee.Unit else Vector3.zAxis
	local along = (thigh.Magnitude ^ 2 - shin.Magnitude ^ 2 + far ^ 2) / (2 * far)
	local aside = math.sqrt(math.max(thigh.Magnitude ^ 2 - along ^ 2, 0))
	local bent = ahead * along + knee * aside

	local thighTurn, shinTurn = between(thigh, bent), between(shin, ahead * far - bent)
	place(pose, upper, body, frame.Rotation:Inverse() * thighTurn)
	place(pose, lower, upper, thighTurn:Inverse() * shinTurn)
	place(pose, foot, lower, shinTurn:Inverse())
end

-- The bones of the nine tails, from the body to the tip. Side goes from -4 on the left to 4.
local tails: { { Side: number, Names: { string } } } = {}
for name, side in { C = 0, L1 = -1, L2 = -2, L3 = -3, L4 = -4, R1 = 1, R2 = 2, R3 = 3, R4 = 4 } do
	local names = {}
	for index = 1, 6 do
		names[index] = `Tail_{name}_{index}`
	end
	table.insert(tails, { Side = side, Names = names })
end

-- Tails that drift like smoke. A slow wave runs from the body to the tip of each one, and from tail
-- to tail. They sway in the fan they make together, and to the front and the back of it. seconds is
-- how long one wave takes, and size how far the tips go.
local function drift(pose: Pose, now: number, seconds: number, size: number, spread: number)
	local rest = pose.Beast.Rest
	local flow = now / seconds * 2 * math.pi
	for _, tail in tails do
		for index, name in tail.Names do
			local here, there = rest[name], rest[tail.Names[index + 1] or ""]
			local before = rest[tail.Names[index - 1] or ""]
			if not here then
				continue
			end
			local along = if there then there.Place - here.Place elseif before then here.Place - before.Place else Vector3.yAxis
			local across = along:Cross(Vector3.zAxis)
			local phase = flow - index * 0.7 + tail.Side * 0.55
			local power = math.rad((1.5 + index * 1.9) * size)
			local sway = CFrame.fromAxisAngle(Vector3.zAxis, math.sin(phase) * power - math.rad(tail.Side * spread / index))
			local bob = CFrame.fromAxisAngle(if across.Magnitude > 0.01 then across.Unit else Vector3.xAxis, math.cos(phase + tail.Side * 0.3) * power * 0.7)
			place(pose, name, nil, sway * bob)
		end
	end
end

local IDLES: { [string]: (pose: Pose, now: number) -> () } = {
	-- The Raging Fox just stands there, as if nobody here is worth its time: chest out, chin up, one
	-- paw in front. It breathes slowly and rolls its weight from side to side. Once in every loop of
	-- 12 seconds it gets bored, looks away, and lets its eyes come back to you.
	GearGuardian = function(pose, now)
		local time = now % 12
		local breath, late = wave(now, 4), wave(now, 4, -0.1)
		local shift, lateShift = wave(now, 12, 0.1), wave(now, 12, 0.04)
		local away = ease(time, 4.4, 6.4) - ease(time, 8.8, 10.8)
		local lateAway = ease(time, 4.7, 6.9) - ease(time, 9.1, 11.4)

		-- The hips hang a little lower than the shoulders, so it stands proud.
		local rest = pose.Beast.Rest
		local tall = rest.Hips.Place.Y - rest.BackPaw_L.Place.Y
		set(pose, "Hips", nil, turn(4 + breath * 0.5, shift * -3, shift * 4), Vector3.new(shift * -0.09, -0.155 + breath * 0.012, 0) * tall)
		set(pose, "Spine1", "Hips", turn(late * 0.6, lateShift * 2.5, lateShift * -1.5))
		set(pose, "Spine2", "Spine1", turn(late * 0.8, lateShift * 2.5 - away * 3, lateShift * -1.5))
		set(pose, "Chest", "Spine2", turn(1 + late * 1.6, away * -5, lateShift * -2))
		set(pose, "Ribs_L", "Spine2", CFrame.identity, Vector3.new(-0.025, 0, 0) * breath * tall)
		set(pose, "Ribs_R", "Spine2", CFrame.identity, Vector3.new(0.025, 0, 0) * breath * tall)
		local ahead, back = Vector3.new(0, 0, -0.12) * tall, Vector3.new(0, 0, 0.12) * tall
		plant(pose, "Hips", "BackUpperLeg_L", "BackLowerLeg_L", "BackAnkle_L", back)
		plant(pose, "Hips", "BackUpperLeg_R", "BackLowerLeg_R", "BackAnkle_R", Vector3.zero)
		plant(pose, "Chest", "FrontUpperLeg_L", "FrontLowerLeg_L", "FrontPaw_L", Vector3.zero)
		plant(pose, "Chest", "FrontUpperLeg_R", "FrontLowerLeg_R", "FrontPaw_R", ahead)

		-- The head is high, and looks down along its nose. The neck goes first, and the head follows.
		set(pose, "Neck", "Chest", turn(12 + late * 1.8 + away * 3, 5 - away * 24, shift * 2))
		set(pose, "Head", "Neck", turn(-9 - late * 1.2 + lateAway * 5, 5 - lateAway * 26, 5 - lateAway * 11))
		set(pose, "Jaw", "Head", turn(late * -1))
		set(pose, "FurMane", "Neck", turn(late * 4))
		set(pose, "FurChest", "Chest", turn(late * -5))
		for side, name in { [-1] = "L", [1] = "R" } do
			local flick = sometimes(now - 2.6 - side * 0.8, 12, 0.45) + sometimes(now - 7.6 - side * 0.3, 12, 0.4)
			set(pose, `Ear1_{name}`, "Head", turn(-late * 2 + flick * 20 + lateAway * 5, 0, side * flick * 9))
			set(pose, `Ear2_{name}`, `Ear1_{name}`, turn(-late * 2 + flick * 12))
			set(pose, `FurCheek_{name}`, "Head", turn(0, side * late * 2))
		end

		-- The tails never stop, also while the fox walks.
		drift(pose, now, 6, 1, wave(now, 12) * 3)
	end,
}

function BeastIdles.has(id: string): boolean
	return IDLES[id] ~= nil
end

-- Finds the bones of a hero. Nothing for other heroes, and while some bones haven't arrived yet.
function BeastIdles.read(model: Model): Beast?
	local id = model:GetAttribute("Beast")
	if type(id) ~= "string" or not IDLES[id] then
		return nil
	end
	local beast: Beast = { Id = id, Scale = model:GetScale(), Bones = {}, Rest = {} }
	local count = 0
	local function walk(parent: Instance, frame: CFrame)
		for _, bone in parent:GetChildren() do
			if bone:IsA("Bone") then
				count += 1
				local here = frame * bone.CFrame
				if not beast.Bones[bone.Name] then
					beast.Bones[bone.Name] = {}
					beast.Rest[bone.Name] = { Place = here.Position, Axes = here.Rotation, Back = here.Rotation:Inverse() }
				end
				table.insert(beast.Bones[bone.Name], bone)
				walk(bone, here)
			end
		end
	end
	for _, part in model:GetChildren() do
		if part:HasTag(BeastIdles.Tag) then
			walk(part, CFrame.identity)
		end
	end
	return if count > 0 and count >= (model:GetAttribute("Bones") :: number? or 0) then beast else nil
end

-- Puts all bones where they belong at this time. share is 0 for a hero on its way, which only moves
-- its tails, and 1 for the whole idle.
function BeastIdles.pose(beast: Beast, now: number, share: number)
	IDLES[beast.Id]({ Beast = beast, Frames = {}, Share = share }, now)
end

return BeastIdles
