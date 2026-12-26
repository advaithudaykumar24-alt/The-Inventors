--!strict
-- The cutscenes. Every Arcane hero has its own. Ascendant heroes share a short one in their own
-- colours, except the Raging Fox (FoxScene) and the Wood Ninja (ForestScene). Build makes the set and returns a function that moves it:
--   t is the time in the scene, which stops at Time, when the hero is revealed
--   r is the time since the reveal, or nil before it
-- Everything is worked out from t and r, so a scene can be skipped at any moment.
-- To add one, use the hero's id. Without one, a hero gets the shared scene.

local ForestScene = require(script.Parent:WaitForChild("ForestScene"))
local FoxScene = require(script.Parent:WaitForChild("FoxScene"))
local AncientCard = require(script.Parent:WaitForChild("AncientCard"))
local RevealStage = require(script.Parent:WaitForChild("RevealStage"))

type Stage = any -- a RevealStage
-- A card with its own frame, which stays until the player clicks it. Light is for the shaking: how hot the
-- card gets, from 0 to 1. Show gets the text when the card has flipped over, puts it in its place, and
-- draws what is on the card. Hover says when the pointer comes and goes.
export type CardLook = {
	Light: (power: number) -> (),
	Show: (name: TextLabel, rarity: TextLabel, new: TextLabel?) -> (),
	Hover: (isHovering: boolean) -> (),
}
export type Scene = {
	Time: number,
	Build: (s: Stage) -> (t: number, r: number?) -> (),
	Dress: ((box: Frame) -> CardLook)?, -- puts a frame around the card, just before it shakes
	Title: string?, -- for heroes without a title in Shared/Fighters
	-- The last shot: how much further away the camera is, how high it is, and how high it looks.
	Shot: { Far: number, From: number, At: number }?,
	Headline: string?, -- shown instead of the hero's name and title, with the rarity below it
	-- For a hero who is in view before the reveal: how many seconds the last shot stays. There is no flash.
	Stay: number?,
}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ramp = RevealStage.ramp
local PI = math.pi
local WHITE = Color3.new(1, 1, 1)
local FAR = C(0, -140, 0) -- out of sight

local function mix(a: number, b: number, share: number): number
	return a + (b - a) * share
end

local scenes: { [string]: Scene } = {}

scenes.GearGuardian = FoxScene
scenes.RootQueen = ForestScene

-- The moon rises over still water, and is cut in two.
scenes.MoonlitMaster = {
	Time = 7.5,
	Build = function(s)
		s:sky(rgb(10, 14, 38))
		s:stars(80, rgb(170, 190, 255))
		s:part(V(320, 1, 260), C(0, -0.6, 60), rgb(14, 20, 52))
		local moon = s:disc(46, FAR, rgb(214, 222, 250))
		local craters = {}
		for index, spot in { { -9, 8, 8 }, { 8, 2, 11 }, { -4, -11, 6 }, { 12, 13, 5 } } do
			craters[index] = { Part = s:disc(spot[3], FAR, rgb(184, 194, 232)), X = spot[1], Y = spot[2] }
		end
		local shine = {}
		for index = 1, 14 do
			shine[index] = s:part(V(10, 0.2, 0.7), FAR, rgb(150, 165, 225))
		end
		local clouds = {}
		for index = 1, 8 do
			local y = 4 + index * 4.2
			clouds[index] = { Part = s:part(V(34 - index, 3.2, 1), FAR, rgb(24, 30, 66)), Y = y, Side = if index % 2 == 0 then 1 else -1 }
		end
		local slashes = {}
		for index, tilt in { 0.55, -0.55 } do
			slashes[index] = { Part = s:part(V(1, 0.7, 0.3), FAR, WHITE), Tilt = tilt, At = 5.3 + index * 0.55 }
		end
		local petals = s:sparks(V(0, 3, 0), { A = rgb(200, 215, 255), B = rgb(110, 130, 255), Size = 1.4, Life = 2.5, Speed = 22, Burst = 30 })
		s:say(0.8, "The water is still...")
		s:say(3, "Someone is standing in the moonlight")
		s:say(5.6, "")
		s:at(5.85, function()
			s:boom(0.3, 0.15)
		end)
		s:at(6.4, function()
			s:boom(0.4, 0.2)
		end)

		return function(t, r)
			local height = mix(-24, 17, ramp(t, 0.3, 4.8))
			s:moveDisc(moon, C(0, height, 100))
			for _, crater in craters do
				s:moveDisc(crater.Part, C(crater.X, height + crater.Y, 99.5))
			end
			for index, part in shine do
				local wide = (5 + index * 1.7) * ramp(t, 1, 4) * (0.8 + 0.2 * math.sin(t * 2 + (r or 0) * 2 + index * 1.7))
				part.Size = V(math.max(wide, 0.05), 0.2, 0.5 + index * 0.12)
				s:move(part, C(math.sin(index * 2.1 + t) * 0.8, 0, 6 + index * 5.5))
			end
			for index, cloud in clouds do
				local away = 8 + index * 0.8 + 60 * ramp(t, 2.6, 6)
				s:move(cloud.Part, C(cloud.Side * away, cloud.Y, 90 - index))
			end
			for _, slash in slashes do
				local grow = ramp(t, slash.At, slash.At + 0.12)
				slash.Part.Size = V(math.max(90 * grow, 0.05), math.max(0.8 * (1 - ramp(t + (r or 0), slash.At + 0.2, slash.At + 1.6)), 0.05), 0.3)
				s:move(slash.Part, if grow > 0 then C(0, 15, 60) * A(0, 0, slash.Tilt) else FAR)
			end
			local near = ramp(t, 0, 6.5)
			s:look(V(0, mix(1, 2.2, near), mix(-42, -17, near)), V(0, mix(6, 5, near), 10), 48)
		end
	end,
}

