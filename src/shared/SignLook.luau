--!strict
-- How every sign in the world looks. Menus have their own look, in UiStyle.
--
-- The signs in town are 3D models: a thick lacquered frame with brass and a line of light in the colour of the
-- shop, a dark panel inside it, and raised letters in gold and orange that are cut in two like an anime title.
-- The red seal has one Japanese character, such as "treasure" for the relics.
-- The models are in ReplicatedStorage.SignModels, only in the place and not in the repo. Don't delete or rename
-- them. Every text has a model of its own: a new or changed text gets painted letters until it has one too.
--
-- Painted letters use Bangers, which is inside Roblox, so they are there at once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SignLook = {}

-- Wide is the width in studs of the part that a kind of sign is made for.
type Kind = { Wide: number, Frame: string? }
local KINDS: { [string]: Kind } = {
	Big = { Wide = 18, Frame = "Big" },
	Portal = { Wide = 14.6, Frame = "Portal" },
	Mid = { Wide = 9, Frame = "Mid" },
	Plaque = { Wide = 6, Frame = "Plaque" },
	Plank = { Wide = 7 }, -- a plain board of a signpost
	Title = { Wide = 7.5 }, -- only letters, for a board that is there already. Its part is 9.4 wide: bigger letters
	Status = { Wide = 9.4 },
}
type Word = { Model: string, Kind: string }
local WORDS: { [string]: Word } = {
	["RELIC CHESTS"] = { Model = "WordRelicChests", Kind = "Big" },
	["UPGRADES"] = { Model = "WordUpgrades", Kind = "Big" },
	["LAST DROP CAFE"] = { Model = "WordLastDropCafe", Kind = "Big" },
	["MY ISLAND"] = { Model = "WordMyIsland", Kind = "Portal" },
	["TOWN"] = { Model = "WordTown", Kind = "Portal" },
	["DUMPLINGS"] = { Model = "WordDumplings", Kind = "Mid" },
	["SWEETS"] = { Model = "WordSweets", Kind = "Mid" },
	["MASKS"] = { Model = "WordMasks", Kind = "Mid" },
	["NOODLES"] = { Model = "WordNoodles", Kind = "Mid" },
	["LANTERNS"] = { Model = "WordLanterns", Kind = "Mid" },
	["CAMPFIRE"] = { Model = "WordCampfire", Kind = "Plank" },
	["MARKET"] = { Model = "WordMarket", Kind = "Plank" },
	["HOT SPRING"] = { Model = "WordHotSpring", Kind = "Plank" },
	["KOI POND"] = { Model = "WordKoiPond", Kind = "Plank" },
	["LOOKOUT"] = { Model = "WordLookout", Kind = "Plank" },
	["DON'T DROP THEM!"] = { Model = "WordDontDropThem", Kind = "Plaque" },
	["PVP"] = { Model = "WordPvp", Kind = "Title" },
	["COMING SOON"] = { Model = "WordComingSoon", Kind = "Status" },
}
-- Where the middle of each model is, from the middle of the part.
local V = Vector3.new
local MIDDLES: { [string]: Vector3 } = {
	FrameBig = V(0, 0.662, 0),
	PanelBig = V(0, 0, -0.22),
	GlowBig = V(0, 0, -0.29),
	FramePortal = V(0, 0.601, 0),
	PanelPortal = V(0, 0, -0.22),
	GlowPortal = V(0, 0, -0.29),
	FrameMid = V(0, 0.4, 0),
	PanelMid = V(0, 0, -0.2),
	GlowMid = V(0, 0, -0.27),
	FramePlaque = V(0, 0, -0.125),
	PanelPlaque = V(0, 0, -0.16),
	GlowPlaque = V(0, 0, -0.23),
	FrameOdds = V(0, 0, -0.255),
	GlowOdds = V(0, 0, -0.35),
	FrameUnlock = V(0, 0, -0.255),
	GlowUnlock = V(0, 0, -0.35),
	Plank = V(0, 0, -0.085),
	WordRelicChests = V(0.044, -0.104, -0.624),
	WordUpgrades = V(0.654, -0.1, -0.625),
	WordLastDropCafe = V(0.031, -0.096, -0.622),
	WordMyIsland = V(0.008, -0.07, -0.624),
	WordTown = V(1.264, -0.083, -0.624),
	WordDumplings = V(0.058, -0.047, -0.511),
	WordSweets = V(0.336, -0.05, -0.513),
	WordMasks = V(0.411, -0.034, -0.513),
	WordNoodles = V(0.085, -0.055, -0.513),
	WordLanterns = V(0.054, -0.055, -0.512),
	WordCampfire = V(-0.016, -0.032, -0.325),
	WordMarket = V(0.007, -0.032, -0.325),
	WordHotSpring = V(0.007, -0.039, -0.325),
	WordKoiPond = V(0.013, -0.035, -0.325),
	WordLookout = V(-0.003, -0.033, -0.325),
	WordDontDropThem = V(-0.01, -0.017, -0.263),
	WordPvp = V(0.022, -0.076, -0.137),
	WordComingSoon = V(-0.009, -0.024, -0.065),
}
local TURN = CFrame.Angles(0, math.pi, 0) -- Roblox turns uploaded models round
local DEEP, BACK = 1.5, 0.5 -- studs. Frames reach this far behind their middle.

