--!strict
-- Shows how much each hero earns every second above their head: the heroes in the player's own
-- house, and everyone's followers. The server works out the numbers, and this only draws them.
--
-- A model gets one if it is tagged IncomeTag. Heroes in a house have the attribute Income.
-- Followers have Owner and Slot, because their number is on the player, as PetIncome1 to PetIncome5.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local TAG = "IncomeTag"
local FONT = Enum.Font.FredokaOne -- only for these numbers. The rest of the game has UiStyle.Font
local SIZE = Vector2.new(3, 0.75) -- studs, for a full-size hero
local SMALLEST = 0.75 -- of that, so a small follower's number can still be read
local GAP = 0.35 -- studs between the head and the number
local HOUSE_DISTANCE, FOLLOWER_DISTANCE = 90, 55 -- studs. Further away it is hidden.
local HEAD_WIDTH = 1.4 -- studs. Wings and weapons further out don't push the number up.

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui") -- a Folder would be cleared when the player dies
gui.Name = "IncomeTags"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local tags: { [Model]: { Gui: BillboardGui, Links: { RBXScriptConnection } } } = {}

local function remove(model: Instance)
	local tag = tags[model :: Model]
	if tag then
		tags[model :: Model] = nil
		for _, link in tag.Links do
			link:Disconnect()
		end
		tag.Gui:Destroy()
	end
end

-- From the middle of the body to the top of the head, hat or hair.
local function getTop(model: Model, body: BasePart, scale: number): number
	local top = 2.5 * scale
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local offset = part.Position - body.Position
			if (offset * Vector3.new(1, 0, 1)).Magnitude < HEAD_WIDTH * scale then
				local place, size = part.CFrame, part.Size
				local half = (math.abs(place.RightVector.Y) * size.X + math.abs(place.UpVector.Y) * size.Y + math.abs(place.LookVector.Y) * size.Z) / 2
				top = math.max(top, offset.Y + half)
			end
		end
	end
	return math.min(top, 6 * scale)
end

local function add(model: Instance)
	if not model:IsA("Model") or tags[model] then
		return
	end
	local owner = model:GetAttribute("Owner")
	local source: Instance? = if type(owner) == "number" then Players:GetPlayerByUserId(owner) else model
	local name = if type(owner) == "number" then `PetIncome{model:GetAttribute("Slot")}` else "Income"
	if not source then
		return
	end

	local board = Instance.new("BillboardGui")
	board.Name = "Income"
	board.LightInfluence = 0
	board.MaxDistance = if source == model then HOUSE_DISTANCE else FOLLOWER_DISTANCE
	board.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	UiStyle.text(label, 0.1)
	label.Font = FONT
	label.TextColor3 = UiStyle.Colors.Yellow
	-- The outline shrinks with the number, so it doesn't fill the letters from far away.
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	end
	local shadow = label:FindFirstChild("TextShadow")
	if shadow then
		shadow:Destroy()
	end
	label.Parent = board

	local function update()
		local body = model.PrimaryPart
		local income = source:GetAttribute(name)
		local isMine = true
		if source == model then
			local island = model:FindFirstAncestor(tostring(player:GetAttribute("Island")))
			isMine = island ~= nil -- IslandText hides the writing on other islands too
		end
		board.Enabled = isMine and body ~= nil and type(income) == "number"
		if body and type(income) == "number" then
			local scale = model:GetScale()
			local size = SIZE * math.max(scale, SMALLEST)
			board.Size = UDim2.fromScale(size.X, size.Y)
			board.StudsOffsetWorldSpace = Vector3.new(0, getTop(model, body, scale) + GAP + size.Y / 2, 0)
			board.Adornee = body
			label.Text = `¥{Widgets.shortNumber(income)}/s`
		end
	end
	tags[model] = {
		Gui = board,
		Links = {
			source:GetAttributeChangedSignal(name):Connect(update),
			model:GetPropertyChangedSignal("PrimaryPart"):Connect(update),
			player:GetAttributeChangedSignal("Island"):Connect(update),
		},
	}
	board.Parent = gui
	update()
	task.delay(1, function() -- the rest of a hero can load just after the body
		if tags[model] then
			update()
		end
	end)
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
for _, model in CollectionService:GetTagged(TAG) do
	add(model)
end