-- Day and night close in from both sides, and a sword falls where they meet.
scenes.TwilightEdge = {
	Time = 7,
	Build = function(s)
		s:sky(rgb(30, 18, 52))
		local day = s:part(V(130, 220, 1), FAR, rgb(240, 120, 175))
		local night = s:part(V(130, 220, 1), FAR, rgb(34, 34, 96))
		local sun, moon = s:disc(26, FAR, rgb(255, 205, 110)), s:disc(26, FAR, rgb(190, 200, 255))
		s:part(V(200, 2, 40), C(0, -1, 10), rgb(46, 32, 78), "Studs")
		local sword = {
			{ s:part(V(1.7, 24, 0.7), FAR, rgb(24, 18, 44), "Metal"), C(0.85, 15, 0) },
			{ s:part(V(1.7, 24, 0.7), FAR, rgb(255, 130, 220)), C(-0.85, 15, 0) },
			{ s:part(V(9, 1.4, 1.6), FAR, rgb(255, 205, 80), "Metal"), C(0, 27.5, 0) },
			{ s:part(V(1.2, 6, 1.2), FAR, rgb(24, 18, 44), "Flat"), C(0, 31, 0) },
			{ s:ball(2.4, FAR, rgb(255, 170, 235)), C(0, 35, 0) },
		}
		local rocks = {}
		for index = 1, 14 do
			rocks[index] = { Part = s:part(V(1, 1, 1) * s.Random:NextNumber(0.7, 1.8), FAR, rgb(80, 58, 125), "Studs"), Turn = index / 14 * 2 * PI, Speed = s.Random:NextNumber(5, 10) }
		end
		local glow = s:sparks(V(0, 1, 7), { A = rgb(255, 150, 225), B = rgb(120, 140, 255), Size = 1.3, Life = 1.6, Speed = 26 })
		s:say(0.6, "The day wants to stay")
		s:say(2.2, "The night wants to begin")
		s:say(4.6, "Only one blade decides")
		s:at(5.2, function()
			s:boom(1.1, 0.35, rgb(255, 200, 240))
			glow:Emit(40)
		end)

		return function(t, r)
			local close = ramp(t, 0, 4.4)
			s:move(day, C(mix(150, 65, close), 40, 95))
			s:move(night, C(mix(-150, -65, close), 40, 95))
			local apart = mix(70, 13.2, close)
			s:moveDisc(sun, C(apart, 20 + 6 * math.sin(close * PI), 92))
			s:moveDisc(moon, C(-apart, 20 + 6 * math.sin(close * PI), 92))
			local fall = math.clamp((t - 4.8) / 0.4, 0, 1)
			for _, piece in sword do
				s:move(piece[1] :: BasePart, if fall > 0 then C(0, mix(80, -1, fall * fall), 8) * (piece[2] :: CFrame) else FAR)
			end
			local fly = math.max(t - 5.2, 0) + (r or 0)
			for _, rock in rocks do
				local away = 2 + rock.Speed * fly
				local y = math.max(rock.Speed * 1.3 * fly - 14 * fly * fly, 0)
				s:move(rock.Part, if fly > 0 then C(math.sin(rock.Turn) * away, y, 8 + math.cos(rock.Turn) * away * 0.6) * A(fly * 3 * math.min(y, 1), rock.Turn, 0) else FAR)
			end
			local near = ramp(t, 4.6, 7)
			s:look(V(mix(-6, 0, ramp(t, 0, 5)), mix(3, 2, near), mix(-30, -15, near)), V(0, mix(12, 5, near), 8), 52)
		end
	end,
}

-- A comet circles the stage, comes closer, and chooses to land.
scenes.CometSage = {
	Time = 6.6,
	Build = function(s)
		s:sky(rgb(9, 12, 40))
		s:stars(130, rgb(140, 220, 255))
		s:part(V(2, 34, 34), C(0, -1, 2) * A(0, 0, PI / 2), rgb(52, 60, 118), "Flat", Enum.PartType.Cylinder)
		local comet = {}
		for index = 0, 22 do
			local share = index / 22
			comet[index + 1] = s:ball(mix(3.4, 0.4, share), FAR, WHITE:Lerp(rgb(70, 110, 255), math.min(share * 1.6, 1)))
			comet[index + 1].Transparency = share * 0.7
		end
		local set = s:ring(28, 0.6, 0.5, rgb(140, 255, 255))
		local dust = s:sparks(V(0, 1, 0), { A = WHITE, B = rgb(110, 200, 255), Size = 1.6, Life = 2.2, Speed = 34 })
		s:placeHero(FAR)
		s:say(0.7, "Most comets only pass by...")
		s:say(3.6, "This one is coming back")
		s:at(6.5, function()
			s:boom(1.4, 1, rgb(200, 245, 255))
			dust:Emit(70)
		end)

		local function path(u: number): Vector3
			local left = 1 - math.clamp(u, 0, 1)
			local turn = u * 2.6 * 2 * PI + 0.6
			local radius = 75 * left ^ 1.2
			return V(math.sin(turn) * radius, 3 + 42 * left ^ 1.6, 22 * left + math.cos(turn) * radius * 0.7)
		end
		return function(t, r)
			local u = (t / 6.6) ^ 1.25
			for index, ball in comet do
				s:move(ball, if r then FAR else C(path(math.max(u - (index - 1) * 0.007, 0))))
			end
			set(if r then C(0, 0.3, 0) else FAR, 1 + (r or 0) * 26, math.min((r or 0) * 1.1, 1))
			local target = path(u)
			local follow = 0.55 * (1 - ramp(t, 4.8, 6.3))
			s:look(V(0, 3, -26), V(0, 6, 4):Lerp(target, follow), mix(62, 48, ramp(t, 4, 6.5)))
		end
	end,
}

