--!strict
-- Free models from Roblox's Creator Store that the world is built with, listed once each. Only
-- their shape and picture are used, never anything else that was in the model. All of them are
-- old enough to be open to every game: newer uploads are private to their maker, and draw nothing.
--
-- They are drawn with a SpecialMesh, so nothing has to be loaded or stored before building.

export type Model = {
	Mesh: number,
	Texture: number?,
	Size: Vector3, -- the mesh's own size, so it can be made to fill a part exactly
	Shade: Color3?, -- the average colour of its picture, to work out how to tint it
	SeeThrough: boolean?, -- its picture has holes, such as the gaps between leaves
	By: string, -- who made it
	From: number, -- the asset it came from on the Creator Store
}

local V, RGB = Vector3.new, Color3.fromRGB

local Models = {}

-- 100 to 1,500 triangles each. Look at a new model's weight before adding it.
Models.List = {
	-- A clump of painted leaves. Trees, bushes, ivy, moss and hedges are all made of these.
	Leaves = { Mesh = 9627184750, Texture = 7941435333, Size = V(1.8225, 1.7813, 1.8249), Shade = RGB(150, 190, 190), SeeThrough = true, By = "WeepersKweepers, picture by RMSPlayz", From = 9813558016 },
	-- The same, with bigger and more mixed leaves.
	Foliage = { Mesh = 9627184750, Texture = 9628443858, Size = V(1.8225, 1.7813, 1.8249), Shade = RGB(28, 96, 46), SeeThrough = true, By = "WeepersKweepers", From = 9813558016 },
	Trunk = { Mesh = 9627183849, Size = V(11.8249, 23.544, 12.1075), By = "WeepersKweepers", From = 9813558016 },
	TwistedTrunk = { Mesh = 16460201079, Size = V(28.2675, 45.5158, 30.5488), By = "itsMattDev", From = 112325436271860 },
	SlimTrunk = { Mesh = 16006443837, Size = V(4.1123, 22.5638, 4.5571), By = "eatabler0ck", From = 17118898603 },
	Palm = { Mesh = 1363109948, Texture = 1363110062, Size = V(2.4678, 2.4764, 3.6), Shade = RGB(104, 122, 92), SeeThrough = true, By = "plainoldbread", From = 1363119903 },
	Cactus = { Mesh = 8416219417, Size = V(33.0849, 50, 10.1849), By = "TheFruityDev", From = 8416252791 },
	Flowers = { Mesh = 5547039023, Texture = 5197149333, Size = V(2.1497, 1.6017, 1.7977), Shade = RGB(200, 200, 200), SeeThrough = true, By = "omarllollo", From = 9187115433 },

	Rock1 = { Mesh = 13433890781, Texture = 13433925303, Size = V(7.9342, 10.8594, 8.5183), Shade = RGB(205, 208, 216), By = "robtheidiot", From = 13433995306 },
	Rock2 = { Mesh = 13433891311, Texture = 13433906799, Size = V(6.5687, 11.3906, 6.7301), Shade = RGB(205, 208, 216), By = "robtheidiot", From = 13433995306 },
	Rock3 = { Mesh = 13433891562, Texture = 13433910018, Size = V(6.9078, 7.8125, 6.6824), Shade = RGB(205, 208, 216), By = "robtheidiot", From = 13433995306 },
	Rock4 = { Mesh = 13433891088, Texture = 13433903853, Size = V(5.5337, 5.9633, 5.6027), Shade = RGB(205, 208, 216), By = "robtheidiot", From = 13433995306 },
	Rock5 = { Mesh = 13433891825, Texture = 13433913417, Size = V(5.253, 3.7854, 5.253), Shade = RGB(205, 208, 216), By = "robtheidiot", From = 13433995306 },
	Boulder = { Mesh = 5228946347, Texture = 5301258625, Size = V(2.2747, 2.1823, 1.7519), Shade = RGB(150, 150, 165), By = "Shifigacorn", From = 12283225893 },
	SnowyCliff = { Mesh = 2059651279, Texture = 2059652618, Size = V(60.943, 50, 51.3138), Shade = RGB(190, 195, 205), By = "980246", From = 2547372206 },
	Cliff = { Mesh = 473211502, Texture = 473212369, Size = V(56.6747, 31.8204, 30.0857), Shade = RGB(110, 108, 106), By = "bearduckmonkey", From = 4113251429 },
	Peak = { Mesh = 13387951820, Size = V(50, 15.2431, 50), By = "MrBridenFool", From = 16767318246 },
	Range = { Mesh = 481387250, Texture = 70775403, Size = V(2.0181, 0.4116, 2.047), Shade = RGB(150, 152, 160), By = "John_Doe345357", From = 9403397186 },
	Cloud = { Mesh = 10020796526, Size = V(33.637, 42.4413, 50), By = "Samuel_Alden", From = 10020901782 },
} :: { [string]: Model }

-- Rocks to choose from at random.
Models.Rocks = { "Rock1", "Rock3", "Rock4", "Rock5", "Boulder" }

local function asset(id: number): string
	return `rbxassetid://{id}`
end

-- Draws a part as one of the models, stretched to fill the part. tint is the colour its picture
-- should end up with. Models without a picture show the part's own colour and material.
function Models.dress(part: BasePart, name: string, tint: Color3?)
	local model = Models.List[name]
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = asset(model.Mesh)
	mesh.Scale = part.Size / model.Size
	if model.Texture then
		mesh.TextureId = asset(model.Texture)
		if tint then
			local shade = model.Shade or Color3.new(0.7, 0.7, 0.7)
			mesh.VertexColor = V(tint.R / shade.R, tint.G / shade.G, tint.B / shade.B)
		end
	end
	if model.SeeThrough then
		part.Transparency = 0.02 -- without this, the holes in the picture turn black
	end
	mesh.Parent = part
end

return Models
