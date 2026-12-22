--!strict
-- Puts cartoon writing on the front (-Z) of a part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)

return function(part: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	Studs.apply(part, Enum.NormalId.Front) -- flat behind the writing
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	UiStyle.text(label, 5)
	label.Text = text
	label.Parent = gui
	gui.Parent = part
end