-- Something wakes up behind two huge doors.
scenes.TitanZero = {
	Time = 7.4,
	Build = function(s)
		local red, plate = rgb(255, 60, 60), rgb(58, 60, 76)
		s:sky(rgb(12, 10, 16))
		s:part(V(120, 2, 90), C(0, -1, 10), rgb(44, 46, 58), "Studs")
		local back = s:disc(18, C(0, 6, 22), red)
		local doors = {}
		for _, side in { -1, 1 } do
			local pieces = { { s:part(V(16, 30, 2), FAR, plate, "Studs"), C(side * 8, 15, 0) } }
			for row = 0, 3 do
				table.insert(pieces, { s:part(V(12, 1, 0.5), FAR, rgb(34, 35, 46), "Flat"), C(side * 8.4, 5 + row * 6, -1.2) })
				table.insert(pieces, { s:part(V(2.4, 1, 0.5), FAR, rgb(255, 185, 50)), C(side * (3 + row * 3), 1.5, -1.2) * A(0, 0, side * 0.6) })
			end
			table.insert(doors, { Side = side, Pieces = pieces })
			s:part(V(60, 60, 4), C(side * 46, 30, -5), rgb(40, 41, 54), "Studs")
		end
		s:part(V(40, 30, 4), C(0, 45, -5), rgb(40, 41, 54), "Studs")
		local seam = s:part(V(0.3, 30, 0.3), C(0, 15, -5), red)
		local lamps = { s:ball(2.2, C(-18.5, 17, -8), red), s:ball(2.2, C(18.5, 17, -8), red) }
		local visor = s:part(V(1.2, 0.18, 0.1), FAR, red)
		local steam = {}
		for index, side in { -1, 1 } do
			steam[index] = s:sparks(V(side * 9, 0.5, -7), { Texture = "smoke_main.dds", A = rgb(210, 200, 210), B = rgb(120, 110, 125), Size = 4, Life = 1.6, Speed = 14, Spread = 25, Pull = V(0, 6, 0), Light = 0.1 })
		end
		local sparks = s:sparks(V(0, 4, 1), { Texture = "SquareParticle.png", A = rgb(255, 190, 110), B = red, Size = 0.5, Life = 1.4, Speed = 30, Pull = V(0, -30, 0), Burst = 30 })
		s:say(0.5, "Power: 3%")
		s:say(1.6, "Power: 41%")
		s:say(2.6, "Power: 100%")
		s:say(3.6, "Warning: Do not open this door")
		s:say(5.4, "")
		for _, at in { 1.6, 2.6, 3.6 } do
			s:at(at, function()
				s:boom(0.35, 0)
			end)
		end
		s:at(4.4, function()
			s:boom(0.9, 0)
			for _, cloud in steam do
				cloud:Emit(16)
			end
		end)

		return function(t, r)
			local open = 17 * ramp(t, 4.4, 6.6)
			local rattle = if t > 3 and t < 4.4 and not s.Calm then math.sin(t * 60) * 0.12 else 0
			for _, door in doors do
				for _, piece in door.Pieces do
					s:move(piece[1] :: BasePart, C(door.Side * open + rattle, 0, -5) * (piece[2] :: CFrame))
				end
			end
			seam.Transparency = if open > 0.1 then 1 else 1 - ramp(t, 0.5, 2.6)
			for _, lamp in lamps do
				lamp.Color = rgb(70, 16, 20):Lerp(red, 0.5 + 0.5 * math.sin(t * 5 + (r or 0) * 2))
			end
			back.Color = rgb(120, 22, 30):Lerp(red, ramp(t, 5, 7))
			s:move(visor, if t > 6.3 and not r then C(0, 4.78, -0.95) else FAR)
			local near = ramp(t, 4.6, 7.2)
			s:look(V(0, mix(5, 2.4, near), mix(-44, -16, near)), V(0, mix(12, 4.6, near), 0), 50)
		end
	end,
}

