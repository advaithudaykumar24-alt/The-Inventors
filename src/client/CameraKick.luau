--!strict
-- For show only: the player's own camera opens up for a moment when they dash or jump again in the air. It adds
-- to what the camera scripts do, so the player can still turn and zoom. Off with reduced motion.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local STEP = "CameraKick"

-- How much wider the view gets in degrees, how far the camera falls back in studs, how far it leans to the side
-- in degrees, and the seconds to get there and back.
type Kick = { View: number, Back: number, Lean: number, In: number, Out: number }
local KICKS: { [string]: Kick } = {
	Dash = { View = 9, Back = 0.7, Lean = 2.5, In = 0.06, Out = 0.28 },
	DoubleJump = { View = 4, Back = 0.3, Lean = 0, In = 0.06, Out = 0.26 },
}

local CameraKick = {}

type Look = { View: number, Back: number, Lean: number }
local NOTHING: Look = { View = 0, Back = 0, Lean = 0 }
local shown = NOTHING -- what the camera has on top now
local before = NOTHING -- and what it had when this kick started
local current: { Kick: Kick, Side: number, Now: number }? = nil
local written: number? = nil -- the view that was set here last

-- Portals change the view too. Only the part that comes from here is taken away again.
local function setView(camera: Camera, more: number)
	local view = camera.FieldOfView
	if written and math.abs(view - written) < 0.01 then
		view -= shown.View
	end
	camera.FieldOfView = view + more
	written = if more == 0 then nil else camera.FieldOfView
end

-- Puts the camera back at once.
function CameraKick.stop()
	local camera = Workspace.CurrentCamera
	if camera and written then
		setView(camera, 0)
	end
	if current then
		RunService:UnbindFromRenderStep(STEP)
	end
	shown, current, written = NOTHING, nil, nil
end

local function smooth(part: number): number
	local share = math.clamp(part, 0, 1)
	return share * share * (3 - 2 * share)
end

local function step(deltaTime: number)
	local camera = Workspace.CurrentCamera
	if not current or not camera then
		return
	end
	current.Now += deltaTime
	local kick, now = current.Kick, current.Now
	if now >= kick.In + kick.Out or camera.CameraType ~= Enum.CameraType.Custom then -- or a cutscene started
		CameraKick.stop()
		return
	end
	local share = if now < kick.In then smooth(now / kick.In) else 1 - smooth((now - kick.In) / kick.Out)
	local start = if now < kick.In then before else NOTHING
	local look: Look = {
		View = math.lerp(start.View, kick.View, share),
		Back = math.lerp(start.Back, kick.Back, share),
		Lean = math.lerp(start.Lean, kick.Lean * current.Side, share),
	}
	setView(camera, look.View)
	camera.CFrame *= CFrame.new(0, 0, look.Back) * CFrame.Angles(0, 0, math.rad(look.Lean))
	shown = look
end

-- Side goes from -1, a move to the right of the screen, to 1, to the left.
function CameraKick.play(name: string, side: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	if not current then
		-- After the camera scripts. They look at the direction of the camera, which stays the same here.
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, step)
	end
	before = shown
	current = { Kick = KICKS[name], Side = side, Now = 0 }
end

return CameraKick