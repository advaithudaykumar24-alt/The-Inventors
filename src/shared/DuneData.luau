--!strict
-- Where everything in the bone desert of World 2 stands. Written by scene.py, from Crisp1237's Blender file: don't edit it by hand.
-- Studs from the middle of the island's front edge: X to the side, Along the course, Up from the start.

local V, CF = Vector3.new, CFrame.new

export type Step = { Model: string, X: number, Along: number, Up: number, Turn: number, Scale: number, Pitch: number?, Roll: number? } -- Pitch lifts its far end, and Roll its left side

local DuneData = {}

DuneData.Start = V(0, 60, -25) -- the middle of an island's front edge
DuneData.Finish = { Along = 276, Up = 7, Length = 40 }
DuneData.Hub = { Along = 147, Up = 4 }

-- Size is the model's own size, and Middle is where its middle is from the point it stands on.
DuneData.Models = {
	Backbone = { Size = V(38.711, 6.8901, 11.948), Middle = V(-0.13867, 2.534, -0.67624) },
	BackboneInk = { Size = V(38.964, 7.169, 12.256), Middle = V(-0.11625, 2.5425, -0.67714) },
	BarGate = { Size = V(18.812, 90.272, 3.3148), Middle = V(0, -30.879, 0) },
	BarGateInk = { Size = V(19.112, 90.521, 3.5349), Middle = V(0, -30.854, 0) },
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
	Hump = { Size = V(13.919, 78.021, 21.273), Middle = V(-0.00078177, -36.99, 0.023581) },
	HumpInk = { Size = V(14.183, 78.303, 21.609), Middle = V(-0.0074432, -36.961, 0.0248) },
	Jaw = { Size = V(15.901, 70.907, 12.898), Middle = V(-0.0011764, -34.746, -0.16698) },
	JawInk = { Size = V(16.191, 71.184, 13.211), Middle = V(-0.0094671, -34.718, -0.17608) },
	MoonBand1 = { Size = V(19.297, 13.68, 0.15), Middle = V(-0.3505, -3.1588, -0.075) },
	MoonBand2 = { Size = V(18.837, 10.492, 0.15), Middle = V(-0.12056, -1.5647, -0.055) },
	MoonBand3 = { Size = V(18.788, 9.9458, 0.15), Middle = V(-0.096447, -1.2917, -0.035) },
	MoonBand4 = { Size = V(18.747, 9.6164, 0.15), Middle = V(-0.075936, -1.1269, -0.015) },
	MoonBand5 = { Size = V(18.71, 9.2023, 0.15), Middle = V(-0.056991, -0.91989, 0.005) },
	MoonBand6 = { Size = V(18.683, 8.6967, 0.15), Middle = V(-0.04381, -0.66711, 0.025) },
	MoonBand7 = { Size = V(18.658, 8.2999, 0.15), Middle = V(-0.031305, -0.46872, 0.045) },
	MoonDark = { Size = V(19.998, 19.998, 0.15), Middle = V(0, 0, -0.575) },
	MoonSeas = { Size = V(12.381, 5.6776, 0.01), Middle = V(-2.291, -5.9835, 0.25) },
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
	PegBone = { Size = V(16.28, 97, 11.476), Middle = V(4.24, -27.5, 0) },
	PegBoneInk = { Size = V(16.575, 97.281, 11.725), Middle = V(4.2177, -27.474, 0) },
	PegRibs = { Size = V(16.143, 93, 10.801), Middle = V(4.1687, -29.5, 0) },
	PegRibsInk = { Size = V(16.428, 93.283, 11.049), Middle = V(4.1515, -29.474, 0) },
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
	RopeGate = { Size = V(19.3, 86.15, 5.3574), Middle = V(0, -32.925, 0) },
	RopeGateInk = { Size = V(19.6, 86.299, 5.6528), Middle = V(0, -32.85, 0) },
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
	RunBlade = { Size = V(16.483, 92.7, 15.893), Middle = V(1.1002, -26.55, -0.0082033) },
	RunBladeInk = { Size = V(16.787, 93.008, 16.276), Middle = V(1.1022, -26.525, -0.0078726) },
	RunLong = { Size = V(10.013, 97, 32.3), Middle = V(3.3937, -27.5, 0) },
	RunLongInk = { Size = V(10.403, 97.198, 32.531), Middle = V(3.3986, -27.4, 0) },
	RunPillar = { Size = V(5.8252, 95.158, 15.5), Middle = V(1.3, -28.421, 0) },
	RunPillarInk = { Size = V(6.2056, 95.273, 15.731), Middle = V(1.3, -28.363, 0) },
	SandBurst = { Size = V(16.991, 21.318, 16.613), Middle = V(0.28254, 8.3437, 0.010234) },
	Shard = { Size = V(1.8251, 1.7557, 1.6629), Middle = V(0.03935, -0.2021, -0.1359) },
	ShardGrey = { Size = V(1.477, 1.8493, 1.429), Middle = V(-0.06961, -0.1142, 0.17207) },
	Skull = { Size = V(15.103, 72.1, 11.576), Middle = V(0.00020671, -36.05, 0.72543) },
	SkullInk = { Size = V(15.366, 72.379, 11.91), Middle = V(0.0019827, -36.02, 0.72462) },
	Slab = { Size = V(7.6735, 76.808, 7.528), Middle = V(-0.1125, -37.596, 0.08898) },
	SlabInk = { Size = V(8.896, 77.108, 8.8971), Middle = V(0.28547, -37.445, -0.4047) },
	Spine = { Size = V(11.387, 74.49, 15.573), Middle = V(0.0002656, -35.745, 0) },
	SpineInk = { Size = V(11.664, 74.754, 15.881), Middle = V(0.0023572, -35.723, 0) },
	SpineSlide = { Size = V(13.101, 76.087, 24.217), Middle = V(-0.00082564, -37.957, -0.10858) },
	SpineSlideInk = { Size = V(13.368, 76.354, 24.536), Middle = V(-0.0077405, -37.936, -0.099801) },
	StepDrums = { Size = V(9.0606, 80.2, 19.86), Middle = V(0.026084, -35.9, -0.13) },
	StepDrumsInk = { Size = V(9.384, 80.366, 20.2), Middle = V(0.026085, -35.816, -0.13) },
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
	RunBlade = {
		{ "Block", V(1.7, 33, 15.4), CF(0.85, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RunPillar = {
		{ "Block", V(1.7, 32, 15.2), CF(0.85, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RunLong = {
		{ "Block", V(1.7, 30, 32), CF(0.85, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	PegBone = {
		{ "Cylinder", V(6.8, 60, 6.8), CF(6.6, -9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(3.3, 1.5, 7.3114), CF(-0.14279, -0.74878, 0, 0, 0.05705, 0.99837, 0, 0.99837, -0.05705, -1, 0, 0) },
	},
	PegRibs = {
		{ "Cylinder", V(6.4, 56, 6.4), CF(6.8, -11, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(6.6, 1.4, 7.0742), CF(0.35333, -0.64233, 0, 0, -0.14762, 0.98904, 0, 0.98904, 0.14762, -1, 0, 0) },
	},
	BarGate = {
		{ "Block", V(2, 2, 14.303), CF(-6.7502, -5.0214, 0, 0, -0.99977, -0.02142, 0, 0.02142, -0.99977, 1, 0, 0) },
		{ "Block", V(2.1, 60, 2.1), CF(-7.8, -28, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2, 2, 14.303), CF(6.7502, -5.0214, 0, 0, 0.99977, 0.02142, 0, 0.02142, -0.99977, -1, 0, 0) },
		{ "Block", V(2.1, 60, 2.1), CF(7.8, -28, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RopeGate = {
		{ "Block", V(3, 69.6, 3), CF(-6.6, -25.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(3, 68.2, 3), CF(6.6, -25.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	SpineSlide = {
		{ "Block", V(4.8, 1.6, 2.3457), CF(0, -0.99709, 10.168, 1, 0, 0, 0, 0.97767, 0.21016, 0, -0.21016, 0.97767) },
		{ "Block", V(4.8, 1.6, 2.3676), CF(0, -1.4659, 8.2029, 1, 0, 0, 0, 0.96731, 0.25359, 0, -0.25359, 0.96731) },
		{ "Block", V(4.8, 1.6, 2.4135), CF(0, -2.0529, 6.2586, 1, 0, 0, 0, 0.94631, 0.32325, 0, -0.32325, 0.94631) },
		{ "Block", V(4.8, 1.6, 2.4755), CF(0, -2.8009, 4.3148, 1, 0, 0, 0, 0.91933, 0.39348, 0, -0.39348, 0.91933) },
		{ "Block", V(4.8, 1.6, 2.5307), CF(0, -3.7047, 2.3543, 1, 0, 0, 0, 0.89657, 0.4429, 0, -0.4429, 0.89657) },
		{ "Block", V(4.8, 1.6, 2.5529), CF(0, -4.7102, 0.36829, 1, 0, 0, 0, 0.88773, 0.46037, 0, -0.46037, 0.88773) },
		{ "Block", V(4.8, 1.6, 2.5307), CF(0, -5.7298, -1.6457, 1, 0, 0, 0, 0.89657, 0.4429, 0, -0.4429, 0.89657) },
		{ "Block", V(4.8, 1.6, 2.4755), CF(0, -6.67, -3.6852, 1, 0, 0, 0, 0.91933, 0.39348, 0, -0.39348, 0.91933) },
		{ "Block", V(4.8, 1.6, 2.4135), CF(0, -7.4612, -5.7414, 1, 0, 0, 0, 0.94631, 0.32325, 0, -0.32325, 0.94631) },
		{ "Block", V(4.8, 1.6, 2.3676), CF(0, -8.0818, -7.7971, 1, 0, 0, 0, 0.96731, 0.25359, 0, -0.25359, 0.96731) },
		{ "Block", V(4.8, 1.6, 2.3457), CF(0, -8.5672, -9.8319, 1, 0, 0, 0, 0.97767, 0.21016, 0, -0.21016, 0.97767) },
	},
	Hump = {
		{ "Block", V(5, 1.6, 1.9975), CF(0, -0.01487, 8.8338, 1, 0, 0, 0, 0.73638, -0.67657, 0, 0.67657, 0.73638) },
		{ "Block", V(5, 1.6, 1.7481), CF(0, 0.82342, 7.7211, 1, 0, 0, 0, 0.86321, -0.50484, 0, 0.50484, 0.86321) },
		{ "Block", V(5, 1.6, 1.5528), CF(0, 1.1231, 6.8216, 1, 0, 0, 0, 0.99777, -0.06672, 0, 0.06672, 0.99777) },
		{ "Block", V(5, 1.6, 1.6742), CF(0, 0.94993, 5.9574, 1, 0, 0, 0, 0.9096, 0.41549, 0, -0.41549, 0.9096) },
		{ "Block", V(5, 1.6, 1.9098), CF(0, 0.26372, 4.8791, 1, 0, 0, 0, 0.77648, 0.63015, 0, -0.63015, 0.77648) },
		{ "Block", V(5, 1.6, 1.969), CF(0, -0.77445, 3.6551, 1, 0, 0, 0, 0.74893, 0.66264, 0, -0.66264, 0.74893) },
		{ "Block", V(5, 1.6, 1.7987), CF(0, -1.8089, 2.3163, 1, 0, 0, 0, 0.83405, 0.55168, 0, -0.55168, 0.83405) },
		{ "Block", V(5, 1.6, 1.5815), CF(0, -2.4766, 0.80129, 1, 0, 0, 0, 0.97542, 0.22036, 0, -0.22036, 0.97542) },
		{ "Block", V(5, 1.6, 1.5946), CF(0, -2.4415, -0.83322, 1, 0, 0, 0, 0.96553, -0.26028, 0, 0.26028, 0.96553) },
		{ "Block", V(5, 1.6, 1.7963), CF(0, -1.7576, -2.3147, 1, 0, 0, 0, 0.83538, -0.54967, 0, 0.54967, 0.83538) },
		{ "Block", V(5, 1.6, 1.9117), CF(0, -0.78987, -3.63, 1, 0, 0, 0, 0.77559, -0.63123, 0, 0.63123, 0.77559) },
		{ "Block", V(5, 1.6, 1.8214), CF(0, 0.11559, -4.831, 1, 0, 0, 0, 0.82163, -0.57003, 0, 0.57003, 0.82163) },
		{ "Block", V(5, 1.6, 1.6235), CF(0, 0.66829, -5.8878, 1, 0, 0, 0, 0.9445, -0.32852, 0, 0.32852, 0.9445) },
		{ "Block", V(5, 1.6, 1.5563), CF(0, 0.78252, -6.795, 1, 0, 0, 0, 0.99499, 0.09993, 0, -0.09993, 0.99499) },
		{ "Block", V(5, 1.6, 1.6964), CF(0, 0.48838, -7.7684, 1, 0, 0, 0, 0.89515, 0.44577, 0, -0.44577, 0.89515) },
		{ "Block", V(5, 1.6, 1.8364), CF(0, -0.20426, -8.9099, 1, 0, 0, 0, 0.81361, 0.58141, 0, -0.58141, 0.81361) },
	},
	StepDrums = {
		{ "Cylinder", V(4.85, 3, 4.85), CF(-0.7, -1.5, 5.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.559, 3, 4.559), CF(0.9, -0.1, 1.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.753, 3, 4.753), CF(-0.6, 1.3, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(5.044, 3, 5.044), CF(0.6, 2.7, -5.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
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
		{ Model = "StumpA", X = -26, Along = 5.6, Up = 0.361, Turn = 0.101, Scale = 1.102, Pitch = -0.0961, Roll = 0.103 },
		{ Model = "Drums", X = -28, Along = 12.816, Up = 6.661, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = -28, Along = 34.896, Up = 8.261, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 59.396, Up = -0.739, Turn = -0.024, Scale = 1.058, Pitch = -0.101, Roll = 0.0466 },
		{ Model = "OldToppled", X = -28, Along = 76.934, Up = 0.005, Turn = 0.1286, Scale = 1.06, Pitch = -0.0976 },
		{ Model = "Blade", X = -28.538, Along = 93.957, Up = 0.63, Turn = -0.1804, Scale = 1.113, Pitch = -0.0837, Roll = -0.0508 },
		{ Model = "StumpA", X = -28.269, Along = 107.707, Up = 1.93, Turn = -0.1728, Scale = 1.137, Pitch = -0.0742, Roll = 0.0543 },
		{ Model = "Toppled", X = -28.134, Along = 124.232, Up = 3.291, Turn = -0.1284, Scale = 1.012, Pitch = 0.104 },
		{ Model = "Vertebra", X = 0, Along = 7.2, Up = 0.523, Turn = 0.154, Scale = 1.049, Pitch = 0.062, Roll = -0.0699 },
		{ Model = "RunPillar", X = -4.5, Along = 16.58, Up = 0.523, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = 5.3, Along = 28.18, Up = 1.923, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -5.3, Along = 39.78, Up = 3.323, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 56.48, Up = 2.923, Turn = 0, Scale = 1.42 },
		{ Model = "Capital", X = 0, Along = 71.695, Up = 3.42, Turn = -0.2153, Scale = 1.135, Pitch = 0.0808, Roll = 0.0241 },
		{ Model = "Spine", X = 1.155, Along = 90.784, Up = 2.094, Turn = -0.2083, Scale = 1.118, Pitch = -0.0586 },
		{ Model = "OldDrums", X = -2.251, Along = 107.77, Up = 2.483, Turn = -0.0101, Scale = 1.088, Pitch = -0.0919, Roll = 0.0526 },
		{ Model = "BrokenRed", X = -0.899, Along = 120.199, Up = 3.001, Turn = -0.0613, Scale = 1.106, Pitch = -0.0829, Roll = 0.0303 },
		{ Model = "Vertebra", X = 13, Along = 5.1, Up = 0.037, Turn = -0.013, Scale = 1.063, Pitch = -0.0786, Roll = -0.0425 },
		{ Model = "Capital", X = 22, Along = 14.117, Up = 1.103, Turn = -0.07, Scale = 1.091, Pitch = 0.0965, Roll = 0.0125 },
		{ Model = "StumpA", X = 28, Along = 25.763, Up = 1.124, Turn = -0.1324, Scale = 1.128, Pitch = -0.0595, Roll = 0.104 },
		{ Model = "PegBone", X = 32.4, Along = 36.96, Up = 1.712, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = 23.6, Along = 44.86, Up = 2.386, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = 32.4, Along = 52.76, Up = 3.027, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = 23.6, Along = 60.06, Up = 4.441, Turn = 3.142, Scale = 1 },
		{ Model = "Drums", X = 28, Along = 71.86, Up = 2.441, Turn = -0.0853, Scale = 1.004, Pitch = 0.0948, Roll = -0.0936 },
		{ Model = "Hip", X = 28, Along = 87.872, Up = 4.206, Turn = 0.1076, Scale = 1.11, Pitch = 0.0559, Roll = 0.0033 },
		{ Model = "StepDrums", X = 28, Along = 109.186, Up = 4.473, Turn = 0, Scale = 1.05 },
		{ Model = "Vertebra", X = 28, Along = 128.101, Up = 7.383, Turn = 0.04, Scale = 1.111, Pitch = 0.104, Roll = 0.076 },
		{ Model = "RunLong", X = -23.5, Along = 167.49, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 183.29, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Hip", X = -28, Along = 199.03, Up = 6.177, Turn = -0.1958, Scale = 1.054, Pitch = 0.0999 },
		{ Model = "Broken", X = -29.445, Along = 214.266, Up = 8.074, Turn = -0.092, Scale = 1.035, Pitch = -0.0706, Roll = 0.0384 },
		{ Model = "OldToppled", X = -29.019, Along = 231.039, Up = 8.91, Turn = 0.2044, Scale = 1.087, Pitch = -0.0912 },
		{ Model = "Toppled", X = -28.921, Along = 251.77, Up = 9.242, Turn = -0.1127, Scale = 1.04, Pitch = 0.0716 },
		{ Model = "Slab", X = -21.401, Along = 267.085, Up = 8.149, Turn = 0.0858, Scale = 1.04, Pitch = 0.0769, Roll = 0.0853 },
		{ Model = "PegBone", X = 4.4, Along = 172.2, Up = 5.281, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -4.4, Along = 179.4, Up = 6.222, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = 4.4, Along = 187.3, Up = 6.957, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -4.4, Along = 195.2, Up = 8.084, Turn = 3.142, Scale = 1 },
		{ Model = "Drums", X = 0, Along = 206.9, Up = 6.084, Turn = 0.0799, Scale = 1.101, Pitch = 0.0853, Roll = 0.0511 },
		{ Model = "Femur", X = 0, Along = 224.893, Up = 6.549, Turn = -0.0892, Scale = 1.064, Pitch = 0.101 },
		{ Model = "Toppled", X = 0.288, Along = 247.014, Up = 6.737, Turn = -0.089, Scale = 1.121, Pitch = -0.0706 },
		{ Model = "Drums", X = 0.407, Along = 264.074, Up = 6.982, Turn = -0.0976, Scale = 1.112, Pitch = 0.0922, Roll = -0.102 },
		{ Model = "BarGate", X = 28, Along = 164.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 28, Along = 179.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 28, Along = 203.79, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "Drums", X = 24.625, Along = 225.73, Up = 4.921, Turn = 0.0614, Scale = 1.086, Pitch = 0.0908, Roll = -0.026 },
		{ Model = "Hip", X = 22.094, Along = 241.179, Up = 5.415, Turn = 0.0648, Scale = 1.081, Pitch = 0.0541, Roll = 0.0543 },
		{ Model = "Spine", X = 18.147, Along = 261.654, Up = 6.173, Turn = 0.0986, Scale = 1.114, Pitch = -0.1 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 2
		{ Model = "Blade", X = -26, Along = 6.5, Up = 0.881, Turn = 0.1978, Scale = 1.123, Pitch = 0.0997, Roll = 0.115 },
		{ Model = "PegBone", X = -32.4, Along = 16.881, Up = 1.571, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = -23.6, Along = 24.481, Up = 2.605, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -32.4, Along = 32.181, Up = 3.065, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = -23.6, Along = 40.481, Up = 4.208, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 53.181, Up = 2.208, Turn = 0.1679, Scale = 1.062, Pitch = -0.0973, Roll = 0.0788 },
		{ Model = "StumpA", X = -28, Along = 67.132, Up = 2.708, Turn = 0, Scale = 1.12 },
		{ Model = "Drums", X = -28, Along = 74.604, Up = 9.008, Turn = 0, Scale = 1.2 },
		{ Model = "Hump", X = -28, Along = 96.884, Up = 3.86, Turn = 0, Scale = 1 },
		{ Model = "Femur", X = -28, Along = 123.034, Up = 3.548, Turn = 0.0168, Scale = 1.057, Pitch = -0.0918 },
		{ Model = "Capital", X = 0, Along = 8.3, Up = 1.16, Turn = 0.1894, Scale = 1.077, Pitch = -0.0858, Roll = 0.0256 },
		{ Model = "RunPillar", X = 4.5, Along = 18.4, Up = 1.16, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 30, Up = 2.56, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 41.6, Up = 3.96, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 58.3, Up = 3.56, Turn = 0, Scale = 1.42 },
		{ Model = "StepDrums", X = 0, Along = 78.615, Up = 3.56, Turn = 0, Scale = 1.05 },
		{ Model = "Hand", X = 0, Along = 97.43, Up = 6.47, Turn = -0.0591, Scale = 1.077, Pitch = -0.1, Roll = -0.0482 },
		{ Model = "Spine", X = 0, Along = 115.669, Up = 5.443, Turn = 0.0786, Scale = 1.096, Pitch = -0.0705 },
		{ Model = "Drums", X = 13, Along = 5.2, Up = 1.038, Turn = -0.1516, Scale = 1.042, Pitch = 0.111, Roll = -0.117 },
		{ Model = "Blade", X = 22, Along = 14.222, Up = 1.597, Turn = -0.0811, Scale = 1.01, Pitch = 0.097, Roll = -0.044 },
		{ Model = "Pillar", X = 28, Along = 26.353, Up = 2.266, Turn = 0.2001, Scale = 1.02, Pitch = -0.104, Roll = 0.0042 },
		{ Model = "RunLong", X = 23.5, Along = 43.203, Up = 2.266, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 59.225, Up = 2.766, Turn = 0, Scale = 1.12 },
		{ Model = "Drums", X = 28, Along = 66.865, Up = 9.066, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = 28, Along = 89.745, Up = 10.666, Turn = 0, Scale = 1 },
		{ Model = "StumpA", X = 28, Along = 114.645, Up = 1.666, Turn = 0.1912, Scale = 1.007, Pitch = 0.113, Roll = 0.0494 },
		{ Model = "Capital", X = 28, Along = 127.567, Up = 3.172, Turn = 0.0589, Scale = 1.013, Pitch = 0.088, Roll = 0.088 },
		{ Model = "BarGate", X = -28, Along = 164.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = -28, Along = 179.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = -28, Along = 203.79, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "Capital", X = -24.625, Along = 226.53, Up = 5.018, Turn = 0.0334, Scale = 1.077, Pitch = -0.0897, Roll = 0.0783 },
		{ Model = "Vertebra", X = -22.094, Along = 239.63, Up = 5.235, Turn = -0.0152, Scale = 0.998, Pitch = 0.0974, Roll = -0.0835 },
		{ Model = "StumpA", X = -18.297, Along = 251.875, Up = 5.715, Turn = 0.1749, Scale = 1.01, Pitch = 0.0829, Roll = -0.0553 },
		{ Model = "Slab", X = -16.398, Along = 265.606, Up = 6.394, Turn = -0.0017, Scale = 1.096, Pitch = 0.0864, Roll = 0.0619 },
		{ Model = "RunPillar", X = 4.5, Along = 170.9, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 182.5, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 194.1, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 210.8, Up = 6.4, Turn = 0, Scale = 1.42 },
		{ Model = "Blade", X = 0, Along = 225.515, Up = 6.578, Turn = 0.0701, Scale = 1.012, Pitch = 0.0975, Roll = 0.0236 },
		{ Model = "Toppled", X = 0, Along = 242.352, Up = 5.906, Turn = -0.1263, Scale = 1.019, Pitch = -0.0905 },
		{ Model = "Hip", X = 0.339, Along = 261.412, Up = 5.783, Turn = -0.0592, Scale = 1.07, Pitch = -0.102, Roll = 0.0612 },
		{ Model = "StumpA", X = 28, Along = 165.19, Up = 4.8, Turn = -0.0751, Scale = 1.039, Pitch = 0.093, Roll = -0.0756 },
		{ Model = "Drums", X = 28, Along = 172.411, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = 28, Along = 194.891, Up = 12.7, Turn = 0, Scale = 1 },
		{ Model = "Hip", X = 28, Along = 221.991, Up = 4.002, Turn = -0.1104, Scale = 1.049, Pitch = 0.0669, Roll = -0.0201 },
		{ Model = "Blade", X = 24.997, Along = 238.171, Up = 5.342, Turn = 0.0184, Scale = 1.068, Pitch = -0.083, Roll = -0.0424 },
		{ Model = "Drums", X = 19.748, Along = 249.882, Up = 6.055, Turn = 0.212, Scale = 1.014, Pitch = -0.109, Roll = -0.0522 },
		{ Model = "Hip", X = 17.124, Along = 265.223, Up = 6.42, Turn = -0.1642, Scale = 1.01, Pitch = 0.0936, Roll = -0.105 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 3
		{ Model = "Drums", X = -26, Along = 5.7, Up = 0.176, Turn = 0.1404, Scale = 1.041, Pitch = -0.128, Roll = 0.0735 },
		{ Model = "BarGate", X = -28, Along = 18.719, Up = 0.176, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = -28, Along = 33.719, Up = 0.176, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = -28, Along = 57.819, Up = -1.202, Turn = 0, Scale = 1.2 },
		{ Model = "Capital", X = -28, Along = 81.759, Up = 1.228, Turn = -0.0178, Scale = 1.004, Pitch = 0.0778, Roll = 0.035 },
		{ Model = "Spine", X = -30.567, Along = 99.022, Up = 1.791, Turn = -0.1751, Scale = 0.984, Pitch = 0.079 },
		{ Model = "Broken", X = -25.618, Along = 116.334, Up = 3.941, Turn = -0.0143, Scale = 1.058, Pitch = -0.126, Roll = 0.0619 },
		{ Model = "Slab", X = -27.992, Along = 130.379, Up = 3.469, Turn = -0.1396, Scale = 1.036, Pitch = -0.115, Roll = -0.105 },
		{ Model = "Pillar", X = 0, Along = 9.3, Up = 0.967, Turn = 0.0589, Scale = 1.09, Pitch = -0.078, Roll = -0.005 },
		{ Model = "PegBone", X = 4.4, Along = 21.724, Up = 2.194, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -4.4, Along = 29.924, Up = 2.823, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = 4.4, Along = 37.924, Up = 3.961, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -4.4, Along = 46.324, Up = 5.065, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 59.224, Up = 3.065, Turn = 0.14, Scale = 1.062, Pitch = -0.104, Roll = 0.0287 },
		{ Model = "Drums", X = 0, Along = 66.675, Up = 9.365, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = 0, Along = 89.655, Up = 10.965, Turn = 0, Scale = 1 },
		{ Model = "Hip", X = 0, Along = 117.255, Up = 2.597, Turn = -0.159, Scale = 1.086, Pitch = 0.136, Roll = 0.0745 },
		{ Model = "StumpA", X = 13, Along = 6.1, Up = 0.764, Turn = 0.0837, Scale = 1.083, Pitch = 0.117, Roll = -0.0388 },
		{ Model = "Vertebra", X = 22, Along = 15.057, Up = 0.969, Turn = 0.0231, Scale = 1.021, Pitch = -0.122, Roll = -0.0695 },
		{ Model = "Pillar", X = 28, Along = 26.463, Up = 2.003, Turn = 0.0585, Scale = 1.046, Pitch = 0.135, Roll = 0.108 },
		{ Model = "RunBlade", X = 32.5, Along = 36.829, Up = 2.003, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = 22.7, Along = 48.429, Up = 3.403, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = 33.3, Along = 60.029, Up = 4.803, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 76.729, Up = 4.403, Turn = 0, Scale = 1.42 },
		{ Model = "StumpA", X = 28, Along = 91.844, Up = 4.903, Turn = 0, Scale = 1.12 },
		{ Model = "Drums", X = 28, Along = 99.316, Up = 11.203, Turn = 0, Scale = 1.2 },
		{ Model = "Hump", X = 28, Along = 121.896, Up = 6.055, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -23.5, Along = 161.19, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -33.3, Along = 172.79, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = -22.7, Along = 184.39, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 201.09, Up = 6.4, Turn = 0, Scale = 1.42 },
		{ Model = "Capital", X = -25.3, Along = 216.305, Up = 6.6, Turn = -0.0072, Scale = 1.059, Pitch = 0.0842, Roll = -0.0976 },
		{ Model = "Slab", X = -22.6, Along = 230.747, Up = 6.362, Turn = 0.1048, Scale = 1.047, Pitch = 0.0766, Roll = 0.0635 },
		{ Model = "OldStump", X = -18.55, Along = 243.711, Up = 6.516, Turn = -0.1632, Scale = 1.105, Pitch = -0.0911, Roll = -0.0949 },
		{ Model = "Femur", X = -16.525, Along = 261.284, Up = 8.037, Turn = -0.1131, Scale = 1.022, Pitch = 0.118 },
		{ Model = "RunLong", X = -4.5, Along = 177.756, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 194.1, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Hip", X = 0, Along = 210.04, Up = 4.312, Turn = 0.0277, Scale = 1.043, Pitch = -0.101 },
		{ Model = "StumpA", X = -0.093, Along = 225.8, Up = 4.482, Turn = 0.192, Scale = 0.992, Pitch = -0.102, Roll = 0.0947 },
		{ Model = "Vertebra", X = -0.07, Along = 239.175, Up = 5.643, Turn = 0.1296, Scale = 1.018, Pitch = -0.0981, Roll = -0.0783 },
		{ Model = "Drums", X = -0.035, Along = 252.273, Up = 5.512, Turn = 0.093, Scale = 1.104, Pitch = 0.0989, Roll = 0.0921 },
		{ Model = "Capital", X = -0.018, Along = 266.175, Up = 6.639, Turn = -0.0494, Scale = 1.022, Pitch = -0.0864, Roll = 0.0886 },
		{ Model = "PegBone", X = 32.4, Along = 162.49, Up = 5.139, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = 23.6, Along = 170.59, Up = 6.101, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = 32.4, Along = 179.29, Up = 7.14, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = 23.6, Along = 187.59, Up = 7.964, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 200.09, Up = 5.964, Turn = 0.0972, Scale = 1.104, Pitch = 0.109, Roll = -0.0214 },
		{ Model = "Hip", X = 25.3, Along = 215.478, Up = 5.788, Turn = -0.01, Scale = 0.993, Pitch = -0.137, Roll = 0.123 },
		{ Model = "Vertebra", X = 22.632, Along = 230.55, Up = 5.234, Turn = 0.0179, Scale = 1.003, Pitch = -0.0911, Roll = 0.0518 },
		{ Model = "Drums", X = 18.566, Along = 242.308, Up = 6.072, Turn = 0.2145, Scale = 1.012, Pitch = -0.11, Roll = -0.1 },
		{ Model = "Spine", X = 16.533, Along = 260.043, Up = 7.191, Turn = 0.0119, Scale = 0.981, Pitch = 0.106 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 4
		{ Model = "Vertebra", X = -26, Along = 5.4, Up = 0.126, Turn = 0.1013, Scale = 0.986, Pitch = -0.0857, Roll = 0.148 },
		{ Model = "RunLong", X = -23.5, Along = 21.746, Up = 0.126, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 38.313, Up = 0.626, Turn = 0, Scale = 1.12 },
		{ Model = "PegBone", X = -32.4, Along = 50.453, Up = 1.119, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = -23.6, Along = 59.053, Up = 2.058, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -32.4, Along = 67.753, Up = 3.202, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = -23.6, Along = 76.653, Up = 4.146, Turn = 0, Scale = 1 },
		{ Model = "Drums", X = -28, Along = 88.653, Up = 2.146, Turn = -0.1495, Scale = 1.012, Pitch = -0.153, Roll = -0.114 },
		{ Model = "BrokenRed", X = -28, Along = 102.388, Up = 2.703, Turn = -0.192, Scale = 1.068, Pitch = -0.102, Roll = -0.0467 },
		{ Model = "OldStump", X = -28, Along = 114.867, Up = 3.131, Turn = 0.1206, Scale = 0.962, Pitch = -0.134, Roll = -0.0974 },
		{ Model = "Broken", X = -28, Along = 127.668, Up = 3.757, Turn = -0.1518, Scale = 0.976, Pitch = 0.0909, Roll = -0.109 },
		{ Model = "Capital", X = 0, Along = 8.5, Up = 0.136, Turn = -0.0313, Scale = 1.02, Pitch = -0.145, Roll = 0.132 },
		{ Model = "RunPillar", X = 4.5, Along = 18.415, Up = 0.136, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 30.015, Up = 1.536, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 41.615, Up = 2.936, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 58.315, Up = 2.536, Turn = 0, Scale = 1.42 },
		{ Model = "BarGate", X = 0, Along = 72.93, Up = 2.536, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 0, Along = 87.93, Up = 2.536, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 0, Along = 112.13, Up = 1.158, Turn = 0, Scale = 1.2 },
		{ Model = "Pillar", X = 13, Along = 7.9, Up = 0.295, Turn = 0.0267, Scale = 1.064, Pitch = 0.145, Roll = 0.0458 },
		{ Model = "StumpA", X = 22, Along = 19.23, Up = 1.118, Turn = -0.0169, Scale = 1.085, Pitch = 0.133, Roll = 0.149 },
		{ Model = "Capital", X = 28, Along = 31.494, Up = 1.144, Turn = 0.1112, Scale = 1.029, Pitch = 0.144, Roll = -0.0388 },
		{ Model = "StepDrums", X = 28, Along = 50.938, Up = 1.144, Turn = 0, Scale = 1.05 },
		{ Model = "Drums", X = 28, Along = 63.554, Up = 11.554, Turn = 0, Scale = 1.25 },
		{ Model = "RopeGate", X = 28, Along = 68.879, Up = 11.554, Turn = 0, Scale = 1 },
		{ Model = "RopeGate", X = 28, Along = 105.046, Up = 3.754, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 28, Along = 117.979, Up = 1.733, Turn = 0, Scale = 1.15 },
		{ Model = "StumpA", X = -28, Along = 165.09, Up = 4.8, Turn = 0.007, Scale = 1.008, Pitch = 0.139, Roll = -0.0185 },
		{ Model = "Drums", X = -28, Along = 172.215, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = -28, Along = 195.095, Up = 12.7, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 220.595, Up = 3.7, Turn = 0.0067, Scale = 1.002, Pitch = -0.11, Roll = -0.125 },
		{ Model = "OldStump", X = -24.625, Along = 233.551, Up = 4.455, Turn = 0.2024, Scale = 0.961, Pitch = 0.151, Roll = -0.0374 },
		{ Model = "OldToppled", X = -19.562, Along = 249.15, Up = 5.524, Turn = -0.0843, Scale = 1.021, Pitch = 0.123 },
		{ Model = "Vertebra", X = -16.805, Along = 265.829, Up = 6.455, Turn = 0.0899, Scale = 1.04, Pitch = 0.119, Roll = 0.0883 },
		{ Model = "PegBone", X = -4.4, Along = 172.8, Up = 4.613, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 181.1, Up = 5.434, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -4.4, Along = 189.7, Up = 6.564, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 198.1, Up = 7.988, Turn = 0, Scale = 1 },
		{ Model = "StumpA", X = 0, Along = 210.6, Up = 5.988, Turn = -0.161, Scale = 1.089, Pitch = -0.113, Roll = -0.116 },
		{ Model = "OldStump", X = 0, Along = 223.676, Up = 5.875, Turn = -0.0278, Scale = 1.069, Pitch = 0.137, Roll = 0.154 },
		{ Model = "Slab", X = 0, Along = 237.655, Up = 6.114, Turn = -0.1274, Scale = 0.997, Pitch = -0.126, Roll = 0.0421 },
		{ Model = "Capital", X = 0, Along = 251.944, Up = 6.369, Turn = 0.083, Scale = 1.088, Pitch = 0.0847, Roll = 0.0157 },
		{ Model = "Broken", X = 0, Along = 266.58, Up = 6.885, Turn = 0.0032, Scale = 1.007, Pitch = -0.0794, Roll = -0.136 },
		{ Model = "RunPillar", X = 32.5, Along = 161.19, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = 22.7, Along = 172.79, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 33.3, Along = 184.39, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 201.09, Up = 6.4, Turn = 0, Scale = 1.42 },
		{ Model = "Hand", X = 25.3, Along = 214.905, Up = 6.708, Turn = -0.1856, Scale = 0.972, Pitch = -0.112, Roll = 0.109 },
		{ Model = "OldDrums", X = 22.6, Along = 226.786, Up = 6.757, Turn = -0.105, Scale = 1.1, Pitch = -0.101, Roll = 0.0993 },
		{ Model = "Slab", X = 20.575, Along = 239.846, Up = 6.896, Turn = 0.0636, Scale = 0.98, Pitch = 0.15, Roll = -0.123 },
		{ Model = "BrokenRed", X = 17.538, Along = 252.876, Up = 6.697, Turn = -0.0917, Scale = 0.968, Pitch = 0.141, Roll = 0.118 },
		{ Model = "OldDrums", X = 16.019, Along = 266.067, Up = 6.831, Turn = 0.0551, Scale = 1.03, Pitch = 0.136, Roll = -0.121 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 5
		{ Model = "Capital", X = -26, Along = 6.8, Up = 1.288, Turn = 0.1785, Scale = 1.03, Pitch = -0.111, Roll = 0.0073 },
		{ Model = "Drums", X = -28, Along = 13.947, Up = 7.588, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = -28, Along = 37.727, Up = 9.188, Turn = 0, Scale = 1 },
		{ Model = "Hip", X = -28, Along = 64.927, Up = 0.876, Turn = -0.0603, Scale = 0.956, Pitch = 0.168, Roll = -0.0817 },
		{ Model = "Spine", X = -28, Along = 86.172, Up = 0.979, Turn = -0.0251, Scale = 1.054, Pitch = -0.105 },
		{ Model = "StepDrums", X = -28, Along = 110.596, Up = 0.273, Turn = 0, Scale = 1.05 },
		{ Model = "Broken", X = -28, Along = 130.811, Up = 3.183, Turn = -0.0178, Scale = 1.027, Pitch = -0.0874, Roll = -0.12 },
		{ Model = "Vertebra", X = 0, Along = 8.2, Up = 0.835, Turn = -0.0834, Scale = 0.981, Pitch = -0.122, Roll = 0.0889 },
		{ Model = "PegBone", X = -4.4, Along = 19.7, Up = 1.333, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 28.6, Up = 2.389, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -4.4, Along = 37.5, Up = 3.555, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 46.5, Up = 4.632, Turn = 0, Scale = 1 },
		{ Model = "Drums", X = 0, Along = 58.9, Up = 2.632, Turn = -0.2108, Scale = 1.03, Pitch = -0.111, Roll = 0.0792 },
		{ Model = "Hand", X = 0, Along = 72.187, Up = 3.429, Turn = -0.0905, Scale = 0.986, Pitch = -0.159, Roll = -0.113 },
		{ Model = "RunBlade", X = 4.5, Along = 81.203, Up = 3.429, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -5.3, Along = 92.803, Up = 4.829, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = 5.3, Along = 104.403, Up = 6.229, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 121.103, Up = 5.829, Turn = 0, Scale = 1.42 },
		{ Model = "Capital", X = 13, Along = 7.2, Up = 0.941, Turn = 0.0735, Scale = 1.02, Pitch = -0.131, Roll = 0.174 },
		{ Model = "Vertebra", X = 22, Along = 17.315, Up = 1.772, Turn = 0.0056, Scale = 1.019, Pitch = -0.0947, Roll = 0.0541 },
		{ Model = "Blade", X = 28, Along = 29.115, Up = 2.501, Turn = 0.0496, Scale = 1.027, Pitch = 0.16, Roll = 0.123 },
		{ Model = "BarGate", X = 28, Along = 42.299, Up = 2.501, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 28, Along = 57.299, Up = 2.501, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 28, Along = 81.499, Up = 1.123, Turn = 0, Scale = 1.2 },
		{ Model = "Spine", X = 28, Along = 110.039, Up = 3.473, Turn = -0.0916, Scale = 0.959, Pitch = 0.135 },
		{ Model = "Capital", X = 28.278, Along = 127.794, Up = 4.636, Turn = 0.0773, Scale = 0.958, Pitch = -0.111, Roll = -0.0663 },
		{ Model = "PegBone", X = -23.6, Along = 163.59, Up = 4.872, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -32.4, Along = 172.49, Up = 5.49, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = -23.6, Along = 181.59, Up = 6.333, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -32.4, Along = 190.59, Up = 7.123, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 203.89, Up = 5.123, Turn = 0.1102, Scale = 1.061, Pitch = 0.124, Roll = 0.0871 },
		{ Model = "Slab", X = -25.3, Along = 218.238, Up = 6.005, Turn = -0.1691, Scale = 1.02, Pitch = -0.162, Roll = 0.0633 },
		{ Model = "OldStump", X = -22.6, Along = 232.108, Up = 6.782, Turn = 0.0596, Scale = 1.057, Pitch = 0.172, Roll = 0.0097 },
		{ Model = "Toppled", X = -18.55, Along = 248.056, Up = 6, Turn = -0.0445, Scale = 0.996, Pitch = -0.156 },
		{ Model = "Broken", X = -16.409, Along = 264.86, Up = 5.743, Turn = -0.0158, Scale = 0.947, Pitch = -0.118, Roll = -0.0162 },
		{ Model = "BarGate", X = 0, Along = 174.3, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 0, Along = 189.3, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 0, Along = 213.5, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "Broken", X = 0, Along = 237.14, Up = 4.136, Turn = -0.1862, Scale = 0.992, Pitch = -0.136, Roll = 0.0894 },
		{ Model = "OldDrums", X = 0, Along = 250.777, Up = 4.748, Turn = 0.2109, Scale = 1.03, Pitch = 0.138, Roll = -0.0762 },
		{ Model = "Capital", X = 0, Along = 265.155, Up = 6.095, Turn = -0.1969, Scale = 1.061, Pitch = 0.108, Roll = 0.0611 },
		{ Model = "RunLong", X = 23.5, Along = 168.601, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 185.49, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Vertebra", X = 28, Along = 199.73, Up = 5.272, Turn = 0.0231, Scale = 0.955, Pitch = -0.133, Roll = 0.067 },
		{ Model = "Spine", X = 30.467, Along = 217.361, Up = 4.88, Turn = 0.0065, Scale = 1.008, Pitch = -0.0914 },
		{ Model = "OldDrums", X = 25.843, Along = 234.845, Up = 5.676, Turn = -0.1592, Scale = 1.026, Pitch = -0.167 },
		{ Model = "Toppled", X = 28.773, Along = 251.913, Up = 5.529, Turn = -0.0555, Scale = 1.049, Pitch = -0.12 },
		{ Model = "Capital", X = 21.79, Along = 267.888, Up = 6.307, Turn = 0.0622, Scale = 1.068, Pitch = 0.168, Roll = -0.0377 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 6
		{ Model = "Vertebra", X = -26, Along = 6.1, Up = 1.285, Turn = 0.0187, Scale = 0.946, Pitch = -0.167, Roll = -0.0503 },
		{ Model = "StepDrums", X = -28, Along = 24.807, Up = 1.285, Turn = 0, Scale = 1.05 },
		{ Model = "Drums", X = -28, Along = 37.423, Up = 11.695, Turn = 0, Scale = 1.25 },
		{ Model = "RopeGate", X = -28, Along = 42.748, Up = 11.695, Turn = 0, Scale = 1 },
		{ Model = "RopeGate", X = -28, Along = 80.692, Up = 3.895, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = -28, Along = 93.648, Up = 1.874, Turn = 0, Scale = 1.15 },
		{ Model = "StumpA", X = -28, Along = 117.14, Up = 3.453, Turn = -0.1258, Scale = 1.067, Pitch = 0.12, Roll = 0.112 },
		{ Model = "OldDrums", X = -28, Along = 131.548, Up = 3.591, Turn = 0.0598, Scale = 1.052, Pitch = -0.165, Roll = 0.0251 },
		{ Model = "Capital", X = 0, Along = 9.9, Up = 0.78, Turn = 0.1624, Scale = 1.029, Pitch = 0.122, Roll = 0.0965 },
		{ Model = "RunBlade", X = -4.5, Along = 19.844, Up = 0.78, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 31.444, Up = 2.18, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 43.044, Up = 3.58, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 54.644, Up = 4.98, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 71.344, Up = 4.38, Turn = 0, Scale = 1.42 },
		{ Model = "BrokenRed", X = 0, Along = 86.959, Up = 5.635, Turn = 0.0205, Scale = 1.046, Pitch = 0.175, Roll = -0.152 },
		{ Model = "PegBone", X = -4.4, Along = 98.975, Up = 6.314, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 108.475, Up = 7.089, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -4.4, Along = 117.575, Up = 7.778, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 126.975, Up = 8.584, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -4.4, Along = 136.275, Up = 9.454, Turn = 3.142, Scale = 1 },
		{ Model = "Drums", X = 0, Along = 148.775, Up = 7.554, Turn = -0.1839, Scale = 0.99, Pitch = -0.131, Roll = 0.124 },
		{ Model = "Drums", X = 13, Along = 7.2, Up = 1.187, Turn = 0.1711, Scale = 1.01, Pitch = -0.11, Roll = -0.101 },
		{ Model = "Blade", X = 22, Along = 17.529, Up = 2.08, Turn = -0.1918, Scale = 1.073, Pitch = -0.155, Roll = 0.0384 },
		{ Model = "Pillar", X = 28, Along = 30.955, Up = 2.107, Turn = -0.2009, Scale = 0.988, Pitch = 0.174, Roll = 0.0607 },
		{ Model = "RunLong", X = 23.5, Along = 48.801, Up = 2.107, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 66.012, Up = 2.607, Turn = 0, Scale = 1.12 },
		{ Model = "StepDrums", X = 28, Along = 85.752, Up = 2.607, Turn = 0, Scale = 1.05 },
		{ Model = "Spine", X = 28, Along = 110.567, Up = 6.454, Turn = 0.1764, Scale = 0.985, Pitch = 0.149 },
		{ Model = "Vertebra", X = 27.453, Along = 129.035, Up = 6.069, Turn = -0.1741, Scale = 0.959, Pitch = 0.158, Roll = 0.139 },
		{ Model = "RunBlade", X = -23.5, Along = 161.19, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -33.3, Along = 172.79, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = -22.7, Along = 184.39, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -33.3, Along = 195.99, Up = 8.2, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 212.69, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "Femur", X = -24.625, Along = 232.805, Up = 7.643, Turn = 0.0986, Scale = 0.952, Pitch = 0.129 },
		{ Model = "StumpA", X = -19.846, Along = 249.869, Up = 7.475, Turn = -0.0343, Scale = 1.021, Pitch = -0.172, Roll = -0.0081 },
		{ Model = "Capital", X = -17.173, Along = 263.534, Up = 6.729, Turn = -0.1567, Scale = 0.953, Pitch = 0.137, Roll = -0.141 },
		{ Model = "RunLong", X = -4.5, Along = 178.589, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 195.8, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Capital", X = 0, Along = 210.74, Up = 5.105, Turn = -0.1178, Scale = 1.051, Pitch = 0.19, Roll = 0.0944 },
		{ Model = "Blade", X = 0, Along = 225.956, Up = 4.974, Turn = 0.1945, Scale = 1.007, Pitch = 0.145, Roll = 0.0825 },
		{ Model = "Femur", X = 0, Along = 245.178, Up = 5.798, Turn = -0.1331, Scale = 1.07, Pitch = 0.107 },
		{ Model = "OldStump", X = 0.431, Along = 263.808, Up = 6.76, Turn = -0.0289, Scale = 1.003, Pitch = -0.12, Roll = -0.187 },
		{ Model = "BarGate", X = 28, Along = 164.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 28, Along = 179.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 28, Along = 203.79, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "Vertebra", X = 24.625, Along = 226.93, Up = 5.002, Turn = 0.1825, Scale = 0.951, Pitch = 0.152, Roll = -0.189 },
		{ Model = "Drums", X = 22.094, Along = 239.95, Up = 5.551, Turn = 0.0321, Scale = 0.983, Pitch = -0.175, Roll = -0.0278 },
		{ Model = "StumpA", X = 18.297, Along = 253.301, Up = 6.137, Turn = 0.0288, Scale = 0.959, Pitch = 0.122, Roll = -0.0598 },
		{ Model = "Capital", X = 16.398, Along = 267.574, Up = 6.541, Turn = -0.1256, Scale = 1.066, Pitch = 0.136, Roll = 0.014 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 7
		{ Model = "Blade", X = -26, Along = 7.6, Up = 0.441, Turn = -0.2062, Scale = 1.045, Pitch = -0.189, Roll = -0.0925 },
		{ Model = "BarGate", X = -28, Along = 20.84, Up = 0.441, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = -28, Along = 35.84, Up = 0.441, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = -28, Along = 50.84, Up = 0.441, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = -28, Along = 75.04, Up = -0.937, Turn = 0, Scale = 1.2 },
		{ Model = "Broken", X = -28, Along = 99.18, Up = 1.426, Turn = -0.0886, Scale = 0.937, Pitch = 0.164, Roll = -0.171 },
		{ Model = "OldStump", X = -28, Along = 112.943, Up = 2.158, Turn = -0.1783, Scale = 0.945, Pitch = -0.189, Roll = 0.17 },
		{ Model = "Drums", X = -28, Along = 126.7, Up = 2.812, Turn = 0.1793, Scale = 1.033, Pitch = 0.205, Roll = -0.18 },
		{ Model = "StumpA", X = 0, Along = 9.1, Up = 1.026, Turn = -0.1344, Scale = 0.954, Pitch = 0.201, Roll = 0.0876 },
		{ Model = "RunLong", X = -4.5, Along = 26.624, Up = 1.026, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 44.057, Up = 1.526, Turn = 0, Scale = 1.12 },
		{ Model = "OldDrums", X = 0, Along = 58.897, Up = 2.736, Turn = 0.1224, Scale = 1.033, Pitch = 0.169, Roll = 0.0739 },
		{ Model = "RunBlade", X = 4.5, Along = 68.183, Up = 2.736, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -5.3, Along = 79.783, Up = 4.136, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = 5.3, Along = 91.383, Up = 5.536, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -5.3, Along = 102.983, Up = 6.936, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 119.683, Up = 6.336, Turn = 0, Scale = 1.42 },
		{ Model = "Capital", X = 13, Along = 7.7, Up = 0.863, Turn = 0.044, Scale = 0.988, Pitch = -0.143, Roll = 0.116 },
		{ Model = "Pillar", X = 22, Along = 18.511, Up = 1.217, Turn = 0.2035, Scale = 0.938, Pitch = 0.129, Roll = -0.0077 },
		{ Model = "Vertebra", X = 28, Along = 31.188, Up = 2.513, Turn = 0.2149, Scale = 1.034, Pitch = 0.153, Roll = -0.0974 },
		{ Model = "Drums", X = 28, Along = 37.928, Up = 8.813, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = 28, Along = 61.708, Up = 10.413, Turn = 0, Scale = 1 },
		{ Model = "StumpA", X = 28, Along = 87.808, Up = 1.413, Turn = -0.1018, Scale = 0.979, Pitch = -0.143, Roll = -0.0987 },
		{ Model = "StepDrums", X = 28, Along = 107.943, Up = 1.413, Turn = 0, Scale = 1.05 },
		{ Model = "OldDrums", X = 28, Along = 127.758, Up = 4.323, Turn = 0.0398, Scale = 0.987, Pitch = 0.115, Roll = -0.0042 },
		{ Model = "RunLong", X = -23.5, Along = 169.157, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 186.59, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Slab", X = -28, Along = 202.23, Up = 4.517, Turn = 0.1618, Scale = 0.998, Pitch = 0.154, Roll = 0.183 },
		{ Model = "Femur", X = -30.446, Along = 220.923, Up = 2.749, Turn = 0.0556, Scale = 0.929, Pitch = -0.107 },
		{ Model = "OldStump", X = -26.116, Along = 238.05, Up = 3.939, Turn = 0.1798, Scale = 1.001, Pitch = -0.198, Roll = -0.187 },
		{ Model = "StumpA", X = -27.189, Along = 252.053, Up = 3.664, Turn = 0.1528, Scale = 1.026, Pitch = 0.141, Roll = -0.0178 },
		{ Model = "Vertebra", X = -20.845, Along = 264.934, Up = 5.63, Turn = -0.0075, Scale = 0.964, Pitch = -0.128, Roll = 0.0819 },
		{ Model = "RunBlade", X = -4.5, Along = 170.9, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 182.5, Up = 5.4, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 194.1, Up = 6.8, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 205.7, Up = 8.2, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 222.4, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "Hand", X = 0, Along = 237.415, Up = 7.828, Turn = 0.0562, Scale = 0.929, Pitch = -0.151, Roll = 0.0245 },
		{ Model = "Broken", X = 0, Along = 250.991, Up = 7.093, Turn = -0.1484, Scale = 1, Pitch = 0.143, Roll = -0.108 },
		{ Model = "Capital", X = 0, Along = 265.353, Up = 6.879, Turn = 0.0827, Scale = 0.947, Pitch = -0.135, Roll = -0.0473 },
		{ Model = "PegBone", X = 23.6, Along = 164.09, Up = 5.296, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 32.4, Along = 173.69, Up = 6.717, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = 23.6, Along = 183.19, Up = 7.522, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 32.4, Along = 192.99, Up = 8.525, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = 23.6, Along = 202.79, Up = 9.152, Turn = 3.142, Scale = 1 },
		{ Model = "Drums", X = 28, Along = 215.19, Up = 7.252, Turn = 0.18, Scale = 0.921, Pitch = 0.109, Roll = -0.186 },
		{ Model = "Slab", X = 24.625, Along = 229.761, Up = 6.629, Turn = -0.0007, Scale = 1.049, Pitch = 0.178, Roll = -0.142 },
		{ Model = "Capital", X = 19.562, Along = 244.732, Up = 6.297, Turn = -0.0449, Scale = 1.027, Pitch = 0.161, Roll = 0.0269 },
		{ Model = "Femur", X = 17.031, Along = 263.07, Up = 8.202, Turn = -0.0707, Scale = 0.924, Pitch = 0.192 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 8
		{ Model = "Capital", X = -26, Along = 7.6, Up = 0.053, Turn = 0.0189, Scale = 0.924, Pitch = 0.221, Roll = 0.0364 },
		{ Model = "RunPillar", X = -32.5, Along = 17.203, Up = 0.053, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = -22.7, Along = 28.803, Up = 1.453, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -33.3, Along = 40.403, Up = 2.853, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = -22.7, Along = 52.003, Up = 4.253, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 68.603, Up = 3.653, Turn = 0, Scale = 1.42 },
		{ Model = "BrokenRed", X = -28, Along = 84.118, Up = 3.245, Turn = 0.0401, Scale = 1.017, Pitch = -0.136, Roll = 0.191 },
		{ Model = "Blade", X = -28, Along = 98.85, Up = 3.893, Turn = 0.0901, Scale = 1.001, Pitch = 0.22, Roll = -0.0987 },
		{ Model = "Broken", X = -28, Along = 113.453, Up = 4.181, Turn = 0.0452, Scale = 1.011, Pitch = -0.226, Roll = 0.185 },
		{ Model = "OldDrums", X = -28, Along = 127.65, Up = 4.276, Turn = -0.1093, Scale = 0.981, Pitch = 0.124, Roll = 0.2 },
		{ Model = "Vertebra", X = 0, Along = 8.9, Up = 0.344, Turn = -0.1761, Scale = 0.948, Pitch = 0.214, Roll = -0.122 },
		{ Model = "PegBone", X = 4.4, Along = 21.212, Up = 1.245, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -4.4, Along = 31.312, Up = 1.954, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = 4.4, Along = 41.112, Up = 2.54, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -4.4, Along = 51.012, Up = 3.945, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = 4.4, Along = 61.412, Up = 5.138, Turn = 0, Scale = 1 },
		{ Model = "StumpA", X = 0, Along = 74.312, Up = 3.238, Turn = 0.0751, Scale = 0.971, Pitch = 0.114 },
		{ Model = "Broken", X = 2.742, Along = 88.722, Up = 4.508, Turn = -0.0592, Scale = 0.941, Pitch = -0.184, Roll = 0.192 },
		{ Model = "OldToppled", X = 2.641, Along = 106.697, Up = 4.306, Turn = -0.1102, Scale = 0.945, Pitch = 0.144 },
		{ Model = "OldDrums", X = -2.616, Along = 122.752, Up = 4.916, Turn = 0.0601, Scale = 0.942, Pitch = -0.216, Roll = 0.169 },
		{ Model = "StumpA", X = 13, Along = 8, Up = 0.64, Turn = -0.0196, Scale = 0.953, Pitch = 0.189, Roll = 0.0987 },
		{ Model = "Drums", X = 22, Along = 18.254, Up = 1.254, Turn = 0.0733, Scale = 0.991, Pitch = -0.151, Roll = -0.155 },
		{ Model = "Vertebra", X = 28, Along = 30.328, Up = 2.213, Turn = 0.1197, Scale = 0.945, Pitch = 0.143, Roll = -0.184 },
		{ Model = "StepDrums", X = 28, Along = 49.832, Up = 2.213, Turn = 0, Scale = 1.05 },
		{ Model = "Drums", X = 28, Along = 62.448, Up = 12.623, Turn = 0, Scale = 1.25 },
		{ Model = "RopeGate", X = 28, Along = 67.773, Up = 12.623, Turn = 0, Scale = 1 },
		{ Model = "RopeGate", X = 28, Along = 107.495, Up = 4.823, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 28, Along = 120.473, Up = 2.802, Turn = 0, Scale = 1.15 },
		{ Model = "BarGate", X = -28, Along = 164.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = -28, Along = 179.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = -28, Along = 194.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = -28, Along = 218.79, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "StumpA", X = -21.25, Along = 241.63, Up = 4.686, Turn = -0.058, Scale = 0.955, Pitch = -0.194, Roll = -0.0569 },
		{ Model = "OldDrums", X = -17.875, Along = 254.59, Up = 5.318, Turn = 0.1772, Scale = 0.937, Pitch = 0.172, Roll = -0.197 },
		{ Model = "Vertebra", X = -16.188, Along = 267.926, Up = 5.603, Turn = -0.0387, Scale = 0.951, Pitch = -0.13, Roll = 0.107 },
		{ Model = "RunPillar", X = -4.5, Along = 170.9, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = 5.3, Along = 182.5, Up = 5.4, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -5.3, Along = 194.1, Up = 6.8, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = 5.3, Along = 205.7, Up = 8.2, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 222.4, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "OldDrums", X = 0, Along = 237.815, Up = 7.826, Turn = 0.0646, Scale = 0.994, Pitch = -0.134, Roll = -0.0978 },
		{ Model = "Hand", X = 0, Along = 250.899, Up = 7.22, Turn = -0.0134, Scale = 0.915, Pitch = -0.115, Roll = -0.12 },
		{ Model = "Vertebra", X = 0, Along = 264.041, Up = 6.772, Turn = -0.1672, Scale = 1.003, Pitch = -0.184, Roll = -0.0351 },
		{ Model = "StumpA", X = 28, Along = 166.19, Up = 4.8, Turn = 0.2103, Scale = 1.011, Pitch = 0.206, Roll = 0.0627 },
		{ Model = "Drums", X = 28, Along = 173.324, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = 28, Along = 197.704, Up = 12.7, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 223.904, Up = 3.7, Turn = -0.1742, Scale = 0.973, Pitch = -0.129, Roll = -0.106 },
		{ Model = "Slab", X = 24.625, Along = 238.566, Up = 3.986, Turn = -0.1958, Scale = 0.943, Pitch = 0.165, Roll = -0.0324 },
		{ Model = "OldDrums", X = 19.562, Along = 251.366, Up = 5.256, Turn = -0.1104, Scale = 0.982, Pitch = -0.171, Roll = -0.0187 },
		{ Model = "Drums", X = 17.031, Along = 264.519, Up = 6.678, Turn = 0.1939, Scale = 0.912, Pitch = -0.123, Roll = 0.19 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 9
		{ Model = "Vertebra", X = -26, Along = 7, Up = 0.63, Turn = -0.0582, Scale = 0.897, Pitch = 0.158, Roll = 0.153 },
		{ Model = "RunLong", X = -23.5, Along = 24.499, Up = 0.63, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 42.477, Up = 1.13, Turn = 0, Scale = 1.12 },
		{ Model = "OldStump", X = -28, Along = 57.817, Up = 1.229, Turn = 0.0399, Scale = 0.991, Pitch = -0.201, Roll = 0.0173 },
		{ Model = "Drums", X = -28, Along = 64.394, Up = 7.529, Turn = 0, Scale = 1.2 },
		{ Model = "SpineSlide", X = -28, Along = 88.974, Up = 9.129, Turn = 0, Scale = 1 },
		{ Model = "StumpA", X = -28, Along = 115.774, Up = 0.129, Turn = 0.0653, Scale = 1.022, Pitch = -0.123, Roll = 0.0114 },
		{ Model = "Vertebra", X = -28, Along = 130.442, Up = 1.649, Turn = 0.0638, Scale = 0.938, Pitch = -0.235, Roll = 0.124 },
		{ Model = "Drums", X = 0, Along = 9.6, Up = 1.215, Turn = 0.054, Scale = 0.959, Pitch = 0.129, Roll = 0.0877 },
		{ Model = "RunBlade", X = 4.5, Along = 18.981, Up = 1.215, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -5.3, Along = 30.581, Up = 2.615, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = 5.3, Along = 42.181, Up = 4.015, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -5.3, Along = 53.781, Up = 5.415, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 70.481, Up = 4.815, Turn = 0, Scale = 1.42 },
		{ Model = "Hand", X = 0, Along = 86.096, Up = 5.957, Turn = 0.0279, Scale = 0.922, Pitch = 0.243, Roll = -0.191 },
		{ Model = "RunLong", X = 4.5, Along = 103.477, Up = 5.957, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 121.455, Up = 6.457, Turn = 0, Scale = 1.12 },
		{ Model = "Drums", X = 13, Along = 7.6, Up = 0.042, Turn = 0.2023, Scale = 0.958, Pitch = 0.137, Roll = -0.0207 },
		{ Model = "Blade", X = 22, Along = 17.878, Up = 0.977, Turn = 0.0561, Scale = 0.894, Pitch = 0.185, Roll = -0.0399 },
		{ Model = "StumpA", X = 28, Along = 31.149, Up = 1.501, Turn = -0.0444, Scale = 1.014, Pitch = -0.172, Roll = -0.193 },
		{ Model = "PegBone", X = 23.6, Along = 44.392, Up = 2.275, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 32.4, Along = 55.092, Up = 3.234, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = 23.6, Along = 65.192, Up = 3.935, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 32.4, Along = 75.592, Up = 5.155, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = 23.6, Along = 86.092, Up = 5.667, Turn = 3.142, Scale = 1 },
		{ Model = "Drums", X = 28, Along = 98.992, Up = 3.767, Turn = -0.1475, Scale = 0.942, Pitch = -0.14, Roll = 0.203 },
		{ Model = "Vertebra", X = 28, Along = 113.124, Up = 3.946, Turn = -0.0787, Scale = 0.986, Pitch = 0.161, Roll = -0.132 },
		{ Model = "Capital", X = 28, Along = 127.437, Up = 4.127, Turn = 0.0414, Scale = 0.996, Pitch = 0.213, Roll = -0.137 },
		{ Model = "RunBlade", X = -23.5, Along = 161.19, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -33.3, Along = 172.79, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunBlade", X = -22.7, Along = 184.39, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "RunPillar", X = -33.3, Along = 195.99, Up = 8.2, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 212.69, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "Vertebra", X = -24.625, Along = 228.405, Up = 6.953, Turn = 0.0745, Scale = 0.962, Pitch = 0.194, Roll = 0.238 },
		{ Model = "Toppled", X = -22.094, Along = 246.154, Up = 7.514, Turn = -0.1101, Scale = 0.996, Pitch = 0.13 },
		{ Model = "Broken", X = -18.009, Along = 264.851, Up = 7.56, Turn = 0.0847, Scale = 0.983, Pitch = 0.14, Roll = 0.132 },
		{ Model = "PegBone", X = -4.4, Along = 174.5, Up = 5.043, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 185.4, Up = 5.855, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -4.4, Along = 195.9, Up = 6.831, Turn = 3.142, Scale = 1 },
		{ Model = "PegRibs", X = 4.4, Along = 206.5, Up = 8.119, Turn = 0, Scale = 1 },
		{ Model = "PegBone", X = -4.4, Along = 216.7, Up = 9.17, Turn = 3.142, Scale = 1 },
		{ Model = "Drums", X = 0, Along = 230.3, Up = 7.27, Turn = -0.0378, Scale = 1.03, Pitch = -0.135, Roll = -0.0605 },
		{ Model = "OldToppled", X = 0, Along = 248.487, Up = 6.563, Turn = 0.0563, Scale = 0.92, Pitch = -0.221 },
		{ Model = "Capital", X = -0.134, Along = 266.433, Up = 6.682, Turn = -0.059, Scale = 0.923, Pitch = 0.142, Roll = 0.0689 },
		{ Model = "BarGate", X = 28, Along = 164.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 28, Along = 179.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 28, Along = 194.59, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 28, Along = 218.79, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "OldToppled", X = 21.25, Along = 244.83, Up = 4.532, Turn = -0.1648, Scale = 0.955, Pitch = -0.14 },
		{ Model = "Hip", X = 18.286, Along = 265.115, Up = 6.428, Turn = -0.0966, Scale = 1.031, Pitch = 0.236, Roll = -0.197 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 10
		{ Model = "Vertebra", X = -26, Along = 7.9, Up = 0.719, Turn = 0.1144, Scale = 0.999, Pitch = -0.169, Roll = 0.145 },
		{ Model = "RunLong", X = -23.5, Along = 25.947, Up = 0.719, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 44.147, Up = 1.219, Turn = 0, Scale = 1.12 },
		{ Model = "RunBlade", X = -32.5, Along = 54.387, Up = 1.219, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = -22.7, Along = 65.987, Up = 2.619, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -33.3, Along = 77.587, Up = 4.019, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = -22.7, Along = 89.187, Up = 5.419, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = -28, Along = 105.887, Up = 4.819, Turn = 0, Scale = 1.42 },
		{ Model = "OldToppled", X = -28, Along = 125.502, Up = 5.645, Turn = -0.1968, Scale = 0.904, Pitch = 0.2 },
		{ Model = "StumpA", X = 0, Along = 10.4, Up = 0.882, Turn = 0.2037, Scale = 0.928, Pitch = 0.205, Roll = 0.0944 },
		{ Model = "RunBlade", X = -4.5, Along = 19.877, Up = 0.882, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 31.477, Up = 2.282, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 43.077, Up = 3.682, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 54.677, Up = 5.082, Turn = 0, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 71.377, Up = 4.482, Turn = 0, Scale = 1.42 },
		{ Model = "Femur", X = 0, Along = 92.092, Up = 3.881, Turn = -0.0416, Scale = 0.9, Pitch = -0.241 },
		{ Model = "Spine", X = -1.817, Along = 114.978, Up = 0.248, Turn = 0.0024, Scale = 0.982, Pitch = -0.153 },
		{ Model = "OldDrums", X = -1.976, Along = 133.817, Up = 1.161, Turn = 0.0416, Scale = 0.917, Pitch = 0.223, Roll = -0.0629 },
		{ Model = "StumpA", X = 2.154, Along = 147.701, Up = 1.595, Turn = -0.1197, Scale = 0.931, Pitch = 0.238, Roll = -0.0951 },
		{ Model = "Capital", X = 13, Along = 8.8, Up = 0.73, Turn = -0.1635, Scale = 0.994, Pitch = -0.165, Roll = -0.213 },
		{ Model = "Drums", X = 22, Along = 20.531, Up = 1.023, Turn = 0.2031, Scale = 1.017, Pitch = -0.239, Roll = 0.149 },
		{ Model = "Pillar", X = 28, Along = 34.28, Up = 1.29, Turn = -0.1396, Scale = 0.979, Pitch = -0.197, Roll = 0.0875 },
		{ Model = "BarGate", X = 28, Along = 47.804, Up = 1.29, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 28, Along = 62.804, Up = 1.29, Turn = 0, Scale = 1 },
		{ Model = "BarGate", X = 28, Along = 77.804, Up = 1.29, Turn = 0, Scale = 1 },
		{ Model = "Hump", X = 28, Along = 102.004, Up = -0.088, Turn = 0, Scale = 1.2 },
		{ Model = "Capital", X = 28, Along = 127.344, Up = 2.781, Turn = -0.1689, Scale = 0.984, Pitch = -0.147 },
		{ Model = "PegBone", X = -23.6, Along = 164.79, Up = 4.875, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -32.4, Along = 175.69, Up = 6.274, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = -23.6, Along = 186.99, Up = 6.786, Turn = 0, Scale = 1 },
		{ Model = "PegRibs", X = -32.4, Along = 197.59, Up = 7.962, Turn = 3.142, Scale = 1 },
		{ Model = "PegBone", X = -23.6, Along = 208.69, Up = 9.125, Turn = 0, Scale = 1 },
		{ Model = "StumpA", X = -28, Along = 222.69, Up = 7.225, Turn = -0.2046, Scale = 0.992, Pitch = -0.234, Roll = -0.112 },
		{ Model = "Broken", X = -24.625, Along = 237.365, Up = 7.545, Turn = -0.0657, Scale = 1.008, Pitch = 0.132, Roll = 0.0806 },
		{ Model = "BrokenRed", X = -19.562, Along = 251.452, Up = 6.819, Turn = 0.0652, Scale = 0.964, Pitch = 0.163, Roll = 0.206 },
		{ Model = "Capital", X = -17.031, Along = 266.131, Up = 6.509, Turn = -0.039, Scale = 0.99, Pitch = -0.165, Roll = 0.216 },
		{ Model = "RunPillar", X = 4.5, Along = 170.9, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 182.5, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunPillar", X = 5.3, Along = 194.1, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "RunBlade", X = -5.3, Along = 205.7, Up = 8.2, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 0, Along = 222.4, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "Slab", X = 0, Along = 238.815, Up = 7.917, Turn = -0.0841, Scale = 0.899, Pitch = 0.21, Roll = 0.0417 },
		{ Model = "OldDrums", X = 0, Along = 253.961, Up = 7.532, Turn = 0.0611, Scale = 0.906, Pitch = 0.232, Roll = 0.0664 },
		{ Model = "Drums", X = 0, Along = 267.717, Up = 7.063, Turn = -0.0931, Scale = 1.014, Pitch = 0.145, Roll = 0.0763 },
		{ Model = "RunLong", X = 23.5, Along = 169.99, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Capital", X = 28, Along = 188.29, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Broken", X = 25.75, Along = 204.23, Up = 5.323, Turn = 0.1026, Scale = 0.932, Pitch = 0.183, Roll = -0.151 },
		{ Model = "Slab", X = 23.5, Along = 219.077, Up = 6.081, Turn = -0.0963, Scale = 1.018, Pitch = -0.19, Roll = 0.146 },
		{ Model = "OldToppled", X = 21.25, Along = 237.44, Up = 5.117, Turn = 0.045, Scale = 0.909, Pitch = -0.14 },
		{ Model = "OldDrums", X = 17.768, Along = 254.288, Up = 5.396, Turn = 0.1634, Scale = 0.892, Pitch = 0.171, Roll = -0.258 },
		{ Model = "OldStump", X = 16.134, Along = 267.407, Up = 6.624, Turn = 0.1195, Scale = 0.999, Pitch = -0.171, Roll = -0.0741 },
		{ Model = "Toppled", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Toppled", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Beam", X = -13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Beam", X = 13.2, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
} :: { { Step } }

-- The ropes to slide down in each stage: both ends, as X, Up and Along from the start.
DuneData.Ropes = {
	{  },
	{  },
	{  },
	{ { V(28, 18.854, 68.879), V(28, 11.054, 105.05) } },
	{  },
	{ { V(-28, 18.995, 42.748), V(-28, 11.195, 80.692) } },
	{  },
	{ { V(28, 19.923, 67.773), V(28, 12.123, 107.5) } },
	{  },
	{  },
} :: { { { Vector3 } } }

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
