--!strict
-- For show only: the player's own camera opens up for a moment when they dash or jump again in the air, dips when
-- they land, and leans while they run along a wall. It adds to what the camera scripts do, so the player can still
-- turn and zoom. Off with reduced motion.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local STEP = "CameraKick"
local HOLD_SPEED = 7 -- how fast the camera gets to what hold asks for
local PULL_SPEED = 3.2 -- and to what pull asks for
-- A quick time event: how many degrees the view gets narrower each second, at most, and how fast it goes back.
local FOCUS_SPEED, FOCUS_MOST, FOCUS_BACK = 7, 20, 9

-- How much wider the view gets in degrees, how far the camera falls back and down in studs, how far it leans to
-- the side in degrees, how much it shakes in studs, and the seconds to get there and back.
type Look = { View: number, Back: number, Down: number, Lean: number }
type Kick = { View: number, Back: number, Down: number?, Lean: number, Shake: number?, In: number, Out: number }
local KICKS: { [string]: Kick } = {
	Dash = { View = 9, Back = 0.7, Lean = 2.5, In = 0.06, Out = 0.28 },
	Thunder = { View = 14, Back = 1.1, Lean = 0, Shake = 0.14, In = 0.05, Out = 0.42 }, -- the ability of ninjas
	Bolt = { View = 10, Back = 1, Lean = 0, Shake = 0.3, In = 0.05, Out = 0.6 }, -- lightning through the seals
	Struck = { View = -6, Back = -0.4, Down = 0.7, Lean = 0, Shake = 0.35, In = 0.03, Out = 0.4 }, -- and where it ends
	DoubleJump = { View = 4, Back = 0.3, Lean = 0, In = 0.06, Out = 0.26 },
	-- The hero abilities of Simulation/Powers
	RescueRush = { View = 20, Back = 1.6, Lean = 0, Shake = 0.25, In = 0.05, Out = 0.5 },
	ChakraPunch = { View = 17, Back = -0.9, Lean = 5, Shake = 0.7, In = 0.12, Out = 0.6 },
	CloneBoost = { View = 17, Back = 1.6, Down = 1.2, Lean = 0, Shake = 0.2, In = 0.07, Out = 0.6 },
	ByakuganFocus = { View = -16, Back = -1.4, Lean = 0, In = 0.12, Out = 0.8 },
	WireShuriken = { View = 19, Back = 1.6, Lean = 6, Shake = 0.2, In = 0.08, Out = 0.6 },
	HeavenlyStomp = { View = -10, Back = -0.8, Lean = 0, In = 0.14, Out = 0.16 },
	StompLaunch = { View = 26, Back = 2.4, Down = 1.6, Lean = 0, Shake = 1, In = 0.05, Out = 1 },
	CrowSubstitution = { View = 12, Back = 1.6, Lean = 0, Shake = 0.2, In = 0.08, Out = 0.7 },
	NineTailsRampage = { View = 24, Back = 2, Lean = 0, Shake = 0.6, In = 0.12, Out = 1.1 },
	DeepForest = { View = 7, Back = 1.4, Lean = 0, In = 0.4, Out = 0.7 }, -- the backflip,
	ForestFist = { View = 16, Back = 1.6, Down = 1, Lean = 0, Shake = 0.8, In = 0.05, Out = 0.9 }, -- and the fist
	PerfectSusanoo = { View = 26, Back = 2.6, Lean = 0, Shake = 0.7, In = 0.12, Out = 1.3 },
	GuardianWind = { View = -9, Back = 1.4, Lean = -3, In = 0.62, Out = 0.42 }, -- it pulls back,
	GuardianHit = { View = 15, Back = -1.6, Down = 0.8, Lean = 5, Shake = 1.1, In = 0.05, Out = 0.75 }, -- and hits
	-- Parkour
	Vault = { View = 3, Back = 0.2, Down = 0.3, Lean = 1.6, In = 0.08, Out = 0.26 },
	WallJump = { View = 6, Back = 0.5, Lean = 3, In = 0.06, Out = 0.32 },
	LetGo = { View = 6, Back = 0.5, Lean = 0, In = 0.08, Out = 0.34 },
	Roll = { View = 3, Back = 0, Down = 1, Lean = 1.5, In = 0.1, Out = 0.36 },
	Land = { View = 0, Back = 0, Down = 0.55, Lean = 0, In = 0.05, Out = 0.24 },
	Crash = { View = -4, Back = 0, Down = 1.1, Lean = 2, Shake = 0.35, In = 0.05, Out = 0.5 },
	Bounce = { View = 9, Back = 0.8, Down = 0.6, Lean = 0, In = 0.08, Out = 0.44 },
	Burst = { View = 13, Back = 1.2, Lean = 0, Shake = 0.1, In = 0.1, Out = 0.6 },
	Parry = { View = -5, Back = -0.4, Lean = 3, Shake = 0.2, In = 0.04, Out = 0.3 },
}

local CameraKick = {}

local NOTHING: Look = { View = 0, Back = 0, Down = 0, Lean = 0 }
local kicked = NOTHING -- what the camera has on top now because of a kick
local before = NOTHING -- and what it had when this kick started
local current: { Kick: Kick, Side: number, Now: number }? = nil
local held, wanted = Vector2.zero, Vector2.zero -- the view and lean that stay
local pulled, wantedPull = Vector2.zero, Vector2.zero -- how far back and up it stays, in studs
local isFocused, focused = false, 0
local shownView = 0
local written: number? = nil -- the view that was set here last
local isBound = false
-- After lightning: the camera stays where the player was, and then flies after them.
type Trail = { Root: BasePart, From: Vector3, Now: number, Stay: number, Fly: number }
local trail: Trail? = nil

