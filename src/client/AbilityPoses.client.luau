--!strict
-- For show only: how every player moves when they use an ability. The moves are calm and clean, as if
-- it takes no effort. AbilityEffects adds the light, lines and dust.
--
-- The pose only exists while a frame is drawn. It is added to the joints just before drawing, and
-- taken away before the next physics step, so it never changes what a player bumps into. Joint
-- Transforms can't do that: the Animator sets those again in every step.
--
-- CarryPose does the same for players who carry heroes. This one has to start before it and end
-- after it. Then CarryPose adds its own pose on top, so the heroes stay in the arms and the box on
-- the back, and both follow the move. The other way round, a pose could get stuck.
--
-- To change a move, edit its function in MOVES. R6Pose explains the angles.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local AbilityEffects = require(script.Parent:WaitForChild("AbilityEffects"))
local R6Pose = require(script.Parent:WaitForChild("R6Pose"))

local limb, body, mix, smooth = R6Pose.limb, R6Pose.body, R6Pose.mix, R6Pose.smooth

local DRAW_DISTANCE = 200
local LONGEST_FRAME = 1 / 20 -- a slow frame moves a pose this many seconds at most

type Move = {
	Time: number, -- seconds, with the fades
	FadeIn: number,
	FadeOut: number,
	Pose: (now: number) -> R6Pose.Pose,
}

local MOVES: { [string]: Move } = {
	-- One slow, loose flip with the arms low, that ends upright with one knee up.
	Ninja = {
		Time = 0.85,
		FadeIn = 0.1,
		FadeOut = 0.3,
		Pose = function(now)
			local turned = smooth(now / 0.54)
			local open = smooth((now - 0.3) / 0.28)
			return {
				Body = body(-360 * turned + 5 * open),
				Head = body(mix(-16, 4, open)),
				RightArm = limb(mix(16, -14, open), mix(5, 20, open)),
				LeftArm = limb(mix(16, -14, open), mix(-5, -20, open)),
				RightLeg = limb(mix(58, 34, open), 2),
				LeftLeg = limb(mix(30, -10, open), -2),
			}
		end,
	},

	-- Slides forward side on, with one hand at the hip that flicks out, as if putting a sword away.
	Swordsman = {
		Time = 0.7,
		FadeIn = 0.08,
		FadeOut = 0.32,
		Pose = function(now)
			local flick = smooth((now - 0.1) / 0.24)
			return {
				Body = body(-24, mix(34, 10, flick), 0, -0.14),
				Head = body(16, mix(-34, -10, flick)),
				RightArm = limb(mix(44, -26, flick), mix(0, 26, flick), mix(46, 0, flick)),
				LeftArm = limb(mix(-22, -34, flick), -10),
				RightLeg = limb(38, 3),
				LeftLeg = limb(-30, -3),
			}
		end,
	},

	-- Stands on the air: hands open and low, one knee up, and a slow drift from side to side.
	Sorcerer = {
		Time = Config.Abilities.Sorcerer.Time + 0.3,
		FadeIn = 0.28,
		FadeOut = 0.3,
		Pose = function(now)
			local drift, late = math.sin(now * 3.4), math.sin(now * 3.4 - 0.8)
			return {
				Body = body(5 + 2 * late, 5 * drift, 4 * drift, 0.12 * late),
				Head = body(7, -4 * drift, 5 * late),
				RightArm = limb(14, 36 + 6 * late),
				LeftArm = limb(14, -36 - 6 * late),
				RightLeg = limb(32 + 4 * late, 2),
				LeftLeg = limb(-14 - 3 * late, -2),
			}
		end,
	},

	-- Dips once under the weight and rolls it up through the shoulders. CarryPose has the arms.
	Robot = {
		Time = 0.9,
		FadeIn = 0.14,
		FadeOut = 0.3,
		Pose = function(now)
			local rise = smooth((now - 0.2) / 0.3)
			local lean, wide = mix(-9, 6, rise), mix(27, 7, rise)
			return {
				Body = body(lean, 0, 7 * math.sin(math.clamp(now / 0.7, 0, 1) * 2 * math.pi), mix(-0.3, 0.05, rise)),
				Head = body(mix(-8, 8, rise), 0, 6 * rise),
				RightArm = limb(mix(20, 6, rise), 14),
				LeftArm = limb(mix(20, 6, rise), -14),
				RightLeg = limb(-lean, wide),
				LeftLeg = limb(-lean, -wide),
			}
		end,
	},
}
local PRESSED = { "Ninja", "Swordsman", "Sorcerer" }

type Playing = { Name: string, Now: number, Stopped: number?, Over: boolean }
type Someone = {
	Character: Model,
	Joints: { Motor6D },
	Ready: { [string]: number },
	Stack: number,
	Moves: { Playing }, -- the newest last
}