-- The sun goes dark, and something with a golden mask is standing in front of it.
scenes.EclipsePhantom = {
	Time = 7.6,
	Build = function(s)
		local gold = rgb(255, 205, 95)
		s:stars(70, rgb(255, 225, 160))
		s:part(V(320, 2, 200), C(0, -1, 40), rgb(22, 14, 30), "Flat")
		local rays = {}
		for index = 1, 24 do
			rays[index] = { Part = s:part(V(1.3, 1, 0.3), FAR, gold:Lerp(rgb(255, 110, 60), index % 3 / 3)), Turn = index / 24 * 2 * PI, Long = if index % 3 == 0 then 26 elseif index % 2 == 0 then 16 else 11 }
		end
		s:disc(40, C(0, 17, 100), gold)
		local shade = s:disc(37.5, FAR, rgb(6, 4, 10))
		local eyes = {}
		for index, side in { -1, 1 } do
			eyes[index] = { Part = s:part(V(0.36, 0.1, 0.1), FAR, rgb(255, 90, 50)), Side = side }
		end
		local ash = s:sparks(V(0, 0, 6), { A = gold, B = rgb(150, 70, 255), Size = 0.8, Life = 3, Speed = 5, Rate = 18, Pull = V(0, 3, 0), Area = V(40, 1, 16) })
		local burst = s:sparks(V(0, 4, 0), { A = gold, B = rgb(150, 70, 255), Size = 1.5, Life = 2, Speed = 30, Burst = 35 })
		ash.Enabled = false
		s:say(0.6, "Don't look at the sun")
		s:say(3, "It is looking at you")
		s:say(5.8, "")
		s:at(4.6, function()
			s:boom(0.6, 0.3, gold)
			ash.Enabled = true
		end)

		return function(t, r)
			local cover = ramp(t, 0.4, 4.6)
			s:sky(rgb(205, 110, 60):Lerp(rgb(16, 9, 24), cover))
			s:moveDisc(shade, C(mix(-62, 0, cover), mix(30, 16.7, cover), 95))
			local time = t + (r or 0)
			local out = ramp(t, 4.6, 5.3)
			for _, ray in rays do
				local long = math.max(ray.Long * out * (0.85 + 0.15 * math.sin(time * 3 + ray.Turn * 5)), 0.05)
				ray.Part.Size = V(1.5, long, 0.3)
				s:move(ray.Part, C(0, 17, 102) * A(0, 0, ray.Turn + time * 0.08) * C(0, 19 + long / 2, 0))
			end
			local open = ramp(t, 6.1, 6.5)
			for _, eye in eyes do
				eye.Part.Size = V(0.4, math.max(0.24 * open, 0.05), 0.1)
				s:move(eye.Part, if open > 0 and not r then C(eye.Side * 0.37, 4.55, -1.1) * A(0, 0, eye.Side * 0.3) else FAR)
			end
			local near = ramp(t, 4.6, 7.4)
			s:look(V(0, mix(2, 4, near), mix(-34, -9, near)), V(0, mix(10, 4.6, near), 0), 52)
		end
	end,
}

-- One leaf falls, then a thousand. Which of the shadows is real?
scenes.LeafShadow = {
	Time = 7.4,
	Build = function(s)
		s:sky(rgb(44, 26, 30))
		s:part(V(200, 2, 160), C(0, -1, 30), rgb(62, 44, 40), "Studs")
		for index = 1, 14 do
			local side = if index % 2 == 0 then 1 else -1
			local x, z = side * s.Random:NextNumber(11, 44), 12 + index * 4.5
			s:part(V(4, 60, 4), C(x, 29, z) * A(0, index, 0), rgb(36, 22, 28):Lerp(rgb(70, 38, 36), index / 14), "Studs")
		end
		s:disc(34, C(0, 14, 95), rgb(255, 150, 70))
		local colors = { rgb(255, 130, 50), rgb(230, 70, 45), rgb(255, 190, 70), rgb(120, 190, 80) }
		local leaves = {}
		for index = 1, 110 do
			leaves[index] = {
				Part = s:part(V(0.75, 0.1, 0.5), FAR, colors[index % 4 + 1]),
				Turn = s.Random:NextNumber(0, 2 * PI),
				High = s.Random:NextNumber(0, 11),
				Wide = s.Random:NextNumber(4, 11),
				Fast = s.Random:NextNumber(2.2, 3.8),
				Up = s.Random:NextNumber(2, 14),
			}
		end
		local copies = {}
		for index = 1, 5 do
			copies[index] = s:copyHero()
			copies[index](FAR)
		end
		s:placeHero(FAR)
		s:say(0.5, "One leaf falls")
		s:say(2.3, "Then a thousand")
		s:say(4.1, "Which shadow is real?")
		s:say(6, "None of them")

		return function(t, r)
			local time = t + (r or 0)
			for index, leaf in leaves do
				local at: Vector3
				if index == 1 and t < 2.2 then
					at = V(math.sin(t * 3) * 2.2, 13 - t * 5.4, -4)
				else
					local here = ramp(t, 2 + index * 0.012, 3.4 + index * 0.012)
					local wide = mix(45, mix(leaf.Wide, 2 + leaf.Wide * 0.12, ramp(t, 5.8, 7.3)), here)
					if r then
						wide += r * (16 + leaf.Up * 1.5) / (1 + r * 0.6)
					end
					local turn = leaf.Turn + time * leaf.Fast / (1 + (r or 0))
					local y = leaf.High + math.sin(time * 2 + leaf.Turn) * 0.8
					if r then
						y = math.max(y + leaf.Up * r - 6 * r * r, 0.15)
					end
					at = V(math.sin(turn) * wide, y, math.cos(turn) * wide + (if r then 4 else 0))
				end
				s:move(leaf.Part, C(at) * (if r and r > 3 then A(0, leaf.Turn, 0) else A(time * 4 + leaf.Turn, time * 2, leaf.Turn)))
			end
			local join = ramp(t, 5.7, 7.2)
			for index, place in copies do
				local turn = (index - 3) * 0.62 * (1 - join)
				local shown = t > 3 + index * 0.22 and not r
				place(if shown then C(math.sin(turn) * 9, 0, 9 - math.cos(turn) * 9) * A(0, -turn * 0.6, 0) else FAR)
			end
			local near = ramp(t, 4.5, 7.2)
			s:look(V(math.sin(t * 0.35) * 4 * (1 - near), mix(4.5, 3, near), mix(-24, -15, near)), V(0, 4, 0), 54)
		end
	end,
}

