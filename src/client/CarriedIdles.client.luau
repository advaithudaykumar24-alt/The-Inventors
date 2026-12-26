--!strict
-- For show only: what the mystery heroes do while they are carried. Each of the five has a habit of
-- its own, by the place it gets from CarryPose: 1 in the arms, 2 and 3 in the box, 4 under the
-- right arm and 5 on top of the box. With a gamepass, 6 to 8 are a tower on top of that one. They look the same, so nothing here says who is inside.
--
-- The heroes weigh nothing and can't be bumped into, so moving them changes nothing in the game.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local R6Pose = require(script.Parent:WaitForChild("R6Pose"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local limb, body, mix, smooth = R6Pose.limb, R6Pose.body, R6Pose.mix, R6Pose.smooth

local HERO = "CarriedFighter" -- and a number. CarryService names them.
local ON_TOP = 5 -- the number of the one that sits on the box. The next ones sit on its head.
local DRAW_DISTANCE = 120
local LONGEST_FRAME = 1 / 20

local function wave(now: number, seconds: number, shift: number?): number
	return math.sin((now / seconds + (shift or 0)) * 2 * math.pi)
end

-- 0 most of the time. Goes up to 1, stays there and comes back once in a while.
local function sometimes(now: number, every: number, length: number): number
	local at = now % every
	return smooth(at / 0.5) * (1 - smooth((at - length + 0.5) / 0.5))
end

local IDLES: { (now: number) -> R6Pose.Pose } = {
	-- Lies on its belly like on a sofa: chin in both hands, and feet that lazily kick.
	function(now)
		local breath, kick = wave(now, 3.6), wave(now, 2.4)
		return {
			Body = body(8 + breath * 2, 0, wave(now, 7.2) * 3),
			Head = body(36 + breath * 3, wave(now, 7.2, -0.1) * 14, wave(now, 3.6, -0.15) * 6),
			RightArm = limb(150, 0, 24),
			LeftArm = limb(150, 0, -24),
			RightLeg = limb(-30 + kick * 24, 4),
			LeftLeg = limb(-30 - kick * 24, -4),
		}
	end,

	-- Hangs out of the box and lazily waves at whoever is behind.
	function(now)
		local sway = wave(now, 4)
		local hello = sometimes(now, 5.5, 3.2)
		local hand = wave(now, 0.8) * hello
		return {
			Body = body(0, sway * 6, sway * 4 - hello * 5),
			Head = body(4, sway * -8, sway * 5 + hello * 12),
			RightArm = limb(mix(24, 172, hello), mix(8, -20, hello) + hand * 22),
			LeftArm = limb(34 + wave(now, 4, -0.15) * 5, -8),
			RightLeg = limb(0, 3),
			LeftLeg = limb(0, -3),
		}
	end,

	-- Too cool for this: arms folded, nodding to a beat, and a slow look around.
	function(now)
		local beat = wave(now, 1.4) ^ 2
		local look = wave(now, 7.5)
		return {
			Body = body(5 - beat * 3, look * 7, wave(now, 2.8) * 3),
			Head = body(8 - beat * 13, look * 24, wave(now, 2.8, -0.1) * 5),
			RightArm = limb(66 - beat * 3, 0, 48),
			LeftArm = limb(56 - beat * 3, 0, -48),
			RightLeg = limb(0, 3),
			LeftLeg = limb(0, -3),
		}
	end,

	-- Pretends to swim through the air, without any hurry.
	function(now)
		local stroke = wave(now, 2.6)
		local kick = wave(now, 1.3)
		return {
			Body = body(0, stroke * 7, stroke * 5),
			Head = body(26 + wave(now, 2.6, -0.1) * 5, stroke * -10),
			RightArm = limb(112 + stroke * 52, 10),
			LeftArm = limb(112 - stroke * 52, -10),
			RightLeg = limb(-6 + kick * 20, 5),
			LeftLeg = limb(-6 - kick * 20, -5),
		}
	end,

	-- The lookout: a hand above the eyes, scanning from side to side. Now and then points the way.
	-- The box leans forward, so it leans back a little. Its legs are hidden: see hideLegs.
	function(now)
		local scan, lateScan = wave(now, 6), wave(now, 6, -0.06)
		local point = sometimes(now + 3, 9, 2.6)
		local breath = wave(now, 3)
		return {
			Body = body(17 + breath * 2 - point * 6, scan * 14 * (1 - point), 0, -0.1),
			Head = body(13, lateScan * 26 * (1 - point), breath * 3),
			RightArm = limb(134 + breath * 3, 0, 34),
			LeftArm = limb(mix(22, 94, point) + breath * 3, mix(-12, 0, point)),
			RightLeg = limb(0),
			LeftLeg = limb(0),
		}
	end,
}
-- The ones in the tower keep their balance, with both arms out. Each starts a little later.
for place = 1, 3 do
	table.insert(IDLES, function(now)
		local sway = wave(now, 2.8, place * 0.2)
		return {
			Body = body(0, 0, sway * 4),
			Head = body(4, wave(now, 5.6, place * 0.3) * 14, sway * -6),
			RightArm = limb(8, 82 + sway * 16),
			LeftArm = limb(8, -82 + sway * 16),
			RightLeg = limb(0),
			LeftLeg = limb(0),
		}
	end)