local people: { [BasePart]: Someone } = {}
local posed: { [Motor6D]: CFrame } = {} -- the joints that are changed right now, with their own C0

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function meet(player: Player, character: Model, root: BasePart): Someone?
	local joints = R6Pose.getJoints(root)
	if not joints then
		return nil -- still arriving
	end
	local ready: { [string]: number } = {}
	for _, class in PRESSED do
		ready[class] = getNumber(root, `{class}Ready`)
	end
	return { Character = character, Joints = joints, Ready = ready, Stack = getNumber(player, "StackCount"), Moves = {} }
end

local function hasRobot(player: Player): boolean
	for slot = 1, Config.AbilitySlots do
		if player:GetAttribute(`Ability{slot}`) == "Robot" then
			return true
		end
	end
	return false
end

local function start(someone: Someone, root: BasePart, name: string, isShown: boolean)
	if not isShown then
		return
	end
	for _, playing in someone.Moves do
		playing.Stopped = playing.Stopped or playing.Now
	end
	local playing: Playing = { Name = name, Now = 0, Over = false }
	table.insert(someone.Moves, playing)
	AbilityEffects.play(name, someone.Character, root, function()
		return not playing.Over and not playing.Stopped
	end)
end

local function listen(player: Player, root: BasePart, someone: Someone, isShown: boolean)
	for _, class in PRESSED do
		local ready = getNumber(root, `{class}Ready`)
		-- The server can correct the time a little, which isn't a new use.
		if ready > someone.Ready[class] + 1 then
			start(someone, root, class, isShown)
			someone.Ready[class] = ready
		end
	end
	local stack = getNumber(player, "StackCount")
	if stack > someone.Stack and hasRobot(player) then
		start(someone, root, "Robot", isShown)
	end
	someone.Stack = stack
end

-- How much of a move shows: it fades in and out, and is gone at 0.
local function getShare(playing: Playing, move: Move): number
	local fadesAt = math.min(move.Time - move.FadeOut, playing.Stopped or math.huge)
	return smooth(playing.Now / move.FadeIn) * (1 - smooth((playing.Now - fadesAt) / move.FadeOut))
end

local function stopAll(someone: Someone)
	for _, playing in someone.Moves do
		playing.Over = true
	end
	table.clear(someone.Moves)
end

local function pose(root: BasePart, someone: Someone, deltaTime: number)
	local shown: { { Share: number, Pose: R6Pose.Pose } } = {}
	for index = #someone.Moves, 1, -1 do
		local playing = someone.Moves[index]
		local move = MOVES[playing.Name]
		playing.Now += deltaTime
		-- Landing ends a glide early.
		if playing.Name == "Sorcerer" and not playing.Stopped and getNumber(root, "GlideEnds") == 0 then
			playing.Stopped = playing.Now
		end
		if playing.Now >= math.min(move.Time, (playing.Stopped or math.huge) + move.FadeOut) then
			playing.Over = true
			table.remove(someone.Moves, index)
		else
			table.insert(shown, 1, { Share = getShare(playing, move), Pose = move.Pose(playing.Now) })
		end
	end
	if #shown == 0 then
		return
	end
	for _, joint in someone.Joints do
		if not joint.Parent then
			continue
		end
		local usual = joint.C0
		local place = usual * joint.Transform
		for _, one in shown do
			place = place:Lerp(R6Pose.getPlace(one.Pose, joint, usual, 1), one.Share)
		end
		posed[joint] = usual
		joint.C0 = place * joint.Transform:Inverse()
	end
end

local function clear()
	for joint, usual in posed do
		joint.C0 = usual
	end
	table.clear(posed)
end

-- CarryPose works from PreRender to PreAnimation, so this comes before and after it.
RunService.PreSimulation:Connect(clear)
RunService:BindToRenderStep("AbilityPoses", Enum.RenderPriority.Character.Value, function(deltaTime)
	clear()
	for root, someone in people do
		if not root:IsDescendantOf(Workspace) then
			stopAll(someone)
			people[root] = nil
		end
	end
	local camera = Workspace.CurrentCamera
	local calm = GuiService.ReducedMotionEnabled
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not root or not root:IsDescendantOf(Workspace) then
			continue
		end
		local someone = people[root] or meet(player, character, root)
		if not someone then
			continue
		end
		people[root] = someone
		local isShown = not calm and camera ~= nil and (camera.CFrame.Position - root.Position).Magnitude <= DRAW_DISTANCE
		listen(player, root, someone, isShown)
		if not isShown then
			stopAll(someone)
		elseif #someone.Moves > 0 then
			pose(root, someone, math.min(deltaTime, LONGEST_FRAME))
		end
	end
end)