-- A great bell tolls three times, falls, and cracks from the inside.
scenes.LastBell = {
	Time = 8.2,
	Build = function(s)
		local bronze, ghost = rgb(190, 135, 70), rgb(120, 245, 215)
		s:sky(rgb(20, 18, 34))
		s:part(V(220, 2, 160), C(0, -1, 30), rgb(70, 62, 88), "Studs")
		-- Rings of blocks, so it can fly apart.
		local pieces = {}
		for layer, radius in { 5.6, 5, 4.6, 4.4, 4.2, 3.9, 3.3, 2.2 } do
			for index = 1, 12 do
				local turn = index / 12 * 2 * PI
				local color = if layer == 2 or layer == 6 then rgb(235, 185, 95) else bronze:Lerp(rgb(110, 75, 50), (index % 3) * 0.16)
				table.insert(pieces, {
					Part = s:part(V(2 * PI * radius / 12 * 1.08, 1.25, 1), FAR, color, "Metal"),
					Rest = A(0, turn, 0) * C(0, layer * 1.2 - 0.6, radius),
					Out = V(math.sin(turn), 0.25 + layer * 0.09, math.cos(turn)),
					Fast = s.Random:NextNumber(14, 26),
				})
			end
		end
		local cap = s:part(V(3.6, 0.9, 3.6), FAR, bronze, "Metal")
		local rope = s:part(V(0.6, 60, 0.6), FAR, rgb(120, 95, 75), "Flat")
		local cracks = {}
		for index, crack in { { -0.5, 2, 0.5 }, { -0.36, 4, -0.5 }, { -0.44, 6, 0.4 }, { 0.42, 2.6, -0.4 }, { 0.28, 4.6, 0.5 }, { 0.36, 6.6, -0.5 }, { 0, 5.4, 0.7 }, { -0.08, 3.2, -0.7 } } do
			cracks[index] = { Part = s:part(V(0.35, 0.1, 0.4), FAR, ghost), Turn = crack[1], High = crack[2], Tilt = crack[3] }
		end
		local rings, flames = {}, {}
		local tolls = { 1.1, 2.6, 4.1 }
		for index in tolls do
			rings[index] = s:ring(30, 0.5, 0.4, ghost)
		end
		for index = 1, 6 do
			local side = if index % 2 == 0 then 1 else -1
			local at = V(side * (8 + index * 1.6), 2.4 + index % 3, 4 + index * 2)
			flames[index] = { Part = s:ball(1, FAR, ghost), At = at, From = tolls[math.ceil(index / 2)] }
		end
		local burst = s:sparks(V(0, 4, 0), { A = WHITE, B = ghost, Size = 1.5, Life = 2, Speed = 28, Burst = 40 })
		s:say(0.4, "It rings once for the living")
		s:say(2.6, "Twice for the dead")
		s:say(4.1, "And once more for him")
		s:say(6, "")
		for _, at in tolls do
			s:at(at, function()
				s:boom(0.5, 0.12, ghost)
			end)
		end
		s:at(5.55, function()
			s:boom(1.2, 0)
		end)
		for _, at in { 6.4, 7, 7.6 } do
			s:at(at, function()
				s:boom(0.45, 0)
			end)
		end

		return function(t, r)
			local time = t + (r or 0)
			local fall = math.clamp((t - 5.1) / 0.45, 0, 1)
			local swing = math.sin((t - 0.35) * 2 * PI / 3) * 0.32 * (1 - ramp(t, 4.4, 5.1))
			local hang = C(0, mix(24, 9.6, fall * fall), 0) * A(0, 0, swing) * C(0, -9.6, 0)
			for _, piece in pieces do
				if r then
					local at = piece.Out * piece.Fast * r - V(0, 16 * r * r, 0)
					s:move(piece.Part, C(at) * piece.Rest * A(r * piece.Fast * 0.3, r * 3, 0))
				else
					s:move(piece.Part, hang * piece.Rest)
				end
			end
			s:move(cap, if r then FAR else hang * C(0, 9.9, 0))
			s:move(rope, if fall > 0 then FAR else C(0, 24, 0) * A(0, 0, swing * 0.2) * C(0, 30, 0))
			for index, crack in cracks do
				local grow = ramp(t, 6 + index * 0.18, 6.4 + index * 0.18)
				crack.Part.Size = V(0.4, math.max(2.8 * grow, 0.05), 0.5)
				s:move(crack.Part, if grow > 0 and not r then A(0, PI + crack.Turn, 0) * C(0, crack.High, 6 - crack.High * 0.2) * A(0, 0, crack.Tilt) else FAR)
			end
			for index, set in rings do
				local age = t - tolls[index]
				set(if age > 0 then C(0, 0.4, 0) else FAR, 4 + math.max(age, 0) * 22, math.clamp(age * 0.7, 0, 1))
			end
			for index, flame in flames do
				local lit = ramp(t, flame.From, flame.From + 0.3)
				flame.Part.Size = Vector3.one * math.max(lit * (1.1 + 0.2 * math.sin(time * 6 + index)), 0.05)
				s:move(flame.Part, C(flame.At + V(0, math.sin(time * 1.7 + index) * 0.6, 0)))
			end
			local near = ramp(t, 4.8, 7.8)
			s:look(V(0, mix(4, 4.5, near), mix(-38, -21, near)), V(0, mix(13, 5, near), 0), 54)
		end
	end,
}