end

type Hero = {
	Joints: { [Motor6D]: CFrame }, -- with their own C0
	Size: number, -- of the hero, when those were read. CarryPose makes heroes smaller later.
	Shift: number, -- so two players' heroes don't move together
	Rests: boolean,
}

local heroes: { [Model]: Hero } = {}

-- CarryPose puts crossed legs on the box for the hero on top. It hides the real ones too, but only in
-- models without meshes inside their limbs, and otherwise they stick through the roof.
local function hideLegs(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and (part.Name == "Left Leg" or part.Name == "Right Leg") then
			part.Transparency = 1
		end
	end
end

local function meet(model: Model): Hero?
	local root = model:FindFirstChild("HumanoidRootPart")
	local joints = root and R6Pose.getJoints(root)
	if not joints then
		return nil -- still arriving, or not a jointed model
	end
	local own: { [Motor6D]: CFrame } = {}
	for _, joint in joints do
		own[joint] = joint.C0
	end
	return { Joints = own, Size = model:GetScale(), Shift = math.random() * 60, Rests = false }
end

local now = 0

RunService:BindToRenderStep("CarriedIdles", Enum.RenderPriority.Character.Value, function(deltaTime)
	now += math.min(deltaTime, LONGEST_FRAME)
	for model in heroes do
		if not model:IsDescendantOf(Workspace) then
			heroes[model] = nil
		end
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local calm = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	for _, player in Players:GetPlayers() do
		local character = player.Character
		for index, idle in IDLES do
			local model = character and character:FindFirstChild(HERO .. index)
			if not model or not model:IsA("Model") or not model:IsDescendantOf(Workspace) then
				break
			end
			local hero = heroes[model] or meet(model)
			if not hero then
				continue
			end
			if not heroes[model] and index >= ON_TOP then
				hideLegs(model)
			end
			heroes[model] = hero
			local size = model:GetScale()
			local isFar = (camera.CFrame.Position - model:GetPivot().Position).Magnitude > DRAW_DISTANCE
			local rests = calm or isFar
			-- Resting heroes only need their pose once, until CarryPose changes their size.
			if rests and hero.Rests then
				continue
			end
			hero.Rests = rests and size < 1
			local pose = idle(if rests then 1 else now + hero.Shift)
			for joint, usual in hero.Joints do
				local scaled = usual.Rotation + usual.Position * (size / hero.Size)
				joint.C0 = R6Pose.getPlace(pose, joint, scaled, size)
			end
		end
	end
end)
