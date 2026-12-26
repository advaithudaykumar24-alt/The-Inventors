--!strict
-- With shift lock (and in first person) Roblox turns the player to where the camera looks. In a film the camera looks
-- anywhere, so the player would turn along with it. LeapScene and PowerScene switch that off for as long as they run.

local UserInputService = game:GetService("UserInputService")
local settings = UserSettings():GetService("UserGameSettings")

local WAIT = 0.6 -- seconds until the camera scripts have the mouse again

local isHeld = false
local FilmTurn = {}

-- Call this in every frame of a film, because the player can switch shift lock on in the middle of it.
function FilmTurn.hold()
	if settings.RotationType == Enum.RotationType.CameraRelative then
		settings.RotationType = Enum.RotationType.MovementRelative
		isHeld = true
	end
end

-- And this when it is over.
function FilmTurn.release()
	if not isHeld then
		return
	end
	isHeld = false
	settings.RotationType = Enum.RotationType.CameraRelative
	task.delay(WAIT, function()
		-- They switched it off in the meantime.
		if not isHeld and UserInputService.MouseEnabled and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
			settings.RotationType = Enum.RotationType.MovementRelative
		end
	end)
end

return FilmTurn