-- A star comes down on someone very small, and loses.
scenes.StarBreaker = {
	Time = 7.2,
	Build = function(s)
		local cyan = rgb(120, 240, 255)
		s:sky(rgb(20, 11, 38))
		s:stars(100, rgb(255, 160, 220))
		s:part(V(3, 60, 60), C(0, -1.5, 6) * A(0, 0, PI / 2), rgb(78, 62, 112), "Flat", Enum.PartType.Cylinder)
		for index = 1, 10 do
			local turn = (index - 5.5) / 10 * 1.3 * PI -- none in front of the hero
			local size = s.Random:NextNumber(1.5, 5)
			s:part(V(size, size * 0.8, size), C(math.sin(turn) * 24, 0, 12 + math.cos(turn) * 16) * A(turn, turn * 2, 0), rgb(92, 72, 132), "Studs")
		end
		-- The shell of the star, spread evenly over a ball.
		local shell = {}
		local COUNT = 130
		for index = 1, COUNT do
			local y = 1 - 2 * (index - 0.5) / COUNT
			local ring = math.sqrt(1 - y * y)
			local turn = index * PI * (3 - math.sqrt(5))
			local out = V(math.cos(turn) * ring, y, math.sin(turn) * ring)
			local warm = rgb(255, 120, 60):Lerp(rgb(255, 205, 90), s.Random:NextNumber())
			shell[index] = { Part = s:part(V(4.6, 4.6, 1.6), FAR, warm), Out = out, Fast = s.Random:NextNumber(0.7, 1.4) }
		end
		local core = s:ball(20, FAR, WHITE)
		local set = s:ring(32, 0.8, 0.6, cyan)
		local burst = s:sparks(V(0, 10, 8), { A = WHITE, B = cyan, Size = 2.4, Life = 2.4, Speed = 46, Burst = 60 })
		s:say(0.5, "A star is falling")
		s:say(2.6, "Nobody can stop a star")
		s:say(4.9, "...Nobody?")
		s:say(6.4, "")
		s:at(4.6, function()
			s:boom(1, 0.25, cyan)
		end)
		s:at(5.8, function()
			s:boom(0.8, 0)
		end)

		return function(t, r)
			local time = t + (r or 0)
			local down = math.clamp(t / 4.6, 0, 1) ^ 1.6
			local middle = V(0, mix(75, 19.5, down), mix(60, 6, down))
			local gap = 11.5 + 1.8 * ramp(t, 4.6, 6) - 2.6 * ramp(t, 6.4, 7.1)
			for _, piece in shell do
				local far = gap + (if r then r * 48 * piece.Fast else 0)
				local at = middle + piece.Out * far
				piece.Part.Color = piece.Part.Color:Lerp(cyan, if t > 4.8 then 0.012 else 0)
				s:move(piece.Part, CFrame.lookAt(at, at + piece.Out) * A(0, 0, time * 0.3) * (if r then A(r * 3 * piece.Fast, r * 2, 0) else C()))
			end
			core.Size = Vector3.one * (if r then 0.05 else 20)
			s:move(core, if r then FAR else C(middle))
			set(if t >= 4.6 then C(0, 0.4, 0) else FAR, 2 + math.max(time - 4.6, 0) * 20, math.clamp((time - 4.6) * 0.7, 0, 1))
			local near = ramp(t, 4.8, 7)
			s:look(V(mix(8, 0, near), mix(2, 1.4, near), mix(-34, -19, near)), V(0, mix(15, 9, near), 4), 58)
		end
	end,
}