SignLook.Font = Font.fromEnum(Enum.Font.Bangers)

local INK = Color3.fromRGB(30, 10, 14)
local CREAM = Color3.fromRGB(255, 244, 220)
local PAINT = ColorSequence.new({ -- light above, then a hard line, then orange
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 252, 226)),
	ColorSequenceKeypoint.new(0.47, Color3.fromRGB(255, 236, 120)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 190, 40)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 120, 20)),
})
local EDGE = 0.06 -- of the size of the letters. Much thicker, and the holes in the letters fill up.
local HIGH = 1.08 -- of the sign. Capitals fill only a part of a line.
local DROP = 0.05 -- how far the dark side of the letters hangs below them
local MOST_PIXELS = 100 -- Roblox makes scaled text no bigger than this

local function addEdge(label: TextLabel)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	edge.LineJoinMode = Enum.LineJoinMode.Miter
	edge.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	edge.Thickness = EDGE
	edge.Color = INK
	edge.Parent = label
end

-- isPlain is for text with colours of its own, because gold paint would change them.
function SignLook.paint(label: TextLabel, isPlain: boolean?)
	label.FontFace = SignLook.Font
	label.TextColor3 = if isPlain then CREAM else Color3.new(1, 1, 1)
	if not isPlain then
		local paint = Instance.new("UIGradient")
		paint.Rotation = 90
		paint.Color = PAINT
		paint.Parent = label
	end
	addEdge(label)
end

local function place(models: Instance, name: string, part: BasePart, at: CFrame, scale: number): MeshPart?
	local model = models:FindFirstChild(name)
	if not model or not model:IsA("MeshPart") then
		return nil
	end
	local copy = model:Clone()
	copy.Name = "SignModel"
	copy.Anchored = true
	copy.CanCollide, copy.CanTouch, copy.CanQuery = false, false, false
	copy.Size *= scale
	copy.CFrame = at * CFrame.new(MIDDLES[name] * scale) * TURN
	copy.Parent = part.Parent
	return copy
end

-- Puts a frame round a part, and a line of light in its colour. The part itself stays, for text that changes.
function SignLook.frame(part: BasePart, kind: string, at: CFrame?, scale: number?)
	local models = ReplicatedStorage:FindFirstChild("SignModels")
	if not models then
		return
	end
	local middle, size = at or part.CFrame, scale or 1
	place(models, "Frame" .. kind, part, middle, size)
	local panel = place(models, "Panel" .. kind, part, middle, size)
	local look = panel and panel:FindFirstChildOfClass("SurfaceAppearance")
	if panel and look then
		look.Color = part.Color
		panel.CastShadow = false
	end
	local glow = place(models, "Glow" .. kind, part, middle, size)
	if glow then
		local hue, strong = part.Color:ToHSV()
		glow.Material = Enum.Material.Neon
		glow.Color = Color3.fromHSV(hue, math.min(strong, 0.75), 1)
		glow.CastShadow = false
	end
end

-- The model of a sign in place of the part. Returns false if there is none for this text.
local function writeModel(part: BasePart, text: string): boolean
	local models = ReplicatedStorage:FindFirstChild("SignModels")
	local word = WORDS[text]
	if not models or not word or not models:FindFirstChild(word.Model) then
		return false
	end
	local kind = KINDS[word.Kind]
	local scale = part.Size.X / kind.Wide
	local isDeep = part.Size.Z > DEEP -- a thick block, such as on the small portals, keeps the sign on its front
	local at = if isDeep then part.CFrame * CFrame.new(0, 0, -part.Size.Z / 2 - BACK * scale) else part.CFrame
	if kind.Frame then
		SignLook.frame(part, kind.Frame, at, scale)
	elseif word.Kind == "Plank" then
		place(models, "Plank", part, at, scale)
	end
	local letters = place(models, word.Model, part, at, scale)
	if letters then
		letters.CastShadow = false
	end
	if not isDeep then
		part.Transparency = 1
		part.CastShadow = false
	end
	return true
end

-- One line of text on the front (-Z) of a part: a model, or painted letters with a dark side under them.
function SignLook.write(part: BasePart, text: string)
	if writeModel(part, text) then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.min(50, MOST_PIXELS / (part.Size.Y * HIGH)) -- so that big signs get big letters
	gui.LightInfluence = 0.35 -- a little darker in the shade
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local function add(y: number): TextLabel
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, y)
		label.Size = UDim2.fromScale(0.88, HIGH)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Text = text
		label.Parent = gui
		return label
	end
	local side = add(0.5 + DROP)
	side.Name = "Side"
	side.FontFace = SignLook.Font
	side.TextColor3 = INK
	addEdge(side)
	local letters = add(0.5)
	letters.ZIndex = 2
	SignLook.paint(letters)
	gui.Parent = part
end

return SignLook
