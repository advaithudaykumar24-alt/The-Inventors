--!strict
-- For show only: while a quick time event goes on, time seems to slow down. The world turns grey and blurry, the
-- camera slowly moves in, and the music gets slower, deeper and muffled. Nothing really slows down.
-- Client/QuickPrompts says when. The prompts and everything else on the screen stay sharp and keep their colours.
-- Low graphics keeps only the plain grey, and with reduced motion the camera stays where it is.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CameraKick = require(script.Parent:WaitForChild("CameraKick"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local IN, OUT = 0.28, 0.35 -- seconds until the grey is there, and until it is gone
local GREY, COVERS = Color3.fromRGB(86, 88, 100), 0.3 -- and how much of the world it covers: 1 is all of it
local FADED, CONTRAST = -0.8, 0.12 -- how much colour the world loses: -1 is all of it
local BLUR = 5 -- pixels, everywhere
local SHARP, FAR_BLUR = 7, 0.75 -- studs around the player that stay clearer, and how blurry everything behind gets
local OPEN, MUFFLED = 22000, 420 -- the highest tones that still come through, in hertz
local SLOW = 0.55 -- the speed of the music
local QUIET = 0.45 -- how loud the sounds of a short event are: shurikens come often
local VEIL = 0.3 -- how much of the grey there is during the film of a big leap, which has no blur

local gui = Instance.new("ScreenGui")
gui.Name = "QuickFocus"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -20 -- behind everything else on the screen
gui.Enabled = false
local grey = Instance.new("Frame")
grey.Name = "Grey"
grey.Size = UDim2.fromScale(1, 1)
grey.BackgroundColor3 = GREY
grey.BackgroundTransparency = 1
grey.BorderSizePixel = 0
grey.Active = false
grey.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local colors = Instance.new("ColorCorrectionEffect")
colors.Name = "QuickFocus"
colors.Enabled = false
colors.Parent = Lighting

local blur = Instance.new("BlurEffect")
blur.Name = "QuickFocusBlur"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting
local depth = Instance.new("DepthOfFieldEffect")
depth.Name = "QuickFocusDepth"
depth.InFocusRadius = SHARP
depth.NearIntensity, depth.FarIntensity = 0, 0
depth.Enabled = false
depth.Parent = Lighting

-- The songs go through this on their way out. Client/Music (by Crisp1237) makes the fader and the output, and
-- Client/RevealSounds puts something in between too. So this goes wherever the songs went before.
local filter = Instance.new("AudioFilter")
filter.Name = "Muffle"
filter.FilterType = Enum.AudioFilterType.Lowpass24dB
filter.Frequency = OPEN
filter.Bypass = true
task.spawn(function()
	local output = SoundService:WaitForChild("MusicOutput", 600)
	local songs = output and output:WaitForChild("MusicVolume", 60)
	if output and songs and songs:IsA("AudioFader") then
		filter.Parent = output
		for _, wire in songs:GetConnectedWires("Output") :: { any } do
			local out = Instance.new("Wire")
			out.SourceInstance, out.TargetInstance = filter, wire.TargetInstance
			out.Parent = filter
			wire.TargetInstance = filter
		end
	end
end)

-- Slower music is deeper too, like a record that is held back.
local function setSongSpeed(speed: number)
	local output = filter.Parent
	if output then
		for _, song in output:GetChildren() do
			if song:IsA("AudioPlayer") then
				song.PlaybackSpeed = speed
			end
		end
	end
end

local speakers = Instance.new("AudioDeviceOutput")
speakers.Name = "FocusOutput"
speakers.Parent = SoundService
local function createSound(name: string): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = 0
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = sound, speakers
	wire.Parent = sound
	sound.Parent = speakers
	return sound
end
local hum, whoosh = createSound("TimeSlow"), createSound("TimeWhoosh")
local fade = TweenService:Create(hum, TweenInfo.new(OUT), { Volume = 0 })

-- Plays a sound while its speed changes, which makes it sink or rise. Start is where in the sound it begins.
local function sweep(sound: AudioPlayer, start: number, from: number, to: number, time: number, loud: number)
	sound.PlaybackSpeed, sound.Volume, sound.TimePosition = from, Sounds.List[sound.Name].Volume * loud, start
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { PlaybackSpeed = to }):Play()
end

local QuickFocus = {}

local isOn = false
local share = 0 -- how much of it is there, from 0 to 1
local veil = 1 -- and how strong it is at most
local step: RBXScriptConnection? = nil

local function update(deltaTime: number)
	share = math.clamp(share + (if isOn then deltaTime / IN else -deltaTime / OUT), 0, 1)
	local smooth = share * share * (3 - 2 * share)
	local isClear = veil < 1
	grey.BackgroundTransparency = 1 - COVERS * smooth * veil
	colors.Saturation, colors.Contrast = FADED * smooth * veil, CONTRAST * smooth
	blur.Size = if isClear then 0 else BLUR * smooth
	depth.FarIntensity = if isClear then 0 else FAR_BLUR * smooth
	local camera, character = Workspace.CurrentCamera, Players.LocalPlayer.Character
	if camera and character then
		depth.FocusDistance = (camera.CFrame.Position - character:GetPivot().Position).Magnitude
	end
	filter.Frequency = OPEN * (MUFFLED / OPEN) ^ smooth
	setSongSpeed(1 + (SLOW - 1) * smooth)
	local isThere = share > 0
	gui.Enabled = isThere
	local hasEffects = isThere and not Settings.get("LowGraphics")
	colors.Enabled, blur.Enabled, depth.Enabled = hasEffects, hasEffects, hasEffects
	filter.Bypass = not isThere
	if not isThere and step then
		step:Disconnect()
		step = nil
	end
end

-- isShort is for events that are over in a second. Their sounds are softer. isFilm is for the film of a big leap: its
-- colours stay, and nothing gets blurry.
local loud = 1
function QuickFocus.set(on: boolean, isShort: boolean?, isFilm: boolean?)
	if on == isOn then
		return
	end
	isOn = on
	if on then
		loud = if isShort then QUIET else 1
		veil = if isFilm then VEIL else 1
		fade:Cancel()
		sweep(hum, 0.8, 1.5, 0.4, 0.9, loud) -- it is loudest at 1.25 seconds
		sweep(whoosh, 0, 1.1, 0.5, 0.7, loud)
	else
		fade:Play()
		sweep(whoosh, 0, 0.7, 1.7, 0.4, loud * 0.7) -- and time goes on
	end
	CameraKick.focus(on)
	if not step then
		step = RunService.PreRender:Connect(update)
	end
end

return QuickFocus