-- Midnight strikes, thread stitches the dark shut, and scissors open it again.
scenes.MidnightTailor = {
	Time = 8,
	Build = function(s)
		local pink, dark = rgb(255, 80, 150), rgb(64, 38, 98)
		s:sky(rgb(18, 10, 30))
		s:part(V(160, 2, 120), C(0, -1, 20), rgb(50, 34, 74), "Studs")
		s:disc(24, C(0, 9, 40), rgb(130, 40, 90))
		local strips = {}
		for index = 1, 30 do
			strips[index] = s:part(V(2.5, 40, 0.8), FAR, if index % 2 == 0 then dark else rgb(48, 27, 76), "Flat")
		end
		local rim = s:disc(13.4, FAR, rgb(225, 175, 80), "Metal")
		local face = s:disc(12, FAR, rgb(245, 235, 220), "Flat")
		local marks = {}
		for index = 1, 12 do
			marks[index] = s:part(V(0.4, if index % 3 == 0 then 1.4 else 0.7, 0.2), FAR, dark, "Flat")
		end
		local long, short = s:part(V(0.4, 5, 0.2), FAR, dark, "Flat"), s:part(V(0.6, 3.4, 0.2), FAR, pink)
		local threads = {}
		for index = 1, 9 do
			threads[index] = s:part(V(0.05, 0.25, 0.25), FAR, pink)
		end
		local blades = {}
		for index, side in { -1, 1 } do
			blades[index] = {
				Side = side,
				Blade = s:part(V(1.2, 15, 0.3), FAR, rgb(225, 230, 245), "Metal"),
				Edge = s:part(V(0.2, 15, 0.35), FAR, pink),
				Grip = s:part(V(0.7, 4, 4), FAR, rgb(225, 175, 80), "Metal", Enum.PartType.Cylinder),
			}
		end
		local burst = s:sparks(V(0, 4, 0), { Texture = "SquareParticle.png", A = pink, B = rgb(225, 175, 80), Size = 0.6, Life = 2.4, Speed = 26, Pull = V(0, -14, 0), Burst = 40 })
		s:say(0.5, "One minute to midnight")
		s:say(3, "The shop is open")
		s:say(4.8, "He already knows your size")
		s:say(7, "")
		s:at(3, function()
			s:boom(0.6, 0.15, pink)
		end)
		s:at(7.55, function()
			s:boom(0.5, 0.2)
		end)

		return function(t, r)
			local time = t + (r or 0)
			local open = ramp(r or 0, 0, 0.7) * 34
			for index, strip in strips do
				local x = (index - 15.5) * 2.4
				local side = if x < 0 then -1 else 1
				-- They bunch up at the sides.
				s:move(strip, C(x * (1 - 0.35 * open / 34) + side * open * 0.62, 18, -5 + math.sin(time * 1.6 + index * 0.9) * 0.6))
			end
			local drop = 30 * ramp(t, 3.7, 4.6)
			local clock = C(0, 9.5 + drop, -8)
			s:moveDisc(rim, clock)
			s:moveDisc(face, clock * C(0, 0, -0.3))
			for index, mark in marks do
				s:move(mark, clock * A(0, 0, index / 12 * 2 * PI) * C(0, 5, -0.6))
			end
			local left = 1 - ramp(t, 0.4, 3)
			s:move(long, clock * A(0, 0, left * 6 * PI) * C(0, 2.1, -0.75))
			s:move(short, clock * A(0, 0, left * PI / 2) * C(0, 1.3, -0.95))
			for index, thread in threads do
				local grow = ramp(t, 4.2 + index * 0.2, 4.6 + index * 0.2)
				local side = if index % 2 == 0 then 1 else -1
				local tilt = side * 0.42
				local size = 13 * grow
				thread.Size = V(math.max(size, 0.05), 0.3, 0.3)
				local fallen = if r then 20 * r * r else 0
				s:move(thread, if grow > 0 then C(0, index * 1.35 - 1 - fallen, -6.6 - index * 0.05) * A(0, 0, tilt) * C(side * (size - 13) / 2, 0, 0) else FAR)
			end
			-- Down from above, wide open, then one snip.
			local come = ramp(t, 6.1, 7)
			local wide = mix(0.6, 0.03, ramp(t, 7.3, 7.55))
			for _, half in blades do
				local at = if come > 0 and not r then C(0, mix(44, 15, come), -9 - half.Side * 0.2) * A(0, 0, half.Side * wide) else FAR
				s:move(half.Blade, at * C(0, -7.5, 0))
				s:move(half.Edge, at * C(half.Side * -0.6, -7.5, 0))
				s:moveDisc(half.Grip, at * C(half.Side * 0.4, 3.4, 0))
			end
			local near = ramp(t, 3.6, 7.6)
			s:look(V(math.sin(t * 0.5) * 2, mix(8, 6, near), mix(-30, -25, near)), V(0, mix(9, 7, near), -5), 50)
		end
	end,
}

-- The sea stands up like a wall, and she tells it to sit down.
scenes.StormTyrant = {
	Time = 7.8,
	Build = function(s)
		local bright = rgb(190, 235, 255)
		s:sky(rgb(20, 28, 50))
		local sea = {}
		for x = -9, 9 do
			for z = -2, 8 do
				table.insert(sea, { Part = s:part(V(7, 8, 7), FAR, rgb(26, 58, 104):Lerp(rgb(46, 100, 150), (x * 7 + z * 3) % 5 / 5), "Studs"), X = x * 7, Z = z * 7 })
			end
		end
		s:part(V(9, 6, 9), C(0, -3, 0) * A(0, 0.4, 0), rgb(72, 76, 100), "Studs")
		s:part(V(6, 5, 6), C(5, -3.4, 3) * A(0, 0.9, 0.2), rgb(60, 64, 88), "Studs")
		s:part(V(5, 5, 6), C(-5, -3.6, 2) * A(0, 0.2, -0.2), rgb(60, 64, 88), "Studs")
		local wave = {}
		for index = -9, 9 do
			local tall = 32 + math.sin(index * 1.9) * 4
			table.insert(wave, {
				X = index * 5,
				Tall = tall,
				Part = s:part(V(5.1, tall, 8), FAR, rgb(34, 84, 140):Lerp(rgb(70, 160, 200), index % 2 * 0.5), "Studs"),
				Foam = s:part(V(5.4, 3, 10), FAR, rgb(225, 245, 255), "Studs"),
			})
		end
		local bolts = {}
		for index, bolt in { { 2, -26, 60 }, { 4.4, 24, 60 }, { 7.5, 0, 1 } } do
			local parts = {}
			local at = V(bolt[2], if bolt[3] < 10 then 5.5 else 2, bolt[3])
			for step = 1, 9 do
				local upTo = at + V(s.Random:NextNumber(-4, 4), 7, 0)
				parts[step] = { Part = s:part(V(0.8, (upTo - at).Magnitude + 0.4, 0.8), FAR, bright), At = CFrame.lookAt((at + upTo) / 2, upTo) * A(PI / 2, 0, 0) }
				at = upTo
			end
			bolts[index] = { From = bolt[1], Parts = parts }
			s:at(bolt[1], function()
				s:boom(0.5, 0.3, bright)
			end)
		end
		s:sparks(V(0, 34, 0), { Texture = "SquareParticle.png", A = rgb(170, 205, 240), B = rgb(120, 160, 210), Size = 0.35, Life = 1.4, Speed = 55, Rate = 90, Spread = 4, Area = V(60, 1, 50), Pull = V(0, -60, 0), Light = 0.3 })
		local spray = s:sparks(V(0, 2, 4), { A = WHITE, B = rgb(130, 220, 255), Size = 1.8, Life = 2, Speed = 32, Pull = V(0, -20, 0), Burst = 40 })
		s:say(0.5, "The sea has one captain")
		s:say(3.2, "Everyone else just floats")
		s:say(6, "")

		return function(t, r)
			local time = t + (r or 0)
			local rough = mix(1.7, 0.6, ramp(r or 0, 0, 1.5))
			for _, block in sea do
				s:move(block.Part, C(block.X, -5.6 + (math.sin(time * 1.9 + block.X * 0.14) + math.sin(time * 1.3 + block.Z * 0.2)) * rough * 0.6, block.Z))
			end
			local rise = ramp(t, 2.6, 6.4)
			local part = ramp(r or 0, 0, 1.3) * 26
			for index, column in wave do
				local side = if column.X < 0 then -1 else 1
				local top = -5 + (column.Tall + 5) * rise + math.sin(time * 2.4 + index * 0.8) * 0.8 - (if r then ramp(r, 0.2, 2) * 12 else 0)
				local at = C(column.X + side * part, top, mix(30, 15, rise)) * A(-0.22 * rise, 0, 0)
				s:move(column.Part, at * C(0, -column.Tall / 2, 0))
				s:move(column.Foam, at * C(0, 0, -2.2 * rise))
			end
			for _, bolt in bolts do
				local on = time > bolt.From and time < bolt.From + 0.28
				for _, piece in bolt.Parts do
					s:move(piece.Part, if on then piece.At else FAR)
				end
			end
			local near = ramp(t, 3, 7.4)
			s:look(V(math.sin(t * 0.6) * 3 * (1 - near), mix(4, 2.5, near), mix(-34, -17, near)), V(0, mix(7, 7.5, near), 4), 55)
		end
	end,
}