-- Portals change the view too. Only the part that comes from here is taken away again.
local function setView(camera: Camera, more: number)
	local view = camera.FieldOfView
	if written and math.abs(view - written) < 0.01 then
		view -= shownView
	end
	camera.FieldOfView = view + more
	shownView = more
	written = if more == 0 then nil else camera.FieldOfView
end

-- Puts the camera back at once.
function CameraKick.stop()
	local camera = Workspace.CurrentCamera
	if camera and written then
		setView(camera, 0)
	end
	if isBound then
		RunService:UnbindFromRenderStep(STEP)
		isBound = false
	end
	kicked, current, written, shownView = NOTHING, nil, nil, 0
	held, wanted = Vector2.zero, Vector2.zero
	pulled, wantedPull = Vector2.zero, Vector2.zero
	isFocused, focused = false, 0
	trail = nil
end

local function smooth(part: number): number
	local share = math.clamp(part, 0, 1)
	return share * share * (3 - 2 * share)
end

local function step(deltaTime: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Custom then -- a cutscene started
		CameraKick.stop()
		return
	end
	local shake = Vector3.zero
	if current then
		current.Now += deltaTime
		local kick, now = current.Kick, current.Now
		if now >= kick.In + kick.Out then
			current, kicked = nil, NOTHING
		else
			local share = if now < kick.In then smooth(now / kick.In) else 1 - smooth((now - kick.In) / kick.Out)
			local start = if now < kick.In then before else NOTHING
			kicked = {
				View = math.lerp(start.View, kick.View, share),
				Back = math.lerp(start.Back, kick.Back, share),
				Down = math.lerp(start.Down, kick.Down or 0, share),
				Lean = math.lerp(start.Lean, kick.Lean * current.Side, share),
			}
			local rough = (kick.Shake or 0) * share
			shake = Vector3.new(math.sin(now * 71), math.sin(now * 93 + 1), 0) * rough
		end
	end
	held += (wanted - held) * (1 - math.exp(-deltaTime * HOLD_SPEED))
	pulled += (wantedPull - pulled) * (1 - math.exp(-deltaTime * PULL_SPEED))
	focused = if isFocused then math.min(focused + FOCUS_SPEED * deltaTime, FOCUS_MOST) else focused * math.exp(-deltaTime * FOCUS_BACK)
	if not current and wanted == Vector2.zero and held.Magnitude < 0.02 and wantedPull == Vector2.zero and pulled.Magnitude < 0.05 and not isFocused and focused < 0.05 and not trail then
		CameraKick.stop()
		return
	end
	-- Kicks hardly change the view while it moves in, so that stays smooth.
	setView(camera, (kicked.View + held.X) * (if isFocused then 0.2 else 1) - focused)
	if trail then
		trail.Now += deltaTime
		local share = 1 - smooth((trail.Now - trail.Stay) / trail.Fly)
		if share <= 0 or not trail.Root:IsDescendantOf(Workspace) then
			trail = nil
		else
			camera.CFrame += (trail.From - trail.Root.Position) * share
		end
	end
	if pulled.Magnitude > 0.05 then
		-- Not into a wall.
		local back = camera.CFrame:VectorToWorldSpace(Vector3.new(0, pulled.Y, pulled.X))
		local character = Players.LocalPlayer.Character
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = if character then { character } else {}
		params.RespectCanCollide = true
		local hit = Workspace:Raycast(camera.CFrame.Position, back * 1.1, params)
		camera.CFrame += if hit then back.Unit * math.max(hit.Distance - 1, 0) else back
	end
	camera.CFrame *= CFrame.new(shake.X, shake.Y - kicked.Down, kicked.Back) * CFrame.Angles(0, 0, math.rad(kicked.Lean + held.Y))
end

local function bind()
	if not isBound then
		isBound = true
		-- After the camera scripts. They look at the direction of the camera, which stays the same here.
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, step)
	end
end

-- Side goes from -1, a move to the right of the screen, to 1, to the left.
function CameraKick.play(name: string, side: number)
	if not GuiService.ReducedMotionEnabled then
		before = kicked
		current = { Kick = KICKS[name], Side = side, Now = 0 }
		bind()
	end
end

-- Keeps the camera behind while the player shoots away, and lets it follow after some seconds.
function CameraKick.trail(root: BasePart, stay: number, fly: number)
	if not GuiService.ReducedMotionEnabled then
		trail = { Root = root, From = root.Position, Now = 0, Stay = stay, Fly = fly }
		bind()
	end
end

-- A wider view and a lean to the left, in degrees, until this is called again.
function CameraKick.hold(view: number, lean: number)
	wanted = if GuiService.ReducedMotionEnabled then Vector2.zero else Vector2.new(view, lean)
	if wanted ~= Vector2.zero then
		bind()
	end
end

-- Stays this many studs farther back and up, until this is called again. For someone in a giant.
function CameraKick.pull(back: number, up: number)
	wantedPull = if GuiService.ReducedMotionEnabled then Vector2.zero else Vector2.new(back, up)
	if wantedPull ~= Vector2.zero then
		bind()
	end
end

-- Slowly moves in for as long as a quick time event goes on.
function CameraKick.focus(on: boolean)
	isFocused = on and not GuiService.ReducedMotionEnabled
	if isFocused then
		bind()
	end
end

return CameraKick
