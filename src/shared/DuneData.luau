--!strict
-- Where everything in the bone desert of World 2 stands. Written by scene.py, from Crisp1237's Blender file: don't edit it by hand.
-- Studs from the middle of the island's front edge: X to the side, Along the course, Up from the start.

local V, CF = Vector3.new, CFrame.new

export type Step = { Model: string, X: number, Along: number, Up: number, Turn: number, Scale: number }

local DuneData = {}

DuneData.Start = V(0, 60, -25) -- the middle of an island's front edge
DuneData.Finish = { Along = 276, Up = 7, Length = 40 }
DuneData.Hub = { Along = 147, Up = 4 }

-- Size is the model's own size, and Middle is where its middle is from the point it stands on.
DuneData.Models = {
	Backbone = { Size = V(38.711, 6.8901, 11.948), Middle = V(-0.13867, 2.534, -0.67624) },
	BackboneInk = { Size = V(38.964, 7.169, 12.256), Middle = V(-0.11625, 2.5425, -0.67714) },
	Beam = { Size = V(3.2, 76.061, 16.101), Middle = V(0, -37.969, -0.85032) },
	BeamInk = { Size = V(3.4561, 76.297, 16.344), Middle = V(0, -37.963, -0.85748) },
	Beast = { Size = V(17.506, 78.064, 44.559), Middle = V(0, -36.99, -1.9401) },
	BeastInk = { Size = V(17.902, 78.395, 44.948), Middle = V(0, -36.961, -1.9395) },
	BigSkull = { Size = V(21.56, 23.986, 25.468), Middle = V(0, 8.6869, 1.5959) },
	BigSkullInk = { Size = V(22.159, 24.538, 26.057), Middle = V(0, 8.7098, 1.5945) },
	Blade = { Size = V(14.337, 72.95, 10.166), Middle = V(0.00021672, -36.425, -1.2895) },
	BladeInk = { Size = V(14.602, 73.229, 10.497), Middle = V(0.0020552, -36.395, -1.2905) },
	Box = { Size = V(27, 32, 23.6), Middle = V(0, 6, 0.3) },
	BoxInk = { Size = V(27.404, 32.404, 24.004), Middle = V(0, 6, 0.3) },
	Broken = { Size = V(14.858, 76.765, 14.75), Middle = V(0, -37.618, 0) },
	BrokenInk = { Size = V(15.109, 77.312, 14.998), Middle = V(0, -37.459, 0) },
	BrokenRed = { Size = V(13.547, 76.906, 13.448), Middle = V(0, -37.547, 0) },
	BrokenRedInk = { Size = V(13.797, 77.496, 13.697), Middle = V(0, -37.367, 0) },
	Capital = { Size = V(10.051, 76, 9.9777), Middle = V(0, -38, 0) },
	CapitalInk = { Size = V(10.301, 76.275, 10.226), Middle = V(0, -37.978, 0) },
	Claw = { Size = V(9.2, 44.431, 15.24), Middle = V(0, -22.141, -5.8962) },
	ClawInk = { Size = V(9.4561, 44.683, 15.542), Middle = V(0, -22.136, -5.8798) },
	Column = { Size = V(9.2, 110, 9.1329), Middle = V(0, -21, 0) },
	ColumnInk = { Size = V(9.5678, 110.36, 9.4981), Middle = V(0, -20.988, 0) },
	Court = { Size = V(45, 53.5, 41), Middle = V(0, -19.25, -20) },
	CourtInk = { Size = V(45.289, 53.888, 41.289), Middle = V(0, -19.201, -20) },
	CragA = { Size = V(26.706, 78, 22.868), Middle = V(1.3644, 23, -0.14826) },
	CragAInk = { Size = V(27.323, 78.572, 23.502), Middle = V(1.3821, 23.025, -0.15219) },
	CragB = { Size = V(33.33, 78, 23.115), Middle = V(0.64169, 23, 0.03079) },
	CragBInk = { Size = V(34.014, 78.593, 23.834), Middle = V(0.65688, 23.028, -0.0023284) },
	CragC = { Size = V(29.741, 78, 24.841), Middle = V(1.459, 23, -0.46218) },
	CragCInk = { Size = V(30.391, 78.578, 25.47), Middle = V(1.474, 23.03, -0.46369) },
	Crescent = { Size = V(19.985, 17.698, 1), Middle = V(0.0051064, -1.1439, -0.5) },
	Drums = { Size = V(10.24, 76, 10.24), Middle = V(0, -38, 0) },
	DrumsInk = { Size = V(10.491, 76.253, 10.491), Middle = V(0, -37.988, 0) },
	DuneFar = { Size = V(1800, 119.11, 2000), Middle = V(0, 16.957, -300) },
	DuneLines = { Size = V(338.28, 35.41, 492.63), Middle = V(0.49569, -10.755, -150.72) },
	DuneNear = { Size = V(320, 39.629, 520), Middle = V(0, -8.9271, -150) },
	Femur = { Size = V(8.15, 76.144, 16.25), Middle = V(1.075, -37.928, 0.225) },
	FemurInk = { Size = V(8.49, 76.387, 16.59), Middle = V(1.075, -37.919, 0.225) },
	GiantA = { Size = V(40.735, 121.62, 31.373), Middle = V(1.282, 48.009, -0.42045) },
	GiantB = { Size = V(36.722, 121.62, 30.422), Middle = V(-0.0071001, 48.009, 0.67435) },
	GiantC = { Size = V(46.304, 121.61, 36.461), Middle = V(2.2552, 48.012, 0.21361) },
	Hall = { Size = V(128.8, 76, 116.4), Middle = V(0, -38, 44.2) },
	HallInk = { Size = V(129.5, 76.329, 117.1), Middle = V(0, -37.814, 44.2) },
	Hand = { Size = V(10.625, 76.172, 14.501), Middle = V(0.12319, -37.916, -1.2001) },
	HandInk = { Size = V(10.96, 76.451, 14.833), Middle = V(0.12099, -37.888, -1.196) },
	Hip = { Size = V(19.366, 72.7, 10.8), Middle = V(0.00027418, -36.35, 0) },
	HipInk = { Size = V(19.645, 72.979, 11.14), Middle = V(0.0024033, -36.32, 0) },
	Jaw = { Size = V(15.901, 70.907, 12.898), Middle = V(-0.0011764, -34.746, -0.16698) },
	JawInk = { Size = V(16.191, 71.184, 13.211), Middle = V(-0.0094671, -34.718, -0.17608) },
	OldDrums = { Size = V(9.28, 76.03, 9.28), Middle = V(0, -37.985, 0) },
	OldDrumsInk = { Size = V(9.5307, 76.252, 9.5307), Middle = V(0, -37.989, 0) },
	OldFemur = { Size = V(8.15, 76.105, 16.25), Middle = V(1.075, -37.948, 0.225) },
	OldFemurInk = { Size = V(8.49, 76.387, 16.59), Middle = V(1.075, -37.919, 0.225) },
	OldStump = { Size = V(9.0473, 76.03, 9.28), Middle = V(0, -37.985, 0) },
	OldStumpInk = { Size = V(9.3788, 76.166, 9.62), Middle = V(0, -37.916, 0) },
	OldToppled = { Size = V(4.8666, 75.999, 13.459), Middle = V(0, -38.001, 0.07075) },
	OldToppledInk = { Size = V(5.1899, 76.099, 14.887), Middle = V(0, -37.95, 0.11514) },
	Palace = { Size = V(170, 112, 61.6), Middle = V(0, 42, 0.8) },
	PalaceInk = { Size = V(170.71, 112.73, 62.412), Middle = V(0, 42.017, 0.74048) },
	Peaks = { Size = V(954.07, 111.23, 1095.2), Middle = V(-2.0345, 38.614, -73.121) },
	Pillar = { Size = V(14.421, 76, 14.316), Middle = V(0, -38, 0) },
	PillarInk = { Size = V(14.672, 76.276, 14.565), Middle = V(0, -37.977, 0) },
	Railing = { Size = V(96.636, 3.8, 82.407), Middle = V(0, 1.7, 45.115) },
	Ramp = { Size = V(3.2, 78.099, 16.519), Middle = V(0, -36.951, -0.6429) },
	RampInk = { Size = V(3.4561, 78.364, 16.808), Middle = V(5.9605e-08, -36.93, -0.64149) },
	RedPillar = { Size = V(17.4, 170, 17.273), Middle = V(0, 65, 0) },
	RedPillarInk = { Size = V(18.059, 170.61, 17.927), Middle = V(0, 65.001, 0) },
	RedTop = { Size = V(10.12, 76.01, 10.046), Middle = V(0, -37.995, 0) },
	RedTopInk = { Size = V(10.37, 76.241, 10.295), Middle = V(0, -37.995, 0) },
	Ribs = { Size = V(90.34, 112.97, 57.794), Middle = V(0, 15.538, -0.50308) },
	RibsInk = { Size = V(91.04, 113.61, 58.299), Middle = V(0, 15.543, -0.47602) },
	Rubble = { Size = V(38.858, 18.954, 29.83), Middle = V(-1.409, 3.8244, -1.0157) },
	RubbleInk = { Size = V(39.142, 19.231, 30.099), Middle = V(-1.4024, 3.8244, -1.0284) },
	RuinArch = { Size = V(38, 68.499, 25.663), Middle = V(0, 22.249, 2.034) },
	RuinArchInk = { Size = V(38.323, 68.846, 26.148), Middle = V(0, 22.261, 2.0493) },
	RuinColumns = { Size = V(72.8, 45, 32.579), Middle = V(0, 10.5, 0) },
	RuinColumnsInk = { Size = V(73.191, 45.309, 32.975), Middle = V(-0.0075016, 10.49, 0) },
	RuinTower = { Size = V(39.744, 76.4, 34.618), Middle = V(1.0949, 26.2, 2.9204) },
	RuinTowerInk = { Size = V(40.3, 76.804, 35.171), Middle = V(1.0663, 26.2, 2.9161) },
	RuinWall = { Size = V(95.94, 39.96, 18.446), Middle = V(0, 9.98, 6.5278) },
	RuinWallInk = { Size = V(96.229, 40.249, 18.788), Middle = V(0, 9.98, 6.5548) },
	SandBurst = { Size = V(16.991, 21.318, 16.613), Middle = V(0.28254, 8.3437, 0.010234) },
	Shard = { Size = V(1.8251, 1.7557, 1.6629), Middle = V(0.03935, -0.2021, -0.1359) },
	ShardGrey = { Size = V(1.477, 1.8493, 1.429), Middle = V(-0.06961, -0.1142, 0.17207) },
	Skull = { Size = V(15.103, 72.1, 11.576), Middle = V(0.00020671, -36.05, 0.72543) },
	SkullInk = { Size = V(15.366, 72.379, 11.91), Middle = V(0.0019827, -36.02, 0.72462) },
	Slab = { Size = V(7.6735, 76.808, 7.528), Middle = V(-0.1125, -37.596, 0.08898) },
	SlabInk = { Size = V(8.896, 77.108, 8.8971), Middle = V(0.28547, -37.445, -0.4047) },
	Spine = { Size = V(11.387, 74.49, 15.573), Middle = V(0.0002656, -35.745, 0) },
	SpineInk = { Size = V(11.664, 74.754, 15.881), Middle = V(0.0023572, -35.723, 0) },
	StumpA = { Size = V(10.985, 76, 10.985), Middle = V(0, -38, 0) },
	StumpAInk = { Size = V(11.318, 76.167, 11.318), Middle = V(0, -37.915, 0) },
	StumpB = { Size = V(8.0365, 76, 8.0365), Middle = V(0, -38, 0) },
	StumpBInk = { Size = V(8.3649, 76.164, 8.3649), Middle = V(0, -37.917, 0) },
	Toppled = { Size = V(4.8666, 76.08, 14.648), Middle = V(0, -37.96, 0.11174) },
	ToppledInk = { Size = V(5.1899, 76.204, 14.887), Middle = V(0, -37.897, 0.11514) },
	Tower = { Size = V(60, 145, 60), Middle = V(0, 58.5, 0) },
	TowerInk = { Size = V(60.901, 146, 60.901), Middle = V(0, 58.602, 0) },
	TreeA = { Size = V(16.121, 28.017, 15.053), Middle = V(-0.23602, 10.733, -1.8708) },
	TreeAInk = { Size = V(16.355, 28.192, 15.278), Middle = V(-0.23433, 10.725, -1.8738) },
	TreeB = { Size = V(19.094, 24.332, 11.597), Middle = V(2.2923, 9.074, -0.041168) },
	TreeBInk = { Size = V(19.316, 24.507, 11.822), Middle = V(2.287, 9.0791, -0.044527) },
	TreeC = { Size = V(17.669, 36.689, 19.058), Middle = V(2.4403, 14.739, 2.6136) },
	TreeCInk = { Size = V(17.897, 36.911, 19.278), Middle = V(2.4386, 14.738, 2.6183) },
	Twin = { Size = V(7.7274, 77.4, 12.748), Middle = V(0, -37.3, 0.18977) },
	TwinInk = { Size = V(8.0558, 77.564, 13.08), Middle = V(0, -37.217, 0.18773) },
	Vertebra = { Size = V(17.193, 71.4, 10.231), Middle = V(-0.00064325, -35.7, 0.50162) },
	VertebraInk = { Size = V(17.447, 71.668, 10.568), Middle = V(-0.006412, -35.675, 0.50227) },
	VioletSky = { Size = V(1579, 913.1, 1579), Middle = V(0, 332.97, 0) },
} :: { [string]: { Size: Vector3, Middle: Vector3 } }