-- What someone whispers before each Ascendant hero appears.
local WHISPERS: { [string]: string } = {
	VioletViper = "Something hisses in the dark...",
	HorizonKnight = "The horizon draws a line...",
	CinderOracle = "The ashes remember a name...",
	OrbitSentinel = "A signal from far above...",
	MirageDancer = "Is that music, or the heat?",
	GravityDuke = "Everything feels heavier...",
	MirrorTwin = "Two smiles, one mirror...",
	KrakenAdmiral = "The deep sends a visitor...",
}

-- Shared by Ascendant heroes: they rise from a circle of light while shards close in.
local function createAscendant(id: string): Scene
	return {
		Time = 3.8,
		Build = function(s)
			local main, accent = s.Main, s.Accent
			local deep = main:Lerp(Color3.new(), 0.82)
			s:sky(deep)
			s:stars(50, accent)
			s:part(V(2, 26, 26), C(0, -1, 0) * A(0, 0, PI / 2), main:Lerp(Color3.new(), 0.45), "Flat", Enum.PartType.Cylinder)
			local back = s:disc(15, FAR, accent)
			local halo = s:disc(18, FAR, main:Lerp(accent, 0.4))
			local set, wide = s:ring(26, 0.5, 0.3, accent), s:ring(30, 0.3, 0.3, WHITE)
			local shards = {}
			for index = 1, 18 do
				shards[index] = { Part = s:part(V(0.7, 2.2, 0.7), FAR, if index % 3 == 0 then WHITE else accent), Turn = index / 18 * 2 * PI, High = 1 + index % 4 * 1.7, Out = s.Random:NextNumber(12, 24) }
			end
			local burst = s:sparks(V(0, 3.5, 0), { A = WHITE, B = accent, Size = 1.4, Life = 1.8, Speed = 26, Burst = 35 })
			s:say(0.4, WHISPERS[id] or "Someone powerful is here...")
			s:say(3, "")

			return function(t, r)
				local time = t + (r or 0)
				if not r then
					s:placeHero(C(0, mix(-8.5, 0, ramp(t, 0.8, 3)), 0) * A(0, mix(PI, 0, ramp(t, 0.8, 3.4)), 0))
				end
				local glow = ramp(t, 0.6, 3.6)
				s:moveDisc(halo, C(0, 5, 20.5))
				s:moveDisc(back, C(0, 5, 20))
				back.Color = deep:Lerp(accent, glow * (if r then 0.45 else 0.75)) -- dimmer behind the hero's face
				halo.Color = deep:Lerp(main:Lerp(accent, 0.4), glow * 0.6)
				set(C(0, 0.3, 0) * A(0, time, 0), 4.5 + math.sin(time * 4) * 0.2, 0)
				wide(C(0, 0.3, 0), if r then 5 + r * 24 else mix(18, 4.6, ramp(t, 1.5, 3.7)), if r then math.min(r * 1.2, 1) else 0.2)
				for _, shard in shards do
					local far = if r then 1.5 + shard.Out * r * 1.4 else mix(14, 1.5, ramp(t, 1.6, 3.8))
					local turn = shard.Turn + t * t * 0.75
					local at = C(math.sin(turn) * far, shard.High + (if r then shard.High * r * 2 - 5 * r * r else 0), math.cos(turn) * far)
					s:move(shard.Part, if r and r > 2 then FAR else at * A(time * 3, turn, 0.5))
				end
				local near = ramp(t, 0, 3.6)
				s:look(V(math.sin(1.1 - near * 1.1) * 22, mix(9, 3.4, near), -math.cos(1.1 - near * 1.1) * mix(24, 14, near)), V(0, 3.4, 0), 50)
			end
		end,
	}
end

scenes.MoonlitMaster.Dress = AncientCard.dress -- his card is a cold eye in violet fire

local RevealScenes = {}

function RevealScenes.get(id: string): Scene
	return scenes[id] or createAscendant(id)
end

return RevealScenes