-- The simple invisible shapes that players stand on: shape, size and place. Cylinders are upright.
DuneData.Solids = {
	Pillar = {
		{ "Cylinder", V(7.5, 3, 7.5), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Broken = {
		{ "Cylinder", V(6.596, 3, 6.596), CF(-0.33743, -1.4616, 0, 0.97437, 0.22495, 0, -0.22495, 0.97437, 0, 0, 0, 1) },
	},
	BrokenRed = {
		{ "Cylinder", V(6.014, 3, 6.014), CF(0.43856, -1.4345, 0, 0.9563, -0.29237, 0, 0.29237, 0.9563, 0, 0, 0, 1) },
	},
	Slab = {
		{ "Block", V(7.6, 1.5, 7.6), CF(-0.11668, -0.73671, 0.0784, 0.98769, 0.15558, 0.01635, -0.15643, 0.98228, 0.10324, 0, -0.10453, 0.99452) },
	},
	Column = {
		{ "Cylinder", V(5.2, 60, 5.2), CF(0, 4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RedTop = {
		{ "Cylinder", V(6.04, 3, 6.04), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Beam = {
		{ "Block", V(2.5, 1.6, 14.7), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Ramp = {
		{ "Block", V(2.5, 1.6, 15.334), CF(0, -0.76626, -0.22988, 1, 0, 0, 0, 0.95783, -0.28735, 0, 0.28735, 0.95783) },
	},
	StumpA = {
		{ "Cylinder", V(6.8, 3, 6.8), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	StumpB = {
		{ "Cylinder", V(5, 3, 5), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	OldStump = {
		{ "Cylinder", V(5.6, 3, 5.6), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Drums = {
		{ "Cylinder", V(6.3, 3, 6.3), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	OldDrums = {
		{ "Cylinder", V(5.7, 3, 5.7), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Capital = {
		{ "Cylinder", V(7.1, 1.5, 7.1), CF(0, -0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Twin = {
		{ "Cylinder", V(4.8, 3, 4.8), CF(0, -1.5, 2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.2, 3, 4.2), CF(0.3, -0.1, -2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Toppled = {
		{ "Block", V(2.7, 1.8, 13.4), CF(0, -0.9, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	OldToppled = {
		{ "Block", V(2.7, 1.8, 13.4), CF(0, -0.9, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Femur = {
		{ "Block", V(2.4, 1.6, 15.1), CF(0, -0.8, 0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	OldFemur = {
		{ "Block", V(2.4, 1.6, 15.1), CF(0, -0.8, 0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Spine = {
		{ "Block", V(2.7, 1.6, 2.5903), CF(0, -0.3285, 5.0423, 1, 0, 0, 0, 0.93146, -0.36385, 0, 0.36385, 0.93146) },
		{ "Block", V(2.7, 1.6, 2.4911), CF(0, 0.30444, 3.0175, 1, 0, 0, 0, 0.97362, -0.22819, 0, 0.22819, 0.97362) },
		{ "Block", V(2.7, 1.6, 2.4398), CF(0, 0.6191, 1.0044, 1, 0, 0, 0, 0.99696, -0.07789, 0, 0.07789, 0.99696) },
		{ "Block", V(2.7, 1.6, 2.4398), CF(0, 0.6191, -1.0044, 1, 0, 0, 0, 0.99696, 0.07789, 0, -0.07789, 0.99696) },
		{ "Block", V(2.7, 1.6, 2.4911), CF(0, 0.30444, -3.0175, 1, 0, 0, 0, 0.97362, 0.22819, 0, -0.22819, 0.97362) },
		{ "Block", V(2.7, 1.6, 2.5903), CF(0, -0.3285, -5.0423, 1, 0, 0, 0, 0.93146, 0.36385, 0, -0.36385, 0.93146) },
	},
	Blade = {
		{ "Cylinder", V(6.6, 1.5, 6.6), CF(0, -0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2, 1.5, 5), CF(0, -0.75, -2.35, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2, 1.5, 5), CF(-2.0352, -0.75, 1.175, -0.5, 0, 0.86603, 0, 1, 0, -0.86603, 0, -0.5) },
		{ "Block", V(2, 1.5, 5), CF(2.0352, -0.75, 1.175, -0.5, 0, -0.86603, 0, 1, 0, 0.86603, 0, -0.5) },
	},
	Hand = {
		{ "Cylinder", V(5.4, 1.6, 5.4), CF(0, -0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Vertebra = {
		{ "Cylinder", V(5.6, 3, 5.6), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Skull = {
		{ "Ball", V(9.8, 9.8, 9.8), CF(0, -4.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Jaw = {
		{ "Block", V(2.1, 1.6, 2.6409), CF(-1.1, -0.8, 4.6, 0.34174, 0, 0.93979, 0, 1, 0, -0.93979, 0, 0.34174) },
		{ "Block", V(2.1, 1.6, 3.1636), CF(-2.8, -0.8, 2.9, 0.90796, 0, 0.41906, 0, 1, 0, -0.41906, 0, 0.90796) },
		{ "Block", V(2.1, 1.6, 3.7132), CF(-3.55, -0.8, -0.1, 0.99613, 0, 0.08789, 0, 1, 0, -0.08789, 0, 0.99613) },
		{ "Block", V(2.1, 1.6, 3.9014), CF(-3.65, -0.8, -3.6, 0.99961, 0, -0.02777, 0, 1, 0, 0.02777, 0, 0.99961) },
		{ "Block", V(2.1, 1.6, 2.6409), CF(1.1, -0.8, 4.6, 0.34174, 0, -0.93979, 0, 1, 0, 0.93979, 0, 0.34174) },
		{ "Block", V(2.1, 1.6, 3.1636), CF(2.8, -0.8, 2.9, 0.90796, 0, -0.41906, 0, 1, 0, 0.41906, 0, 0.90796) },
		{ "Block", V(2.1, 1.6, 3.7132), CF(3.55, -0.8, -0.1, 0.99613, 0, -0.08789, 0, 1, 0, 0.08789, 0, 0.99613) },
		{ "Block", V(2.1, 1.6, 3.9014), CF(3.65, -0.8, -3.6, 0.99961, 0, 0.02777, 0, 1, 0, -0.02777, 0, 0.99961) },
	},
	Hip = {
		{ "Block", V(2.5, 1.6, 2.5258), CF(1.075, -0.8, 4.0119, 0.25882, 0, -0.96593, 0, 1, 0, 0.96593, 0, 0.25882) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(2.9369, -0.8, 2.9369, 0.70711, 0, -0.70711, 0, 1, 0, 0.70711, 0, 0.70711) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(4.0119, -0.8, 1.075, 0.96593, 0, -0.25882, 0, 1, 0, 0.25882, 0, 0.96593) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(4.0119, -0.8, -1.075, 0.96593, 0, 0.25882, 0, 1, 0, -0.25882, 0, 0.96593) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(2.9369, -0.8, -2.9369, 0.70711, 0, 0.70711, 0, 1, 0, -0.70711, 0, 0.70711) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(1.075, -0.8, -4.0119, 0.25882, 0, 0.96593, 0, 1, 0, -0.96593, 0, 0.25882) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(-1.075, -0.8, -4.0119, -0.25882, 0, 0.96593, 0, 1, 0, -0.96593, 0, -0.25882) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(-2.9369, -0.8, -2.9369, -0.70711, 0, 0.70711, 0, 1, 0, -0.70711, 0, -0.70711) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(-4.0119, -0.8, -1.075, -0.96593, 0, 0.25882, 0, 1, 0, -0.25882, 0, -0.96593) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(-4.0119, -0.8, 1.075, -0.96593, 0, -0.25882, 0, 1, 0, 0.25882, 0, -0.96593) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(-2.9369, -0.8, 2.9369, -0.70711, 0, -0.70711, 0, 1, 0, 0.70711, 0, -0.70711) },
		{ "Block", V(2.5, 1.6, 2.5258), CF(-1.075, -0.8, 4.0119, -0.25882, 0, -0.96593, 0, 1, 0, 0.96593, 0, -0.25882) },
	},
	Claw = {
		{ "Cylinder", V(3.3, 3, 3.3), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Beast = {
		{ "Cylinder", V(6.2, 3, 6.2), CF(0, -1.7, 13.5, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Ball", V(9.8, 9.8, 9.8), CF(0, -5.1, 13.5, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2.1875, 1.5, 1.9771), CF(-1.9146, -0.99582, 6.2, 0, -0.44721, -0.89443, 0, 0.89443, -0.44721, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 1.8207), CF(-0.6267, -0.5648, 6.2, 0, -0.1644, -0.98639, 0, 0.98639, -0.1644, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 1.8207), CF(0.6267, -0.5648, 6.2, 0, 0.1644, -0.98639, 0, 0.98639, 0.1644, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 1.9771), CF(1.9146, -0.99582, 6.2, 0, 0.44721, -0.89443, 0, 0.89443, 0.44721, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.5299), CF(-2.8977, -0.43131, 0.6, 0, -0.33634, -0.94174, 0, 0.94174, -0.33634, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.4148), CF(-0.96134, 0.03026, 0.6, 0, -0.11821, -0.99299, 0, 0.99299, -0.11821, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.4148), CF(0.96134, 0.03026, 0.6, 0, 0.11821, -0.99299, 0, 0.99299, 0.11821, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.5299), CF(2.8977, -0.43131, 0.6, 0, 0.33634, -0.94174, 0, 0.94174, 0.33634, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.7192), CF(-3.2175, -0.23805, -5, 0, -0.31002, -0.95073, 0, 0.95073, -0.31002, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.6135), CF(-1.069, 0.22939, -5, 0, -0.10806, -0.99414, 0, 0.99414, -0.10806, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.6135), CF(1.069, 0.22939, -5, 0, 0.10806, -0.99414, 0, 0.99414, 0.10806, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.7192), CF(3.2175, -0.23805, -5, 0, 0.31002, -0.95073, 0, 0.95073, 0.31002, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.3427), CF(-2.5746, -0.72262, -10.6, 0, -0.36717, -0.93016, 0, 0.93016, -0.36717, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.2164), CF(-0.85216, -0.26859, -10.6, 0, -0.13045, -0.99145, 0, 0.99145, -0.13045, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.2164), CF(0.85216, -0.26859, -10.6, 0, 0.13045, -0.99145, 0, 0.99145, 0.13045, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 2.3427), CF(2.5746, -0.72262, -10.6, 0, 0.36717, -0.93016, 0, 0.93016, 0.36717, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 1.8882), CF(-1.7458, -1.2861, -16.2, 0, -0.47222, -0.88148, 0, 0.88148, -0.47222, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 1.7221), CF(-0.56816, -0.86332, -16.2, 0, -0.17579, -0.98443, 0, 0.98443, -0.17579, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 1.7221), CF(0.56816, -0.86332, -16.2, 0, 0.17579, -0.98443, 0, 0.98443, 0.17579, 1, 0, 0) },
		{ "Block", V(2.1875, 1.5, 1.8882), CF(1.7458, -1.2861, -16.2, 0, 0.47222, -0.88148, 0, 0.88148, 0.47222, 1, 0, 0) },
	},
} :: { [string]: { any } }

-- Steps that don't last: Simulation/Crumble has both kinds.
DuneData.Falls = {
	Pillar = "Slide",
	Broken = "Crumble",
	BrokenRed = "Crumble",
	Slab = "Crumble",
	OldStump = "Crumble",
	OldDrums = "Crumble",
	OldToppled = "Crumble",
	OldFemur = "Crumble",
	Vertebra = "Slide",
} :: { [string]: string }

-- The steps of each stage. The start, the skull with its ribs in the middle and the finish never move.
DuneData.Stages = {
	{ -- Stage 1
		{ Model = "RedTop", X = -12.86, Along = 7.46, Up = 1.05, Turn = -0.034, Scale = 1.21 },
		{ Model = "Toppled", X = -9.57, Along = 21.67, Up = 1.94, Turn = 0.173, Scale = 1.198 },
		{ Model = "Skull", X = -10.7, Along = 36.97, Up = 3.51, Turn = 0.212, Scale = 1.253 },
		{ Model = "Drums", X = -13.76, Along = 47.54, Up = 3.67, Turn = 0.381, Scale = 1.238 },
		{ Model = "Twin", X = -20.19, Along = 59.56, Up = 4.64, Turn = 0.661, Scale = 1.231 },
		{ Model = "Skull", X = -26.97, Along = 70.49, Up = 4, Turn = 0.417, Scale = 1.188 },
		{ Model = "Broken", X = -32.11, Along = 80.14, Up = 4.61, Turn = 0.491, Scale = 1.186 },
		{ Model = "OldStump", X = -35.39, Along = 90.52, Up = 4.3, Turn = 0.053, Scale = 1.196 },
		{ Model = "BrokenRed", X = -32.36, Along = 100.9, Up = 4.77, Turn = -0.536, Scale = 1.232 },
		{ Model = "Vertebra", X = -25.94, Along = 109.83, Up = 4.65, Turn = -0.614, Scale = 1.229 },
		{ Model = "Twin", X = -15.94, Along = 118.75, Up = 3.92, Turn = -0.77, Scale = 1.229 },
		{ Model = "StumpB", X = -7.85, Along = 128.04, Up = 3.66, Turn = -0.583, Scale = 1.159 },
		{ Model = "Ramp", X = 10.31, Along = 12.2, Up = 0.1, Turn = -0.262, Scale = 1.131 },
		{ Model = "Drums", X = 16.87, Along = 26.41, Up = 1.77, Turn = -0.44, Scale = 1.116 },
		{ Model = "Slab", X = 17.77, Along = 37.88, Up = 2.1, Turn = 0.035, Scale = 1.115 },
		{ Model = "Vertebra", X = 19.45, Along = 48.99, Up = 2.94, Turn = -0.133, Scale = 1.102 },
		{ Model = "OldToppled", X = 23, Along = 63.2, Up = 4.15, Turn = -0.268, Scale = 1.101 },
		{ Model = "Broken", X = 26.65, Along = 77.95, Up = 4.4, Turn = -0.157, Scale = 1.147 },
		{ Model = "Twin", X = 28.38, Along = 91.43, Up = 3.74, Turn = -0.081, Scale = 1.156 },
		{ Model = "Femur", X = 21.3, Along = 107.64, Up = 4.52, Turn = 0.578, Scale = 1.087 },
		{ Model = "Toppled", X = 9.88, Along = 124.04, Up = 3.39, Turn = 0.572, Scale = 1.124 },
		{ Model = "Twin", X = -8.43, Along = 171.91, Up = 4.6, Turn = 0.383, Scale = 1.159 },
		{ Model = "OldStump", X = -13.47, Along = 183.53, Up = 5.26, Turn = 0.387, Scale = 1.117 },
		{ Model = "Femur", X = -18.71, Along = 197.9, Up = 5.49, Turn = 0.08, Scale = 1.071 },
		{ Model = "BrokenRed", X = -21.24, Along = 213.4, Up = 6.15, Turn = 0.161, Scale = 1.151 },
		{ Model = "Broken", X = -23.32, Along = 224.54, Up = 7.54, Turn = 0.299, Scale = 1.145 },
		{ Model = "Vertebra", X = -24.71, Along = 235.51, Up = 7.15, Turn = 0.007, Scale = 1.172 },
		{ Model = "OldDrums", X = -24.98, Along = 245.84, Up = 7.1, Turn = 0.094, Scale = 1.084 },
		{ Model = "Twin", X = -22.82, Along = 258.6, Up = 6.72, Turn = -0.325, Scale = 1.172 },
		{ Model = "RedTop", X = -17.77, Along = 270.7, Up = 6.86, Turn = -0.383, Scale = 1.167 },
		{ Model = "Femur", X = 13.1, Along = 172.23, Up = 4.96, Turn = -0.978, Scale = 1.195 },
		{ Model = "Toppled", X = 30.24, Along = 184.82, Up = 5.21, Turn = -0.782, Scale = 1.238 },
		{ Model = "StumpA", X = 36.18, Along = 198.87, Up = 7.21, Turn = 0.208, Scale = 1.23 },
		{ Model = "StumpB", X = 32.71, Along = 209.04, Up = 7.83, Turn = 0.493, Scale = 1.253 },
		{ Model = "Skull", X = 27.45, Along = 217.76, Up = 8.22, Turn = 0.678, Scale = 1.201 },
		{ Model = "OldDrums", X = 21.45, Along = 226.31, Up = 8.15, Turn = 0.684, Scale = 1.187 },
		{ Model = "RedTop", X = 15.87, Along = 235.03, Up = 8.31, Turn = 0.392, Scale = 1.159 },
		{ Model = "Slab", X = 11.66, Along = 245.52, Up = 7.93, Turn = 0.122, Scale = 1.165 },
		{ Model = "Capital", X = 11.02, Along = 257.47, Up = 7.44, Turn = 0.049, Scale = 1.209 },
		{ Model = "Pillar", X = 16.09, Along = 268.93, Up = 6.75, Turn = -0.641, Scale = 1.251 },
		{ Model = "Column", X = -23.49, Along = 97.75, Up = -28.83, Turn = 0, Scale = 1 },
	},
	{ -- Stage 2
		{ Model = "Capital", X = -15.38, Along = 8.01, Up = -0.2, Turn = 0.739, Scale = 1.116 },
		{ Model = "OldToppled", X = -24.12, Along = 20.76, Up = 1.8, Turn = 0.589, Scale = 1.082 },
		{ Model = "Broken", X = -27.76, Along = 34.79, Up = 2.91, Turn = -0.001, Scale = 1.055 },
		{ Model = "StumpB", X = -26.97, Along = 44.99, Up = 2.94, Turn = -0.329, Scale = 1.043 },
		{ Model = "Femur", X = -24.41, Along = 60.1, Up = 4.42, Turn = -0.23, Scale = 1.073 },
		{ Model = "BrokenRed", X = -21.39, Along = 75.59, Up = 4.49, Turn = -0.042, Scale = 1.125 },
		{ Model = "Ramp", X = -19.63, Along = 91.43, Up = 4.87, Turn = 0.022, Scale = 1.134 },
		{ Model = "OldFemur", X = -12.7, Along = 111.1, Up = 4.51, Turn = -0.359, Scale = 1.122 },
		{ Model = "StumpA", X = -8.43, Along = 126.77, Up = 4.53, Turn = -0.393, Scale = 1.088 },
		{ Model = "OldStump", X = 9.42, Along = 7.28, Up = 0.81, Turn = -0.501, Scale = 1.188 },
		{ Model = "OldToppled", X = 12.4, Along = 22.4, Up = 2.48, Turn = -0.215, Scale = 1.174 },
		{ Model = "RedTop", X = 11.68, Along = 37.52, Up = 3.37, Turn = 0.297, Scale = 1.211 },
		{ Model = "Skull", X = 12.38, Along = 48.63, Up = 3.91, Turn = -0.174, Scale = 1.197 },
		{ Model = "Capital", X = 15.99, Along = 59.38, Up = 4.82, Turn = -0.623, Scale = 1.119 },
		{ Model = "Toppled", X = 23.12, Along = 73.04, Up = 5.9, Turn = -0.486, Scale = 1.109 },
		{ Model = "Femur", X = 31.99, Along = 91.43, Up = 5.82, Turn = -0.407, Scale = 1.106 },
		{ Model = "Beam", X = 26.94, Along = 109.65, Up = 4.12, Turn = 0.532, Scale = 1.149 },
		{ Model = "StumpB", X = 16.23, Along = 120.21, Up = 4.55, Turn = 0.705, Scale = 1.131 },
		{ Model = "Drums", X = 8.71, Along = 127.5, Up = 4.65, Turn = 0.561, Scale = 1.162 },
		{ Model = "Blade", X = -4.29, Along = 171.75, Up = 5.46, Turn = -0.178, Scale = 1.103 },
		{ Model = "Capital", X = -3.48, Along = 183.21, Up = 6.61, Turn = 0.445, Scale = 1.118 },
		{ Model = "OldDrums", X = -8.99, Along = 192.9, Up = 6.51, Turn = 0.315, Scale = 1.193 },
		{ Model = "Femur", X = -16.39, Along = 207.59, Up = 8.31, Turn = 0.603, Scale = 1.147 },
		{ Model = "Toppled", X = -28.24, Along = 224.86, Up = 8.87, Turn = 0.555, Scale = 1.175 },
		{ Model = "RedTop", X = -33.63, Along = 239.06, Up = 9.46, Turn = 0.006, Scale = 1.147 },
		{ Model = "Skull", X = -32.74, Along = 249.72, Up = 8.25, Turn = -0.155, Scale = 1.097 },
		{ Model = "Twin", X = -26.25, Along = 260.7, Up = 8.17, Turn = -0.678, Scale = 1.119 },
		{ Model = "BrokenRed", X = -17.57, Along = 270.22, Up = 7.44, Turn = -0.501, Scale = 1.127 },
		{ Model = "OldToppled", X = 8.79, Along = 172.88, Up = 4.97, Turn = -0.317, Scale = 1.042 },
		{ Model = "Twin", X = 16.1, Along = 187.73, Up = 5.7, Turn = -0.676, Scale = 1.118 },
		{ Model = "Slab", X = 19.17, Along = 200.16, Up = 6.49, Turn = -0.006, Scale = 1.073 },
		{ Model = "Jaw", X = 21.81, Along = 214.85, Up = 6.98, Turn = -0.182, Scale = 1.1 },
		{ Model = "Beam", X = 24.9, Along = 233.09, Up = 7.38, Turn = -0.028, Scale = 1.086 },
		{ Model = "OldDrums", X = 25.3, Along = 248.27, Up = 7.07, Turn = 0.158, Scale = 1.099 },
		{ Model = "Pillar", X = 22.67, Along = 259.08, Up = 8.13, Turn = 0.541, Scale = 1.068 },
		{ Model = "RedTop", X = 17.56, Along = 269.09, Up = 7.22, Turn = 0.518, Scale = 1.077 },
		{ Model = "Column", X = 20.21, Along = 34.75, Up = -30.15, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -18.05, Along = 192.41, Up = -26.26, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -24.22, Along = 249.02, Up = -24.77, Turn = 0, Scale = 1 },
	},
	{ -- Stage 3
		{ Model = "RedTop", X = -16.52, Along = 7.46, Up = 0.53, Turn = 0.891, Scale = 1.066 },
		{ Model = "OldStump", X = -24.54, Along = 14.02, Up = 1.36, Turn = 0.909, Scale = 1.138 },
		{ Model = "Capital", X = -32.52, Along = 21.85, Up = 3.17, Turn = 0.555, Scale = 1.125 },
		{ Model = "Toppled", X = -34.96, Along = 36.43, Up = 4.79, Turn = -0.313, Scale = 1.149 },
		{ Model = "Hip", X = -27.95, Along = 52.82, Up = 6.27, Turn = -0.75, Scale = 1.1 },
		{ Model = "StumpA", X = -20.65, Along = 64.47, Up = 6.14, Turn = -0.484, Scale = 1.084 },
		{ Model = "BrokenRed", X = -15.12, Along = 73.95, Up = 6.28, Turn = -0.54, Scale = 1.099 },
		{ Model = "Blade", X = -10.97, Along = 84.33, Up = 5.74, Turn = -0.036, Scale = 1.141 },
		{ Model = "Drums", X = -9.18, Along = 95.44, Up = 5.88, Turn = -0.089, Scale = 1.143 },
		{ Model = "RedTop", X = -7.04, Along = 106.19, Up = 5.36, Turn = 0.131, Scale = 1.115 },
		{ Model = "Blade", X = -8.68, Along = 117.11, Up = 3.91, Turn = 0.251, Scale = 1.087 },
		{ Model = "OldDrums", X = -8.21, Along = 127.68, Up = 4.65, Turn = -0.276, Scale = 1.069 },
		{ Model = "Toppled", X = 11.93, Along = 10.01, Up = 1.32, Turn = -0.792, Scale = 1.039 },
		{ Model = "StumpB", X = 21.11, Along = 20.76, Up = 1.74, Turn = -0.764, Scale = 1.098 },
		{ Model = "Beam", X = 24.94, Along = 34.06, Up = 3.59, Turn = 0.184, Scale = 1.074 },
		{ Model = "Hip", X = 22.03, Along = 51.73, Up = 3.35, Turn = 0.326, Scale = 1.017 },
		{ Model = "Slab", X = 18.92, Along = 65.2, Up = 4.1, Turn = 0.351, Scale = 1.037 },
		{ Model = "Capital", X = 16.75, Along = 76.68, Up = 5, Turn = 0.247, Scale = 1.03 },
		{ Model = "Broken", X = 15.75, Along = 88.15, Up = 4.82, Turn = 0.157, Scale = 1.083 },
		{ Model = "Slab", X = 14, Along = 99.81, Up = 5.35, Turn = 0.051, Scale = 1.061 },
		{ Model = "Hip", X = 11.14, Along = 113.84, Up = 5.09, Turn = 0.247, Scale = 1.074 },
		{ Model = "BrokenRed", X = 8.26, Along = 127.13, Up = 4.69, Turn = 0.458, Scale = 1.053 },
		{ Model = "Femur", X = -8.73, Along = 174.98, Up = 4.47, Turn = 0.302, Scale = 1.052 },
		{ Model = "OldStump", X = -15.43, Along = 188.86, Up = 6.18, Turn = 0.656, Scale = 1.094 },
		{ Model = "BrokenRed", X = -17.65, Along = 199.03, Up = 7.73, Turn = -0.074, Scale = 1.004 },
		{ Model = "Drums", X = -19.55, Along = 209.52, Up = 8.29, Turn = -0.016, Scale = 1.037 },
		{ Model = "Vertebra", X = -21.74, Along = 219.85, Up = 8.72, Turn = 0.389, Scale = 1.072 },
		{ Model = "Slab", X = -23.64, Along = 230.83, Up = 8.84, Turn = 0.117, Scale = 1.049 },
		{ Model = "Capital", X = -24.42, Along = 242.78, Up = 7.59, Turn = -0.132, Scale = 1.091 },
		{ Model = "Claw", X = -23.82, Along = 252.62, Up = 8.37, Turn = -0.211, Scale = 1.062 },
		{ Model = "OldDrums", X = -21.79, Along = 261.34, Up = 8.24, Turn = -0.513, Scale = 1.041 },
		{ Model = "BrokenRed", X = -18.85, Along = 271.19, Up = 7.91, Turn = 0.071, Scale = 0.997 },
		{ Model = "StumpB", X = 8.23, Along = 168.36, Up = 4.29, Turn = -0.577, Scale = 1.077 },
		{ Model = "Toppled", X = 9.24, Along = 183.21, Up = 6.29, Turn = -0.08, Scale = 1.161 },
		{ Model = "Twin", X = 10.95, Along = 200.64, Up = 8.29, Turn = -0.166, Scale = 1.088 },
		{ Model = "Blade", X = 15.15, Along = 212.91, Up = 9.49, Turn = -0.594, Scale = 1.059 },
		{ Model = "Drums", X = 21.21, Along = 222.44, Up = 9.71, Turn = -0.822, Scale = 1.156 },
		{ Model = "Slab", X = 28.05, Along = 232.12, Up = 9.38, Turn = -0.381, Scale = 1.081 },
		{ Model = "Beam", X = 35.4, Along = 246.49, Up = 8.83, Turn = -0.232, Scale = 1.108 },
		{ Model = "Pillar", X = 33.81, Along = 262.31, Up = 7.57, Turn = 0.574, Scale = 1.06 },
		{ Model = "OldDrums", X = 25.19, Along = 269.9, Up = 6.9, Turn = 0.893, Scale = 1.128 },
		{ Model = "Column", X = -28.98, Along = 32.4, Up = -28.66, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 17.85, Along = 194.67, Up = -25.38, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 27.73, Along = 245.21, Up = -24.81, Turn = 0, Scale = 1 },
	},
	{ -- Stage 4
		{ Model = "BrokenRed", X = -13.67, Along = 7.65, Up = 0.13, Turn = 0.145, Scale = 1.025 },
		{ Model = "StumpB", X = -14.35, Along = 17.85, Up = 0.9, Turn = 0.264, Scale = 0.958 },
		{ Model = "Toppled", X = -17.13, Along = 31.51, Up = 2.9, Turn = 0.027, Scale = 1.005 },
		{ Model = "Blade", X = -18.51, Along = 46.26, Up = 4.03, Turn = 0.091, Scale = 0.977 },
		{ Model = "Beam", X = -22.29, Along = 61.38, Up = 4.84, Turn = 0.402, Scale = 1.022 },
		{ Model = "BrokenRed", X = -26.43, Along = 76.31, Up = 5.33, Turn = -0.052, Scale = 1.013 },
		{ Model = "Hip", X = -28.71, Along = 89.79, Up = 4.62, Turn = 0.235, Scale = 1.017 },
		{ Model = "OldToppled", X = -22.72, Along = 106.19, Up = 4.63, Turn = -0.422, Scale = 1.008 },
		{ Model = "Slab", X = -14.04, Along = 118.39, Up = 4.18, Turn = -0.546, Scale = 0.977 },
		{ Model = "OldDrums", X = -8.01, Along = 127.68, Up = 3.25, Turn = -0.732, Scale = 0.989 },
		{ Model = "BrokenRed", X = 7.46, Along = 7.65, Up = 0.66, Turn = 0.09, Scale = 1.093 },
		{ Model = "Drums", X = 4.13, Along = 18.03, Up = 2.1, Turn = 0.136, Scale = 1.099 },
		{ Model = "StumpB", X = 8.28, Along = 27.32, Up = 4.1, Turn = -0.343, Scale = 1.089 },
		{ Model = "Twin", X = 13.88, Along = 38.43, Up = 5.06, Turn = -0.619, Scale = 1.114 },
		{ Model = "Claw", X = 21.28, Along = 46.99, Up = 6.16, Turn = -0.498, Scale = 1.124 },
		{ Model = "Ramp", X = 29.76, Along = 57.74, Up = 6.98, Turn = -0.463, Scale = 1.055 },
		{ Model = "OldToppled", X = 30.47, Along = 75.59, Up = 8.23, Turn = 0.498, Scale = 1.025 },
		{ Model = "Femur", X = 18.01, Along = 91.25, Up = 6.91, Turn = 0.815, Scale = 1.115 },
		{ Model = "Twin", X = 5.51, Along = 104, Up = 6.49, Turn = 0.509, Scale = 1.051 },
		{ Model = "Capital", X = 3.02, Along = 116.75, Up = 5.65, Turn = -0.789, Scale = 1.119 },
		{ Model = "OldDrums", X = 7.53, Along = 126.77, Up = 4.61, Turn = 0.147, Scale = 1.059 },
		{ Model = "Capital", X = -6.16, Along = 171.43, Up = 5.05, Turn = -0.277, Scale = 1.11 },
		{ Model = "Toppled", X = -7.49, Along = 185.95, Up = 6.6, Turn = 0.584, Scale = 1.092 },
		{ Model = "StumpB", X = -17.02, Along = 196.61, Up = 8.6, Turn = 0.819, Scale = 1.062 },
		{ Model = "OldDrums", X = -23.76, Along = 203.71, Up = 9.65, Turn = 0.844, Scale = 1.02 },
		{ Model = "Spine", X = -32.76, Along = 215.66, Up = 10.27, Turn = 0.402, Scale = 1.03 },
		{ Model = "BrokenRed", X = -30.95, Along = 229.54, Up = 10.76, Turn = -0.824, Scale = 1.021 },
		{ Model = "Drums", X = -23.91, Along = 237.93, Up = 10.38, Turn = -0.754, Scale = 1.11 },
		{ Model = "Pillar", X = -15.78, Along = 246.65, Up = 10.45, Turn = -0.52, Scale = 1.115 },
		{ Model = "Vertebra", X = -9.9, Along = 256.5, Up = 8.9, Turn = -0.786, Scale = 1.038 },
		{ Model = "Slab", X = -11.79, Along = 267.8, Up = 7.74, Turn = 0.79, Scale = 1.121 },
		{ Model = "Broken", X = 8.9, Along = 168.84, Up = 4.76, Turn = -0.43, Scale = 1.019 },
		{ Model = "OldToppled", X = 19.14, Along = 180.14, Up = 5.1, Turn = -0.614, Scale = 1.057 },
		{ Model = "OldStump", X = 26.83, Along = 192.73, Up = 6.29, Turn = -0.146, Scale = 1.046 },
		{ Model = "Spine", X = 25, Along = 208.07, Up = 8.29, Turn = 0.07, Scale = 1.004 },
		{ Model = "OldDrums", X = 22.17, Along = 223.08, Up = 8.6, Turn = 0.447, Scale = 0.992 },
		{ Model = "StumpA", X = 20.6, Along = 233.58, Up = 8.33, Turn = 0.216, Scale = 0.988 },
		{ Model = "Toppled", X = 20.06, Along = 248.43, Up = 8.09, Turn = -0.036, Scale = 1.025 },
		{ Model = "Ramp", X = 19.37, Along = 267.15, Up = 7.67, Turn = 0.163, Scale = 0.967 },
		{ Model = "Column", X = 13.94, Along = 104.99, Up = -27.05, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -19.9, Along = 188.88, Up = -26.65, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -18.24, Along = 257.59, Up = -24.37, Turn = 0, Scale = 1 },
	},
	{ -- Stage 5
		{ Model = "Beam", X = -17.36, Along = 10.2, Up = 1.96, Turn = 0.84, Scale = 1.04 },
		{ Model = "BrokenRed", X = -28.94, Along = 20.4, Up = 2.88, Turn = 0.326, Scale = 1.059 },
		{ Model = "Claw", X = -31.62, Along = 29.5, Up = 4.88, Turn = 0.121, Scale = 1.062 },
		{ Model = "Capital", X = -27.31, Along = 38.25, Up = 5.67, Turn = -0.482, Scale = 0.99 },
		{ Model = "StumpA", X = -20.22, Along = 46.99, Up = 6.84, Turn = -1.019, Scale = 0.995 },
		{ Model = "Pillar", X = -12.84, Along = 56.28, Up = 8.12, Turn = -0.418, Scale = 1.078 },
		{ Model = "Drums", X = -8.71, Along = 67.21, Up = 7.98, Turn = -0.345, Scale = 1.037 },
		{ Model = "StumpB", X = -11.29, Along = 77.22, Up = 8.33, Turn = 0.798, Scale = 1.034 },
		{ Model = "Slab", X = -17.56, Along = 85.97, Up = 7.57, Turn = 1.062, Scale = 1.015 },
		{ Model = "OldStump", X = -24.56, Along = 94.53, Up = 7.9, Turn = 0.41, Scale = 1.01 },
		{ Model = "Ramp", X = -26.44, Along = 108.92, Up = 5.48, Turn = -0.156, Scale = 1.015 },
		{ Model = "Skull", X = -17.44, Along = 119.12, Up = 4.69, Turn = -0.777, Scale = 1.037 },
		{ Model = "Slab", X = -8.97, Along = 126.77, Up = 3.6, Turn = -0.917, Scale = 1.076 },
		{ Model = "BrokenRed", X = 8.42, Along = 7.46, Up = 1.02, Turn = -0.184, Scale = 0.968 },
		{ Model = "Broken", X = 12.39, Along = 17.85, Up = 1.5, Turn = -0.413, Scale = 1.01 },
		{ Model = "Slab", X = 17.32, Along = 28.41, Up = 3.38, Turn = -0.271, Scale = 0.956 },
		{ Model = "OldDrums", X = 17.39, Along = 39.52, Up = 4.71, Turn = -0.039, Scale = 1.01 },
		{ Model = "Jaw", X = 18.92, Along = 53.36, Up = 5.64, Turn = -0.246, Scale = 1.016 },
		{ Model = "Slab", X = 21.35, Along = 67.03, Up = 5.19, Turn = -0.185, Scale = 0.998 },
		{ Model = "Broken", X = 23.31, Along = 78.5, Up = 6.1, Turn = -0.39, Scale = 0.993 },
		{ Model = "StumpA", X = 24.53, Along = 89.61, Up = 5.17, Turn = -0.162, Scale = 0.942 },
		{ Model = "Blade", X = 22.19, Along = 100.36, Up = 5.95, Turn = 0.549, Scale = 0.98 },
		{ Model = "Beam", X = 15.81, Along = 113.84, Up = 4.98, Turn = 0.637, Scale = 0.957 },
		{ Model = "BrokenRed", X = 8.41, Along = 126.59, Up = 3.28, Turn = 0.712, Scale = 0.95 },
		{ Model = "Capital", X = -7.68, Along = 170.13, Up = 4.33, Turn = 0.119, Scale = 0.987 },
		{ Model = "OldToppled", X = -11.62, Along = 184.02, Up = 5.87, Turn = 0.499, Scale = 0.97 },
		{ Model = "Spine", X = -16.29, Along = 201.94, Up = 7.87, Turn = 0.063, Scale = 0.961 },
		{ Model = "OldDrums", X = -20.03, Along = 216.3, Up = 8.96, Turn = 0.194, Scale = 1.002 },
		{ Model = "StumpA", X = -23.2, Along = 226.31, Up = 9.34, Turn = 0.369, Scale = 0.928 },
		{ Model = "Blade", X = -25.88, Along = 236.97, Up = 9.54, Turn = 0.278, Scale = 1.016 },
		{ Model = "BrokenRed", X = -26.95, Along = 247.78, Up = 9.68, Turn = -0.24, Scale = 0.924 },
		{ Model = "Broken", X = -25.14, Along = 258.27, Up = 7.42, Turn = -0.141, Scale = 0.932 },
		{ Model = "Slab", X = -19.64, Along = 268.12, Up = 6.74, Turn = -0.253, Scale = 0.947 },
		{ Model = "Broken", X = 9.17, Along = 168.68, Up = 5.52, Turn = -0.631, Scale = 1.073 },
		{ Model = "Ramp", X = 22.45, Along = 176.91, Up = 6.35, Turn = -1.02, Scale = 0.996 },
		{ Model = "OldFemur", X = 30.8, Along = 191.44, Up = 8.4, Turn = 0.412, Scale = 1.06 },
		{ Model = "Drums", X = 20.72, Along = 203.07, Up = 10.4, Turn = 0.532, Scale = 1.048 },
		{ Model = "RedTop", X = 13.49, Along = 211.14, Up = 11.51, Turn = 0.627, Scale = 1.032 },
		{ Model = "Spine", X = 10.14, Along = 225.02, Up = 11.71, Turn = -0.246, Scale = 1.005 },
		{ Model = "Slab", X = 19.04, Along = 237.61, Up = 11.93, Turn = -0.45, Scale = 0.989 },
		{ Model = "Broken", X = 27.09, Along = 246.01, Up = 11.35, Turn = -0.951, Scale = 1.044 },
		{ Model = "StumpB", X = 32.57, Along = 255.05, Up = 9.8, Turn = -0.226, Scale = 0.992 },
		{ Model = "Toppled", X = 25.49, Along = 267.31, Up = 7.7, Turn = 0.782, Scale = 1.066 },
		{ Model = "Column", X = -20.74, Along = 23.11, Up = -30.16, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -17.59, Along = 66.1, Up = -25.26, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -20.4, Along = 108.19, Up = -27.38, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 18.34, Along = 220.09, Up = -21.68, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 23.37, Along = 259.34, Up = -23.78, Turn = 0, Scale = 1 },
	},
	{ -- Stage 6
		{ Model = "OldToppled", X = -15.44, Along = 10.38, Up = 1.1, Turn = 0.405, Scale = 0.902 },
		{ Model = "OldStump", X = -22.65, Along = 21.67, Up = 3.06, Turn = 0.363, Scale = 0.909 },
		{ Model = "BrokenRed", X = -26.32, Along = 31.33, Up = 3.46, Turn = -0.256, Scale = 0.968 },
		{ Model = "Femur", X = -26.44, Along = 46.44, Up = 4.7, Turn = -0.15, Scale = 0.93 },
		{ Model = "OldStump", X = -23.97, Along = 60.83, Up = 6.7, Turn = 0.036, Scale = 0.957 },
		{ Model = "OldDrums", X = -21.46, Along = 70.49, Up = 6.65, Turn = -0.313, Scale = 0.928 },
		{ Model = "Jaw", X = -18.16, Along = 83.24, Up = 6.92, Turn = -0.083, Scale = 0.932 },
		{ Model = "OldStump", X = -14.91, Along = 96.53, Up = 6.82, Turn = -0.236, Scale = 0.945 },
		{ Model = "Beam", X = -9.56, Along = 110.19, Up = 5.64, Turn = -0.241, Scale = 0.981 },
		{ Model = "Pillar", X = -8.05, Along = 125.86, Up = 4.37, Turn = 0.046, Scale = 0.961 },
		{ Model = "OldToppled", X = 6.13, Along = 11.11, Up = 1.87, Turn = 0.269, Scale = 0.968 },
		{ Model = "BrokenRed", X = 9.2, Along = 24.04, Up = 3.87, Turn = -0.629, Scale = 1.002 },
		{ Model = "Vertebra", X = 15.57, Along = 32.42, Up = 5.51, Turn = -0.447, Scale = 0.981 },
		{ Model = "OldStump", X = 21.91, Along = 40.43, Up = 6.19, Turn = -0.517, Scale = 1.019 },
		{ Model = "StumpA", X = 28.75, Along = 48.81, Up = 7.75, Turn = -0.616, Scale = 1.019 },
		{ Model = "Slab", X = 33.86, Along = 59.38, Up = 9.39, Turn = 0.149, Scale = 1.03 },
		{ Model = "Jaw", X = 30.35, Along = 73.76, Up = 8.84, Turn = 0.457, Scale = 1.032 },
		{ Model = "Toppled", X = 20.81, Along = 85.79, Up = 8.27, Turn = 0.63, Scale = 0.986 },
		{ Model = "Slab", X = 11.17, Along = 97.44, Up = 7.56, Turn = 0.929, Scale = 0.994 },
		{ Model = "StumpA", X = 5.31, Along = 107.46, Up = 6.19, Turn = -0.097, Scale = 1.023 },
		{ Model = "StumpB", X = 7.11, Along = 117.84, Up = 5.04, Turn = -0.551, Scale = 0.971 },
		{ Model = "Skull", X = 8.13, Along = 127.68, Up = 4.23, Turn = 0.663, Scale = 0.972 },
		{ Model = "OldStump", X = -7, Along = 169.81, Up = 5.43, Turn = 0.255, Scale = 0.976 },
		{ Model = "OldToppled", X = -7.39, Along = 183.05, Up = 7.43, Turn = 0.588, Scale = 1.032 },
		{ Model = "StumpB", X = -16.2, Along = 194.19, Up = 9.43, Turn = 0.608, Scale = 0.997 },
		{ Model = "Jaw", X = -24.7, Along = 205.16, Up = 11.43, Turn = 0.623, Scale = 1.024 },
		{ Model = "Toppled", X = -32.24, Along = 219.69, Up = 12.96, Turn = 0.024, Scale = 1.04 },
		{ Model = "Beam", X = -24.97, Along = 236.97, Up = 13.11, Turn = -0.557, Scale = 1.014 },
		{ Model = "Twin", X = -14.63, Along = 251.01, Up = 10.59, Turn = -0.782, Scale = 1.005 },
		{ Model = "Jaw", X = -12.03, Along = 264.09, Up = 8.74, Turn = 0.719, Scale = 1.028 },
		{ Model = "OldFemur", X = 9.7, Along = 173.52, Up = 5.33, Turn = -0.461, Scale = 0.932 },
		{ Model = "Beam", X = 18.87, Along = 190.64, Up = 7.16, Turn = -0.414, Scale = 0.953 },
		{ Model = "OldToppled", X = 20.9, Along = 208.55, Up = 9.16, Turn = -0.254, Scale = 0.936 },
		{ Model = "Jaw", X = 24.12, Along = 225.83, Up = 10.47, Turn = -0.247, Scale = 0.957 },
		{ Model = "BrokenRed", X = 25.85, Along = 238.74, Up = 10.12, Turn = -0.292, Scale = 0.938 },
		{ Model = "Drums", X = 26.1, Along = 249.56, Up = 8.95, Turn = 0.162, Scale = 0.91 },
		{ Model = "OldStump", X = 24.5, Along = 260.05, Up = 8.81, Turn = 0.535, Scale = 0.959 },
		{ Model = "Slab", X = 21.01, Along = 270.7, Up = 7.03, Turn = 0.585, Scale = 0.926 },
		{ Model = "Column", X = 20.62, Along = 25.8, Up = -28.21, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 22.98, Along = 65.89, Up = -24.74, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -20.2, Along = 186.91, Up = -25.97, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -25.15, Along = 218.7, Up = -20.9, Turn = 0, Scale = 1 },
	},
	{ -- Stage 7
		{ Model = "Ramp", X = -11.71, Along = 11.47, Up = 2, Turn = -0.373, Scale = 0.979 },
		{ Model = "Toppled", X = -12.94, Along = 28.96, Up = 5.79, Turn = 0.301, Scale = 0.923 },
		{ Model = "Capital", X = -20.52, Along = 40.8, Up = 7.79, Turn = 0.483, Scale = 0.936 },
		{ Model = "BrokenRed", X = -27.62, Along = 48.99, Up = 8.99, Turn = 1.015, Scale = 0.946 },
		{ Model = "Claw", X = -32.98, Along = 56.46, Up = 9.05, Turn = 0.117, Scale = 0.921 },
		{ Model = "Capital", X = -35.76, Along = 65.93, Up = 9.68, Turn = -0.009, Scale = 1.012 },
		{ Model = "StumpB", X = -32.61, Along = 75.95, Up = 10.89, Turn = -0.262, Scale = 0.921 },
		{ Model = "StumpA", X = -26.3, Along = 84.33, Up = 10.64, Turn = -0.37, Scale = 1.007 },
		{ Model = "Skull", X = -19.23, Along = 92.52, Up = 10.01, Turn = -0.4, Scale = 0.923 },
		{ Model = "BrokenRed", X = -11.63, Along = 99.63, Up = 9.23, Turn = -0.728, Scale = 0.959 },
		{ Model = "OldDrums", X = -5.32, Along = 108.01, Up = 6.13, Turn = -0.425, Scale = 0.963 },
		{ Model = "Skull", X = -5.8, Along = 118.03, Up = 5.49, Turn = 0.804, Scale = 0.921 },
		{ Model = "OldStump", X = -7.75, Along = 128.04, Up = 4.36, Turn = -0.535, Scale = 0.996 },
		{ Model = "Toppled", X = 8.99, Along = 10.93, Up = 1.04, Turn = -0.218, Scale = 0.946 },
		{ Model = "Broken", X = 13.89, Along = 24.59, Up = 3.04, Turn = -0.33, Scale = 0.896 },
		{ Model = "BrokenRed", X = 15.62, Along = 35.51, Up = 4.89, Turn = -0.192, Scale = 0.921 },
		{ Model = "Beam", X = 17.81, Along = 50.45, Up = 5.96, Turn = -0.122, Scale = 0.931 },
		{ Model = "Claw", X = 20.96, Along = 63.75, Up = 7.4, Turn = -0.231, Scale = 0.946 },
		{ Model = "OldToppled", X = 23.78, Along = 76.31, Up = 7.89, Turn = -0.222, Scale = 0.885 },
		{ Model = "OldStump", X = 25.41, Along = 89.97, Up = 6.2, Turn = 0.056, Scale = 0.891 },
		{ Model = "Capital", X = 22.78, Along = 100.36, Up = 7.09, Turn = 0.38, Scale = 0.883 },
		{ Model = "Femur", X = 15.53, Along = 114.2, Up = 5.66, Turn = 0.733, Scale = 0.933 },
		{ Model = "Slab", X = 7.81, Along = 127.68, Up = 3.57, Turn = 0.301, Scale = 0.882 },
		{ Model = "Blade", X = -8.49, Along = 168.68, Up = 4.12, Turn = 0.75, Scale = 0.908 },
		{ Model = "OldToppled", X = -18.35, Along = 178.53, Up = 5.37, Turn = 0.607, Scale = 0.868 },
		{ Model = "Broken", X = -26.9, Along = 189.67, Up = 7.23, Turn = 0.939, Scale = 0.934 },
		{ Model = "OldStump", X = -27.31, Along = 200.16, Up = 9.23, Turn = -0.288, Scale = 0.88 },
		{ Model = "OldDrums", X = -25.33, Along = 209.85, Up = 10.98, Turn = -0.65, Scale = 0.867 },
		{ Model = "Femur", X = -21.21, Along = 223.57, Up = 10.48, Turn = -0.426, Scale = 0.874 },
		{ Model = "BrokenRed", X = -17.62, Along = 237.45, Up = 9.83, Turn = 0.029, Scale = 0.933 },
		{ Model = "RedTop", X = -16.57, Along = 247.94, Up = 9.83, Turn = -0.257, Scale = 0.909 },
		{ Model = "Vertebra", X = -16.28, Along = 258.27, Up = 8.49, Turn = -0.439, Scale = 0.937 },
		{ Model = "BrokenRed", X = -16.68, Along = 268.61, Up = 8.3, Turn = -0.145, Scale = 0.872 },
		{ Model = "Twin", X = 5.89, Along = 172.07, Up = 5.06, Turn = 0.257, Scale = 0.985 },
		{ Model = "StumpA", X = 7.18, Along = 184.82, Up = 8.09, Turn = -0.84, Scale = 0.969 },
		{ Model = "Blade", X = 14.76, Along = 193.22, Up = 9.67, Turn = -0.279, Scale = 0.979 },
		{ Model = "OldToppled", X = 24, Along = 204.2, Up = 11.67, Turn = -0.893, Scale = 0.928 },
		{ Model = "Toppled", X = 32.3, Along = 219.05, Up = 13.67, Turn = -0.195, Scale = 0.929 },
		{ Model = "BrokenRed", X = 27.94, Along = 231.64, Up = 14.44, Turn = 0.691, Scale = 0.996 },
		{ Model = "OldDrums", X = 20.99, Along = 239.87, Up = 12.37, Turn = 1.124, Scale = 0.985 },
		{ Model = "Vertebra", X = 14.33, Along = 248.1, Up = 11.15, Turn = 0.855, Scale = 1.007 },
		{ Model = "BrokenRed", X = 10.51, Along = 258.11, Up = 10.77, Turn = 0.278, Scale = 0.972 },
		{ Model = "RedTop", X = 15.34, Along = 267.8, Up = 9.13, Turn = -0.791, Scale = 0.985 },
		{ Model = "Column", X = -18.47, Along = 104.42, Up = -24.94, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 18.95, Along = 258.11, Up = -23.05, Turn = 0, Scale = 1 },
	},
	{ -- Stage 8
		{ Model = "OldStump", X = -14.11, Along = 7.1, Up = 1.2, Turn = 0.747, Scale = 0.909 },
		{ Model = "RedTop", X = -19.69, Along = 16.02, Up = 2.96, Turn = 0.272, Scale = 0.865 },
		{ Model = "Claw", X = -24.61, Along = 24.22, Up = 2.37, Turn = 0.496, Scale = 0.907 },
		{ Model = "Slab", X = -26.86, Along = 34.24, Up = 4.37, Turn = 0.425, Scale = 0.902 },
		{ Model = "OldStump", X = -26.57, Along = 45.53, Up = 6.37, Turn = -0.162, Scale = 0.905 },
		{ Model = "Hand", X = -25.11, Along = 55.73, Up = 6.84, Turn = -0.225, Scale = 0.84 },
		{ Model = "Slab", X = -22.8, Along = 66.3, Up = 7.7, Turn = -0.157, Scale = 0.846 },
		{ Model = "StumpB", X = -20.32, Along = 76.68, Up = 7.93, Turn = -0.182, Scale = 0.857 },
		{ Model = "Capital", X = -18.28, Along = 87.06, Up = 6.85, Turn = 0.154, Scale = 0.866 },
		{ Model = "Slab", X = -15.18, Along = 98.54, Up = 7.21, Turn = -0.767, Scale = 0.917 },
		{ Model = "OldFemur", X = -9.78, Along = 113.47, Up = 6, Turn = -0.168, Scale = 0.869 },
		{ Model = "OldDrums", X = -7.74, Along = 127.86, Up = 4.3, Turn = -0.053, Scale = 0.865 },
		{ Model = "OldFemur", X = 8.81, Along = 12.2, Up = 2, Turn = -0.076, Scale = 0.944 },
		{ Model = "Toppled", X = 11.67, Along = 30.23, Up = 4, Turn = -0.238, Scale = 0.904 },
		{ Model = "Ramp", X = 19.73, Along = 45.9, Up = 6, Turn = -0.589, Scale = 0.907 },
		{ Model = "Jaw", X = 29.32, Along = 60.29, Up = 9.66, Turn = -0.463, Scale = 0.897 },
		{ Model = "OldDrums", X = 31.48, Along = 71.4, Up = 11.66, Turn = -0.2, Scale = 0.973 },
		{ Model = "Slab", X = 27.7, Along = 81.78, Up = 11.85, Turn = 0.767, Scale = 0.943 },
		{ Model = "StumpB", X = 21.52, Along = 90.7, Up = 9.5, Turn = 0.953, Scale = 0.966 },
		{ Model = "Jaw", X = 12.28, Along = 100.36, Up = 7.97, Turn = 0.882, Scale = 0.959 },
		{ Model = "OldToppled", X = 3.5, Along = 114.56, Up = 7.08, Turn = 0.009, Scale = 0.953 },
		{ Model = "BrokenRed", X = 7.44, Along = 127.86, Up = 3.68, Turn = -0.036, Scale = 0.953 },
		{ Model = "Skull", X = -4.98, Along = 170.94, Up = 4.65, Turn = 0.047, Scale = 0.931 },
		{ Model = "OldStump", X = -2.38, Along = 181.11, Up = 6.46, Turn = 0.141, Scale = 0.934 },
		{ Model = "OldToppled", X = -11.86, Along = 191.6, Up = 8.46, Turn = 0.61, Scale = 0.919 },
		{ Model = "Broken", X = -21.85, Along = 202.26, Up = 10.46, Turn = 0.568, Scale = 0.941 },
		{ Model = "Pillar", X = -29.72, Along = 211.46, Up = 12.46, Turn = 0.369, Scale = 0.98 },
		{ Model = "Slab", X = -31.47, Along = 223.73, Up = 14.46, Turn = -0.508, Scale = 0.952 },
		{ Model = "Beam", X = -22.33, Along = 236, Up = 13.71, Turn = -0.959, Scale = 0.926 },
		{ Model = "Spine", X = -9.52, Along = 250.85, Up = 12.24, Turn = -0.551, Scale = 0.983 },
		{ Model = "Toppled", X = -12.14, Along = 267.31, Up = 9.21, Turn = 0.78, Scale = 0.918 },
		{ Model = "StumpA", X = 8.79, Along = 168.52, Up = 4.88, Turn = -0.366, Scale = 0.922 },
		{ Model = "OldDrums", X = 16.7, Along = 175.78, Up = 5.26, Turn = -0.525, Scale = 0.84 },
		{ Model = "Pillar", X = 24.28, Along = 183.69, Up = 7.26, Turn = -0.593, Scale = 0.852 },
		{ Model = "StumpB", X = 29.93, Along = 192.9, Up = 9.26, Turn = -0.253, Scale = 0.874 },
		{ Model = "Ramp", X = 27.8, Along = 206.78, Up = 11.08, Turn = 0.387, Scale = 0.902 },
		{ Model = "OldToppled", X = 22.43, Along = 223.89, Up = 10.64, Turn = 0.193, Scale = 0.842 },
		{ Model = "Slab", X = 18.82, Along = 237.77, Up = 11.16, Turn = 0.025, Scale = 0.88 },
		{ Model = "OldStump", X = 17.99, Along = 248.75, Up = 10.94, Turn = -0.4, Scale = 0.871 },
		{ Model = "Blade", X = 17.23, Along = 259.24, Up = 8.29, Turn = 0.306, Scale = 0.84 },
		{ Model = "OldDrums", X = 16.65, Along = 269.9, Up = 6.79, Turn = 0.12, Scale = 0.917 },
		{ Model = "Column", X = -22.83, Along = 221.28, Up = -19.86, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -15.06, Along = 260.61, Up = -21.68, Turn = 0, Scale = 1 },
	},
	{ -- Stage 9
		{ Model = "Twin", X = -12.58, Along = 9.1, Up = 1.44, Turn = -0.37, Scale = 0.928 },
		{ Model = "OldDrums", X = -8.46, Along = 20.76, Up = 4.56, Turn = 0.06, Scale = 0.918 },
		{ Model = "Claw", X = -10.52, Along = 29.87, Up = 6.49, Turn = 0.465, Scale = 0.898 },
		{ Model = "OldToppled", X = -16.4, Along = 41.71, Up = 8.49, Turn = 0.492, Scale = 0.933 },
		{ Model = "Broken", X = -25, Along = 53.73, Up = 10.49, Turn = 0.143, Scale = 0.936 },
		{ Model = "Blade", X = -29.67, Along = 64.29, Up = 12.49, Turn = -0.141, Scale = 0.939 },
		{ Model = "Twin", X = -27.93, Along = 76.86, Up = 12.67, Turn = -0.631, Scale = 0.94 },
		{ Model = "BrokenRed", X = -21.31, Along = 87.43, Up = 12.04, Turn = -0.529, Scale = 0.865 },
		{ Model = "RedTop", X = -14.58, Along = 95.8, Up = 9.75, Turn = -0.521, Scale = 0.924 },
		{ Model = "OldFemur", X = -5.42, Along = 107.28, Up = 7.9, Turn = -0.401, Scale = 0.866 },
		{ Model = "Ramp", X = -7.35, Along = 124.58, Up = 4.14, Turn = -0.024, Scale = 0.906 },
		{ Model = "Slab", X = 9.52, Along = 7.65, Up = 0.22, Turn = -0.921, Scale = 0.896 },
		{ Model = "OldToppled", X = 18.96, Along = 18.76, Up = 2.06, Turn = -0.664, Scale = 0.852 },
		{ Model = "OldDrums", X = 26.16, Along = 30.23, Up = 3.69, Turn = 0.091, Scale = 0.862 },
		{ Model = "Slab", X = 26.37, Along = 41.16, Up = 5.69, Turn = 0.222, Scale = 0.834 },
		{ Model = "Jaw", X = 25.41, Along = 55.19, Up = 7.16, Turn = 0.256, Scale = 0.893 },
		{ Model = "OldDrums", X = 23.58, Along = 68.85, Up = 8.11, Turn = 0.187, Scale = 0.878 },
		{ Model = "Slab", X = 22, Along = 79.77, Up = 9.3, Turn = -0.168, Scale = 0.885 },
		{ Model = "Claw", X = 20.89, Along = 89.79, Up = 8.34, Turn = -0.262, Scale = 0.827 },
		{ Model = "Broken", X = 17.99, Along = 99.08, Up = 7.84, Turn = 0.607, Scale = 0.859 },
		{ Model = "Beam", X = 12.17, Along = 112.74, Up = 5.2, Turn = 0.336, Scale = 0.889 },
		{ Model = "BrokenRed", X = 8.25, Along = 126.77, Up = 3.54, Turn = -0.146, Scale = 0.817 },
		{ Model = "OldToppled", X = -10.06, Along = 171.1, Up = 5.04, Turn = 0.885, Scale = 0.838 },
		{ Model = "Ramp", X = -21.18, Along = 184.02, Up = 7.04, Turn = 0.793, Scale = 0.833 },
		{ Model = "OldStump", X = -26.51, Along = 196.29, Up = 9.38, Turn = 0.471, Scale = 0.893 },
		{ Model = "Claw", X = -25.87, Along = 205.49, Up = 11.33, Turn = 0.391, Scale = 0.816 },
		{ Model = "StumpB", X = -24.45, Along = 214.2, Up = 12.43, Turn = 0.081, Scale = 0.852 },
		{ Model = "Slab", X = -22.18, Along = 224.7, Up = 12.42, Turn = 0.254, Scale = 0.887 },
		{ Model = "OldStump", X = -19.96, Along = 235.35, Up = 11.53, Turn = -0.139, Scale = 0.845 },
		{ Model = "OldToppled", X = -18.45, Along = 248.75, Up = 10.51, Turn = -0.137, Scale = 0.853 },
		{ Model = "OldFemur", X = -16.7, Along = 266.18, Up = 7.88, Turn = 0.164, Scale = 0.832 },
		{ Model = "Claw", X = 6.69, Along = 168.52, Up = 5.57, Turn = -0.545, Scale = 0.92 },
		{ Model = "OldToppled", X = 3.52, Along = 179.82, Up = 7.57, Turn = -0.26, Scale = 0.895 },
		{ Model = "Toppled", X = 13.28, Along = 193.22, Up = 9.57, Turn = -0.476, Scale = 0.891 },
		{ Model = "Pillar", X = 23.15, Along = 204.03, Up = 11.57, Turn = -1.191, Scale = 0.936 },
		{ Model = "OldDrums", X = 30.56, Along = 212.43, Up = 13.57, Turn = -0.719, Scale = 0.93 },
		{ Model = "Drums", X = 33.89, Along = 222.44, Up = 15.57, Turn = 0.494, Scale = 0.92 },
		{ Model = "Ramp", X = 26.98, Along = 235.19, Up = 15.97, Turn = 0.725, Scale = 0.882 },
		{ Model = "Capital", X = 16.64, Along = 245.84, Up = 14.68, Turn = 0.409, Scale = 0.915 },
		{ Model = "OldFemur", X = 8.72, Along = 259.4, Up = 10.58, Turn = 0.393, Scale = 0.927 },
		{ Model = "StumpA", X = 14.39, Along = 269.9, Up = 8.24, Turn = -1.007, Scale = 0.883 },
		{ Model = "Column", X = -16.21, Along = 25.88, Up = -29.24, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -17.84, Along = 103.23, Up = -26.14, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 24.66, Along = 217.92, Up = -18.36, Turn = 0, Scale = 1 },
		{ Model = "Column", X = 17.52, Along = 256.43, Up = -22.23, Turn = 0, Scale = 1 },
	},
	{ -- Stage 10
		{ Model = "OldStump", X = -13.27, Along = 6.92, Up = -0.25, Turn = 0.328, Scale = 0.794 },
		{ Model = "Slab", X = -14.14, Along = 17.66, Up = 1.75, Turn = 0.331, Scale = 0.819 },
		{ Model = "Broken", X = -16.63, Along = 28.59, Up = 3.75, Turn = 0.171, Scale = 0.839 },
		{ Model = "OldDrums", X = -16.85, Along = 39.16, Up = 5.75, Turn = -0.222, Scale = 0.801 },
		{ Model = "Vertebra", X = -18.08, Along = 49.17, Up = 6.73, Turn = 0.273, Scale = 0.838 },
		{ Model = "StumpB", X = -19.94, Along = 58.83, Up = 8.22, Turn = 0.331, Scale = 0.838 },
		{ Model = "Slab", X = -22.2, Along = 69.21, Up = 7.94, Turn = 0.427, Scale = 0.849 },
		{ Model = "Hip", X = -24.55, Along = 82.33, Up = 9.69, Turn = -0.415, Scale = 0.841 },
		{ Model = "OldDrums", X = -25.26, Along = 94.35, Up = 8.87, Turn = 0.156, Scale = 0.847 },
		{ Model = "BrokenRed", X = -21.25, Along = 103.82, Up = 6.9, Turn = -0.584, Scale = 0.787 },
		{ Model = "Hand", X = -16.66, Along = 112.74, Up = 5.99, Turn = -0.748, Scale = 0.821 },
		{ Model = "OldToppled", X = -9.59, Along = 124.04, Up = 4.04, Turn = -0.553, Scale = 0.839 },
		{ Model = "StumpA", X = 7.61, Along = 7.46, Up = 1.53, Turn = -0.343, Scale = 0.859 },
		{ Model = "Broken", X = 5.08, Along = 18.21, Up = 3.53, Turn = -0.349, Scale = 0.876 },
		{ Model = "OldDrums", X = 9.55, Along = 27.86, Up = 5.53, Turn = 0.132, Scale = 0.918 },
		{ Model = "Blade", X = 14.04, Along = 37.7, Up = 7.53, Turn = -0.817, Scale = 0.894 },
		{ Model = "StumpB", X = 20.52, Along = 45.9, Up = 9.53, Turn = -1.179, Scale = 0.892 },
		{ Model = "Drums", X = 26.94, Along = 53.91, Up = 11.53, Turn = -0.221, Scale = 0.88 },
		{ Model = "Hand", X = 31.61, Along = 63.2, Up = 13.53, Turn = -0.477, Scale = 0.898 },
		{ Model = "Slab", X = 30.75, Along = 74.13, Up = 12.63, Turn = -0.072, Scale = 0.904 },
		{ Model = "OldDrums", X = 25, Along = 83.42, Up = 11.84, Turn = 1.214, Scale = 0.849 },
		{ Model = "BrokenRed", X = 18.35, Along = 91.43, Up = 11.97, Turn = 0.7, Scale = 0.919 },
		{ Model = "Skull", X = 10.9, Along = 98.9, Up = 9.67, Turn = 1.245, Scale = 0.84 },
		{ Model = "Broken", X = 4.38, Along = 107.28, Up = 9.59, Turn = 0.502, Scale = 0.9 },
		{ Model = "OldStump", X = 4.47, Along = 118.03, Up = 5.35, Turn = -0.922, Scale = 0.895 },
		{ Model = "RedTop", X = 7.53, Along = 127.86, Up = 3.43, Turn = 0.119, Scale = 0.868 },
		{ Model = "OldToppled", X = -5.66, Along = 171.43, Up = 6, Turn = -0.403, Scale = 0.854 },
		{ Model = "Slab", X = -7.26, Along = 184.82, Up = 8, Turn = 0.814, Scale = 0.859 },
		{ Model = "RedTop", X = -15.38, Along = 192.57, Up = 10, Turn = 0.484, Scale = 0.906 },
		{ Model = "Vertebra", X = -22.48, Along = 200.48, Up = 12, Turn = 0.496, Scale = 0.871 },
		{ Model = "Pillar", X = -29.85, Along = 208.72, Up = 14, Turn = 0.169, Scale = 0.855 },
		{ Model = "OldToppled", X = -33.87, Along = 222.11, Up = 16, Turn = -0.086, Scale = 0.859 },
		{ Model = "Beam", X = -24.57, Along = 236.16, Up = 15.66, Turn = -0.597, Scale = 0.868 },
		{ Model = "OldDrums", X = -15.08, Along = 246.65, Up = 14.69, Turn = -1.059, Scale = 0.837 },
		{ Model = "Skull", X = -10.7, Along = 255.85, Up = 12.1, Turn = -0.654, Scale = 0.858 },
		{ Model = "Beam", X = -15.53, Along = 268.93, Up = 8.82, Turn = 0.701, Scale = 0.892 },
		{ Model = "OldToppled", X = 8.73, Along = 171.1, Up = 5.6, Turn = -0.27, Scale = 0.802 },
		{ Model = "OldDrums", X = 13.31, Along = 183.53, Up = 7.32, Turn = -0.744, Scale = 0.847 },
		{ Model = "OldStump", X = 17.04, Along = 193.06, Up = 9.32, Turn = 0.474, Scale = 0.864 },
		{ Model = "Spine", X = 18.02, Along = 207.59, Up = 11.32, Turn = -0.005, Scale = 0.853 },
		{ Model = "Beam", X = 21.71, Along = 225.18, Up = 13.32, Turn = -0.197, Scale = 0.798 },
		{ Model = "OldStump", X = 24.48, Along = 238.74, Up = 12.24, Turn = -0.349, Scale = 0.86 },
		{ Model = "OldFemur", X = 25.49, Along = 252.95, Up = 10.98, Turn = -0.161, Scale = 0.797 },
		{ Model = "OldToppled", X = 19.75, Along = 268.44, Up = 7.01, Turn = 0.604, Scale = 0.844 },
		{ Model = "Column", X = 23.76, Along = 65.04, Up = -20.84, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -27.24, Along = 219.3, Up = -18.18, Turn = 0, Scale = 1 },
		{ Model = "Column", X = -18.76, Along = 257.39, Up = -21.53, Turn = 0, Scale = 1 },
	},
} :: { { Step } }

-- The giants of each stage: how far along the course each one stands, where its mouth is from the start (X, Y up, Z along), and how far it wanders to each side of its place.
DuneData.Giants = {
	[5] = {
		{ Along = 574.87, Mouth = V(-778.14, 225.6, 563.75), Walk = V(32.86, 0, 61.81) },
		{ Along = 789.93, Mouth = V(-620.94, 259.68, 770.94), Walk = V(49.5, 0, 49.5) },
		{ Along = 925.74, Mouth = V(-453.9, 225.6, 905.42), Walk = V(60, 0, 36.05) },
		{ Along = 1015.5, Mouth = V(-256.51, 268.2, 989.01), Walk = V(66.94, 0, 20.47) },
		{ Along = 1053.8, Mouth = V(-46.082, 234.12, 1029.3), Walk = V(69.9, 0, 3.664) },
		{ Along = 1038.4, Mouth = V(167.26, 276.72, 1010.5), Walk = V(68.71, 0, -13.36) },
		{ Along = 963.41, Mouth = V(385.99, 234.12, 941.4), Walk = V(62.92, 0, -30.69) },
		{ Along = 833.01, Mouth = V(576.11, 259.68, 812.74), Walk = V(52.83, 0, -45.92) },
		{ Along = 642.9, Mouth = V(738.46, 234.12, 629.56), Walk = V(38.12, 0, -58.71) },
	},
	[6] = {
		{ Along = 430, Mouth = V(-539.51, 217.08, 419.75), Walk = V(20.57, 0, 41.14) },
		{ Along = 650, Mouth = V(-414.03, 234.12, 631.43), Walk = V(34.88, 0, 29.99) },
		{ Along = 800, Mouth = V(-261.21, 217.08, 778.84), Walk = V(42.48, 0, 17.65) },
		{ Along = 860, Mouth = V(-91.543, 251.16, 834.16), Walk = V(45.59, 0, 6.101) },
		{ Along = 840, Mouth = V(91.767, 225.6, 816.52), Walk = V(45.57, 0, -6.274) },
		{ Along = 790, Mouth = V(255.33, 242.64, 766.64), Walk = V(42.5, 0, -17.6) },
		{ Along = 660, Mouth = V(410.33, 217.08, 642.4), Walk = V(35.34, 0, -29.45) },
		{ Along = 440, Mouth = V(538.25, 234.12, 428.74), Walk = V(21.15, 0, -40.85) },
	},
	[7] = {
		{ Along = 330, Mouth = V(-311.27, 200.04, 319.79), Walk = V(15.32, 0, 28.09) },
		{ Along = 560, Mouth = V(-286.47, 217.08, 541.51), Walk = V(25.82, 0, 18.9) },
		{ Along = 640, Mouth = V(-123.92, 225.6, 617.09), Walk = V(30.93, 0, 8.206) },
		{ Along = 660, Mouth = V(38.023, 242.64, 634.8), Walk = V(31.9, 0, -2.502) },
		{ Along = 620, Mouth = V(181.71, 208.56, 599.49), Walk = V(29.67, 0, -11.99) },
		{ Along = 520, Mouth = V(314.22, 225.6, 502.31), Walk = V(23.88, 0, -21.3) },
		{ Along = 300, Mouth = V(330.39, 200.04, 291.6), Walk = V(12.61, 0, -29.41) },
	},
	[8] = {
		{ Along = 215, Mouth = V(-189.69, 166.45, 206.78), Walk = V(5.6, 0, 16) },
		{ Along = 385, Mouth = V(-199.61, 187.36, 375.34), Walk = V(5.6, 0, 16) },
		{ Along = 600, Mouth = V(-94.357, 212.04, 580.25), Walk = V(16, 0, 0) },
		{ Along = 610, Mouth = V(89.558, 267.52, 589.38), Walk = V(16, 0, 0) },
		{ Along = 400, Mouth = V(209.88, 191.5, 389.92), Walk = V(5.6, 0, 16) },
		{ Along = 235, Mouth = V(196.57, 174.31, 227), Walk = V(5.6, 0, 16) },
	},
	[9] = {
		{ Along = 150, Mouth = V(-151.85, 139.07, 141.24), Walk = V(5.25, 0, 15) },
		{ Along = 310, Mouth = V(-163.89, 178.39, 301.28), Walk = V(5.25, 0, 15) },
		{ Along = 560, Mouth = V(-79.777, 193.81, 540.95), Walk = V(15, 0, 0) },
		{ Along = 565, Mouth = V(80.06, 236.06, 546.69), Walk = V(15, 0, 0) },
		{ Along = 330, Mouth = V(165.84, 160.78, 321.35), Walk = V(5.25, 0, 15) },
		{ Along = 175, Mouth = V(154.78, 144.33, 166.34), Walk = V(5.25, 0, 15) },
	},
	[10] = {
		{ Along = 100, Mouth = V(-126.97, 132.44, 92.553), Walk = V(4.55, 0, 13) },
		{ Along = 235, Mouth = V(-135.32, 145.87, 225.57), Walk = V(4.55, 0, 13) },
		{ Along = 370, Mouth = V(-154.82, 162.06, 360.59), Walk = V(4.55, 0, 13) },
		{ Along = 545, Mouth = V(-70.328, 181.53, 526.62), Walk = V(13, 0, 0) },
		{ Along = 550, Mouth = V(73.328, 233.18, 532.03), Walk = V(13, 0, 0) },
		{ Along = 385, Mouth = V(157.63, 145.81, 375.17), Walk = V(4.55, 0, 13) },
		{ Along = 260, Mouth = V(135.32, 146.35, 250.57), Walk = V(4.55, 0, 13) },
		{ Along = 120, Mouth = V(129.73, 140.73, 111.36), Walk = V(4.55, 0, 13) },
	},
} :: { [number]: { { Along: number, Mouth: Vector3, Walk: Vector3 } } }

-- One line for each piece: model, X, Along, Up, turn, scale, lean, and the first and last stage that have it.
DuneData.Scenery = [[
DuneNear,0,0,0,0,1,0,1,10
DuneFar,0,0,0,0,1,0,1,10
DuneLines,0,0,0,0,1,0,1,10
Peaks,0,0,0,0,2,0,1,10
Palace,0,440,-16,0,1,0,1,9
Tower,-108,392,-10.736,0,1.02,0,1,9
Tower,-74,352,-14.114,0,0.62,0,1,10
Tower,104,372,-22.758,0,1.22,0,1,9
Tower,150,440,-20.327,0,0.9,0,1,9
Tower,-168,470,-15.484,0,1.35,0,1,10
Box,66,330,-23.974,-0.3,1,0,1,10
Box,-62,306,-22.365,0.5,0.8,0,1,10
Box,92,290,-27.82,-0.8,0.7,0,1,10
Ribs,0,72,-2,0,1.42,0,1,7
Ribs,0,214,2,0,1.55,0,1,7
BigSkull,-70,124,-28.603,0.9,1.5,0,1,10
BigSkull,78,20,-24.439,-0.7,1.1,0,1,10
RedPillar,-150,250,-18.034,0.4,1,0.3,1,9
RedPillar,176,170,-28.465,2.2,1.25,-0.34,1,8
RedPillar,176,170,-28.465,2.2,1.25,-0.34,10,10
RedPillar,-236,60,-29.271,1,1.4,0.42,1,10
RedPillar,110,232,-26.597,0.5,0.9,0.36,5,7
RedPillar,-104,20,-23.083,2.6,0.8,0.5,5,7
RedPillar,230,330,-5.841,1.2,1.5,0.28,5,7
RedPillar,230,330,-5.841,1.2,1.5,0.28,10,10
CragA,-122,150,-24.33,2.847,1.2,0,1,8
CragB,136,290,-21.61,3.945,1.5,0,1,8
CragC,-190,190,-21.113,3.998,1.7,0,1,7
CragC,94,130,-27.934,0.856,0.8,0,1,9
CragB,-88,262,-23.148,0.065,0.8,0,1,10
CragA,200,60,-15.342,2.249,1.6,0,1,10
CragB,-160,-30,-3.339,1.644,1.5,0,1,10
CragC,150,-40,-20.548,4.862,1.4,0,1,10
CragA,-260,330,20.218,4.144,2,0,1,6
CragA,-260,330,20.218,4.144,2,0,9,10
CragB,270,230,-12.597,3.609,2.1,0,1,7
CragB,270,230,-12.597,3.609,2.1,0,9,10
RuinTower,-205,300,4.343,0.4,1.35,0.04,1,8
RuinTower,-205,300,4.343,0.4,1.35,0.04,10,10
RuinTower,215,300,2.246,2.4,1.7,-0.05,1,7
RuinTower,-250,60,-26.662,1.5,1.5,0.07,1,10
RuinTower,262,60,-9.027,4,1.25,-0.03,1,10
RuinTower,-120,-120,-2.053,0.9,1.4,0.05,1,10
RuinWall,-160,120,-16.505,1.25,1.1,0.02,1,8
RuinWall,175,235,-23.374,-1.1,1.25,-0.03,1,7
RuinWall,-215,390,-4.936,0.5,1.5,0.02,1,7
RuinWall,250,400,6.629,-0.6,1.6,0,1,7
RuinWall,250,400,6.629,-0.6,1.6,0,9,9
RuinWall,140,-110,-14.104,0.35,1.2,0.03,1,10
RuinArch,-118,330,-12.276,0.5,1.2,0.05,1,8
RuinArch,150,110,-20.45,-0.9,1.35,-0.04,1,8
RuinArch,-190,-20,-20.11,1.1,1.5,0.03,1,10
RuinColumns,-120,60,-18.367,1.4,1,0.02,1,9
RuinColumns,125,190,-21.961,1.7,1.1,0,1,8
RuinColumns,215,-20,-11.703,0.5,1.4,0.02,1,10
TreeA,-143.94,5.386,-20.28,2.134,1.108,-0.058,1,10
TreeC,-186.76,338.51,-1.69,5.125,1.189,-0.02,1,7
TreeC,144.87,151.32,-24.632,0.192,1.227,0.045,1,8
TreeB,-186.78,238.62,-6.511,5.442,1.049,-0.023,1,7
TreeB,-186.78,238.62,-6.511,5.442,1.049,-0.023,9,9
TreeB,-156.45,39.288,-13.817,0.232,0.855,-0.045,1,10
TreeB,-184,15.403,-12.486,1.143,1.447,0.053,1,10
TreeB,-178.04,-56.997,-5.808,1.128,0.988,0.059,1,10
TreeC,-87.668,-7.774,-8.77,3.164,1.053,-0.095,1,10
TreeB,-160.65,165.99,-20.496,1.65,1.143,0.089,1,8
TreeB,-160.65,165.99,-20.496,1.65,1.143,0.089,10,10
TreeB,-115.04,217.6,-11.498,5.931,0.832,0.003,1,9
TreeB,149.84,36.331,-20.633,0.179,1,-0.099,1,10
TreeB,-176.06,349.73,-6.433,4.979,1.174,0.042,1,7
TreeC,138.61,-3.876,-27.662,4.267,1.174,0.016,1,10
TreeC,-152.02,79.768,-26.691,4.143,0.926,0.087,1,9
TreeC,76.079,149.08,-20.903,1.57,1.225,-0.008,1,10
TreeB,101.63,269.51,-21.226,5.628,1.026,0.027,1,9
TreeC,60.244,301.62,-25.251,3.762,1,-0.022,1,10
TreeB,-161.27,316.09,1.721,3.285,0.877,-0.089,1,8
TreeB,-161.27,316.09,1.721,3.285,0.877,-0.089,10,10
TreeB,187.32,351.77,-3.872,5.234,1.34,-0.058,1,7
TreeA,-129.56,-40.844,-6.027,1.026,1.367,0.043,1,10
TreeC,180.07,381.69,-16.79,5.417,1.341,0.021,1,7
TreeC,-142.6,300.32,-12.554,1.844,1.154,-0.029,1,8
TreeC,-142.6,300.32,-12.554,1.844,1.154,-0.029,10,10
TreeB,169.99,341.74,-10.861,0.129,0.82,-0.069,1,8
TreeB,147.89,370.35,-23.29,3.448,1.278,0.093,1,8
TreeA,156.53,317.57,-19.748,1.456,0.891,-0.015,1,8
TreeA,156.53,317.57,-19.748,1.456,0.891,-0.015,10,10
TreeC,-167.82,359.87,-7.41,4.306,0.822,0.023,1,7
Backbone,-127.69,193.73,-14.814,3.953,1.382,-0.008,1,8
Backbone,105.35,102.25,-15.637,6.268,1.113,-0.034,1,9
Backbone,-119.1,261.73,-16.499,1.027,0.941,-0.019,1,9
Backbone,167.69,3.522,-19.534,0.063,0.964,0.052,1,10
Backbone,115.6,1.329,-26.136,0.046,0.951,-0.054,1,10
Backbone,110.45,61.362,-29.199,2.795,0.99,-0.077,1,10
Backbone,-160.19,219.14,-22.056,5.843,0.961,0.074,1,7
Backbone,-160.19,219.14,-22.056,5.843,0.961,0.074,9,9
Rubble,107.51,-28.596,-23.068,3.815,0.878,-0.001,1,10
Rubble,-97.118,296.71,-7.216,2.849,1.007,0.076,1,10
Rubble,139.61,69.394,-26.445,0.497,0.841,0.009,1,9
Rubble,-110.67,-14.231,-8.372,0.453,0.93,0.042,1,10
Rubble,-176.39,271.1,-12.026,5.01,0.987,-0.04,1,7
BigSkull,-176.54,78.292,-30.502,4.486,1.212,-0.217,8,9
BigSkull,-94.187,167.66,-30.669,3.173,0.728,0.025,8,10
BigSkull,173.51,87.285,-32.203,2.354,1.049,0.025,8,9
BigSkull,-101.17,227.94,-18.068,4.245,0.988,-0.123,8,9
BigSkull,88.572,51.869,-32.892,4.083,0.716,-0.133,8,10
BigSkull,-132.7,223.44,-27.682,4.069,0.85,-0.138,8,9
Rubble,184.52,128.69,-15.348,1.506,0.853,-0.041,8,8
Rubble,-108.89,111.54,-22.594,0.638,1.009,0.017,8,9
GiantB,-799.07,574.87,-30,1.082,3,0,5,5
GiantA,-639.93,789.93,-30,0.785,3.4,0,5,5
GiantC,-466.11,925.74,-30,0.541,3,0,5,5
GiantB,-264.6,1015.5,-30,0.297,3.5,0,5,5
GiantA,-47.364,1053.8,-30,0.052,3.1,0,5,5
GiantC,172.68,1038.4,-30,-0.192,3.6,0,5,5
GiantB,396.73,963.41,-30,-0.454,3.1,0,5,5
GiantA,593.73,833.01,-30,-0.716,3.4,0,5,5
GiantC,759,642.9,-30,-0.995,3.1,0,5,5
GiantA,-560,430,-30,1.107,2.9,0,6,6
GiantC,-430,650,-30,0.71,3.1,0,6,6
GiantB,-270,800,-30,0.394,2.9,0,6,6
GiantA,-95,860,-30,0.133,3.3,0,6,6
GiantC,95,840,-30,-0.137,3,0,6,6
GiantB,265,790,-30,-0.393,3.2,0,6,6
GiantA,425,660,-30,-0.695,2.9,0,6,6
GiantC,560,440,-30,-1.093,3.1,0,6,6
GiantC,-330,330,-30,1.071,2.7,0,7,7
GiantB,-300,560,-30,0.632,2.9,0,7,7
GiantA,-130,640,-30,0.259,3,0,7,7
GiantC,40,660,-30,-0.078,3.2,0,7,7
GiantB,190,620,-30,-0.384,2.8,0,7,7
GiantA,330,520,-30,-0.728,3,0,7,7
GiantC,350,300,-30,-1.166,2.7,0,7,7
GiantB,-205,215,-20.991,1.078,2.2,0,8,8
GiantA,-215,385,-8.597,1.01,2.3,0,8,8
GiantC,-100,600,-9.476,0.278,2.6,0,8,8
GiantB,95,610,37.478,-0.258,2.7,0,8,8
GiantA,225,400,-4.464,-0.983,2.3,0,8,8
GiantC,212,235,-13.133,-1.092,2.2,0,8,8
GiantA,-165,150,-31.327,0.983,2,0,9,9
GiantC,-178,310,-0.532,1.017,2.1,0,9,9
GiantB,-85,560,-19.185,0.268,2.5,0,9,9
GiantA,85,565,31.576,-0.264,2.4,0,9,9
GiantC,180,330,-18.136,-1.022,2.1,0,9,9
GiantB,168,175,-26.07,-0.991,2,0,9,9
GiantC,-140,100,-29.44,1.052,1.9,0,10,10
GiantB,-148,235,-24.531,0.932,2,0,10,10
GiantA,-168,370,-12.599,0.951,2.05,0,10,10
GiantC,-75,545,-22.949,0.249,2.4,0,10,10
GiantB,78,550,32.957,-0.254,2.35,0,10,10
GiantA,170,385,-24.59,-0.9,2,0,10,10
GiantC,148,260,-24.054,-0.932,2,0,10,10
GiantB,142,120,-21.154,-0.957,1.9,0,10,10
VioletSky,0,150,-20,0,1.291,0,5,10
]]

return DuneData
