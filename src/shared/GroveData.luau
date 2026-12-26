--!strict
-- Where everything in the dome village of World 3 stands. Written by scene.py, from Crisp1237's Blender file: don't edit it by hand.
-- Studs from the middle of the island's front edge: X to the side, Along the course, Up from the start.

local V, CF = Vector3.new, CFrame.new

export type Step = { Model: string, X: number, Along: number, Up: number, Turn: number, Scale: number, Pitch: number?, Roll: number? } -- Pitch lifts its far end, and Roll its left side

local GroveData = {}

GroveData.Start = V(0, 60, -25) -- the middle of an island's front edge
-- Simulation/Parkour works as far as the course of DuneData goes, so keep this one as long.
GroveData.Finish = { Along = 276, Up = 7, Length = 40 }
GroveData.Hub = { Along = 147, Up = 4 }

-- Size is the model's own size, and Middle is where its middle is from the point it stands on.
GroveData.Models = {
	BarTrees = { Size = V(24.294, 68.348, 8.3123), Middle = V(0.060874, -11.856, 0.011175) },
	BarTreesInk = { Size = V(24.571, 68.593, 8.5934), Middle = V(0.065177, -11.831, 0.011175) },
	CliffA = { Size = V(99.457, 84.108, 70.449), Middle = V(1.7001, 15.13, 4.2392) },
	CliffAInk = { Size = V(100.11, 84.55, 71.104), Middle = V(1.6918, 15.232, 4.2476) },
	CliffB = { Size = V(77.619, 101.5, 52.164), Middle = V(1.2162, 26.435, 1.8997) },
	CliffBInk = { Size = V(78.286, 101.9, 52.833), Middle = V(1.2109, 26.558, 1.8942) },
	CliffC = { Size = V(130.36, 66.268, 89.994), Middle = V(4.1138, 10.05, 2.4807) },
	CliffCInk = { Size = V(131.03, 66.778, 90.657), Middle = V(4.1096, 10.118, 2.4731) },
	CloudA = { Size = V(128.02, 17.526, 12.823), Middle = V(2.0004, 4.6876, -0.45007) },
	CloudAInk = { Size = V(128.65, 18.423, 13.708), Middle = V(1.9994, 4.6864, -0.45007) },
	CloudB = { Size = V(128.02, 17.76, 12.826), Middle = V(2.0004, 4.8048, -0.23746) },
	CloudBInk = { Size = V(128.65, 18.658, 13.711), Middle = V(1.9994, 4.8035, -0.23746) },
	DomeM = { Size = V(21.243, 49.131, 20.254), Middle = V(-0.16935, -22.786, 0.07109) },
	DomeMInk = { Size = V(21.57, 49.32, 20.59), Middle = V(-0.17577, -22.72, 0.069873) },
	DomeP = { Size = V(13.203, 47.48, 14.913), Middle = V(0.30166, -22.554, 0.11837) },
	DomePInk = { Size = V(13.528, 47.663, 15.249), Middle = V(0.2943, -22.485, 0.11776) },
	DomeS = { Size = V(16.345, 46.403, 16.297), Middle = V(0.12466, -21.853, -0.19594) },
	DomeSInk = { Size = V(16.669, 46.59, 16.637), Middle = V(0.12496, -21.787, -0.19594) },
	Falls = { Size = V(121.97, 90.591, 80.752), Middle = V(-0.75609, 18.009, -11.451) },
	FallsInk = { Size = V(122.62, 91.033, 81.424), Middle = V(-0.75515, 18.126, -11.453) },
	FarCliffs = { Size = V(826.12, 114.55, 926.29), Middle = V(-1.0604, 37.275, -75.393) },
	Finish = { Size = V(53.588, 54.602, 48.738), Middle = V(0.3872, -18.699, -19.87) },
	FinishInk = { Size = V(54.023, 54.79, 49.176), Middle = V(0.38615, -18.61, -19.87) },
	Grass = { Size = V(20.732, 4.0325, 21.319), Middle = V(0.27717, 1.3199, -0.12481) },
	GrassSlide = { Size = V(9.1753, 45.286, 23.238), Middle = V(-0.094563, -22.5, -0.02087) },
	GrassSlideInk = { Size = V(9.4926, 45.449, 23.573), Middle = V(-0.10546, -22.433, -0.022396) },
	GreatHouse = { Size = V(43.356, 52.942, 44.386), Middle = V(-0.32172, -22.693, -2.4305) },
	GreatHouseInk = { Size = V(43.793, 53.214, 44.796), Middle = V(-0.32283, -22.615, -2.4312) },
	GreenSky = { Size = V(1599, 924.66, 1599), Middle = V(0, 337.18, 0) },
	HomeMesa = { Size = V(126.51, 46.036, 111.71), Middle = V(-0.15029, -22.982, 43.545) },
	HomeMesaInk = { Size = V(127.09, 46.333, 112.3), Middle = V(-0.15363, -22.831, 43.546) },
	HomeRail = { Size = V(96.476, 3.65, 82.168), Middle = V(0, 1.625, 45.124) },
	HomeRailInk = { Size = V(96.632, 3.8117, 82.34), Middle = V(0, 1.6431, 45.112) },
	House = { Size = V(25.2, 15.736, 25.2), Middle = V(0, 7.3678, 0) },
	HouseInk = { Size = V(25.549, 16.126, 25.549), Middle = V(0, 7.3983, 0) },
	HouseLong = { Size = V(37.8, 14.915, 18.127), Middle = V(-0.1, 6.9575, 0) },
	HouseLongInk = { Size = V(37.475, 15.164, 18.586), Middle = V(-0.1, 7.061, 0) },
	HouseTall = { Size = V(31.5, 28.319, 31.5), Middle = V(0, 13.659, 0) },
	HouseTallInk = { Size = V(31.937, 28.807, 31.937), Middle = V(0, 13.698, 0) },
	LandFar = { Size = V(1800, 91.747, 2000), Middle = V(0, -4.1263, -300) },
	LandNear = { Size = V(340, 33.645, 540), Middle = V(0, -17.178, -150) },
	Log = { Size = V(9.1876, 49.615, 17.806), Middle = V(0.47772, -22.101, -0.14673) },
	LogInk = { Size = V(9.5083, 49.797, 18.146), Middle = V(0.48738, -22.027, -0.14678) },
	LongHouse = { Size = V(14.551, 49.273, 23.5), Middle = V(-0.41549, -22.673, 0.41448) },
	LongHouseInk = { Size = V(14.888, 49.447, 23.827), Middle = V(-0.41738, -22.607, 0.40868) },
	Mesa = { Size = V(11.852, 48.19, 12.328), Middle = V(0.36757, -22.994, 0.039232) },
	MesaB = { Size = V(9.7827, 49.217, 9.3173), Middle = V(-0.081172, -23.508, -0.034202) },
	MesaBInk = { Size = V(10.097, 49.356, 9.6306), Middle = V(-0.078158, -23.454, -0.032288) },
	MesaInk = { Size = V(12.185, 48.328, 12.667), Middle = V(0.36689, -22.94, 0.039217) },
	MesaTall = { Size = V(9.3932, 46.307, 9.8692), Middle = V(-0.020271, -23.128, 0.078834) },
	MesaTallInk = { Size = V(9.7074, 46.495, 10.208), Middle = V(-0.013277, -23.052, 0.079157) },
	PegBranch = { Size = V(19.711, 81.599, 17.994), Middle = V(6.1937, -5.2303, 0.15898) },
	PegBranchInk = { Size = V(20.039, 81.877, 18.312), Middle = V(6.1917, -5.2019, 0.15898) },
	PegDisc = { Size = V(15.41, 82.619, 9.8808), Middle = V(4.2049, -7.5828, -0.0072963) },
	PegDiscInk = { Size = V(15.692, 82.799, 10.205), Middle = V(4.2216, -7.5072, -0.014586) },
	Planet = { Size = V(40, 40, 39.976), Middle = V(0, 0, 0) },
	PlanetInk = { Size = V(40.6, 40.6, 40.575), Middle = V(0, 0, 0) },
	RedPlanet = { Size = V(12, 12, 12), Middle = V(0, 0, 0) },
	RedPlanetInk = { Size = V(12.32, 12.319, 12.32), Middle = V(0, 0, 0) },
	RockArch = { Size = V(8.3937, 47.94, 19.006), Middle = V(-0.16387, -21.869, -0.044294) },
	RockArchInk = { Size = V(8.7173, 48.082, 19.337), Middle = V(-0.17149, -21.814, -0.04642) },
	RockStairs = { Size = V(8.6262, 49.866, 19.201), Middle = V(-0.11755, -20.708, -0.038088) },
	RockStairsInk = { Size = V(8.9382, 50.05, 19.533), Middle = V(-0.13087, -20.63, -0.038282) },
	Rocks = { Size = V(19.296, 11.315, 13.799), Middle = V(1.2752, 3.0367, 0.18846) },
	RocksInk = { Size = V(19.634, 11.621, 14.14), Middle = V(1.2792, 3.0404, 0.18588) },
	RopeTrees = { Size = V(20.149, 61.523, 6.3665), Middle = V(0.057941, -15.253, -0.43585) },
	RopeTreesInk = { Size = V(20.426, 61.768, 6.6476), Middle = V(0.062244, -15.228, -0.43585) },
	RunCliff = { Size = V(10.875, 67.446, 22.027), Middle = V(1.5546, -14.975, -0.26918) },
	RunCliffInk = { Size = V(11.267, 67.587, 22.415), Middle = V(1.5508, -14.93, -0.26698) },
	RunHull = { Size = V(10.667, 64.559, 24.328), Middle = V(1.8916, -11.668, 0.73375) },
	RunHullInk = { Size = V(11.034, 64.762, 24.702), Middle = V(1.8922, -11.586, 0.73614) },
	RunLong = { Size = V(10.331, 75.244, 35.424), Middle = V(1.7942, -10.201, -0.014078) },
	RunLongInk = { Size = V(10.712, 75.457, 35.811), Middle = V(1.7861, -10.113, -0.0084972) },
	Saucer = { Size = V(10.004, 46.07, 8.6716), Middle = V(0, -22.965, 0) },
	SaucerInk = { Size = V(10.299, 46.294, 9.0076), Middle = V(0, -22.962, 0) },
	Slab = { Size = V(8.8381, 48.225, 8.4621), Middle = V(-0.39131, -23.388, 0.12241) },
	SlabB = { Size = V(7.6469, 47.664, 7.6691), Middle = V(-0.12342, -22.995, 0.032188) },
	SlabBInk = { Size = V(7.9628, 47.846, 7.9972), Middle = V(-0.13465, -22.916, 0.0354) },
	SlabInk = { Size = V(9.1612, 48.413, 8.796), Middle = V(-0.39869, -23.312, 0.12218) },
	Spire = { Size = V(68.248, 140.25, 50.856), Middle = V(5.3138, 41.899, -0.21997) },
	SpireInk = { Size = V(69.027, 140.75, 51.624), Middle = V(5.3079, 42.05, -0.21788) },
	TreeA = { Size = V(13.908, 44.576, 13.816), Middle = V(-0.12123, 18.173, 0.23057) },
	TreeAInk = { Size = V(14.348, 44.925, 14.256), Middle = V(-0.12123, 18.213, 0.23057) },
	TreeB = { Size = V(12.249, 55.827, 12.118), Middle = V(0.091386, 23.813, 0.090661) },
	TreeBInk = { Size = V(12.689, 56.182, 12.558), Middle = V(0.091386, 23.849, 0.090661) },
	TreeC = { Size = V(10.753, 33.069, 10.798), Middle = V(-0.16616, 12.465, -0.092016) },
	TreeCInk = { Size = V(11.193, 33.414, 11.238), Middle = V(-0.16616, 12.507, -0.092016) },
	TreeTop = { Size = V(8.9321, 45.912, 8.9637), Middle = V(-0.00012231, -23.091, -0.048687) },
	TreeTopB = { Size = V(7.7945, 45.923, 7.8809), Middle = V(0.098541, -23.079, 0.016258) },
	TreeTopBInk = { Size = V(8.0897, 46.177, 8.1807), Middle = V(0.10313, -23.049, 0.016258) },
	TreeTopInk = { Size = V(9.2274, 46.165, 9.2636), Middle = V(0.0044682, -23.06, -0.048687) },
	Trees = { Size = V(25.557, 47.382, 21.751), Middle = V(0.84111, 19.644, 1.9381) },
	TreesInk = { Size = V(25.962, 47.717, 22.151), Middle = V(0.8339, 19.686, 1.9284) },
	Water = { Size = V(1800, 0.01, 1800), Middle = V(0, -27, -150) },
	WaterLines = { Size = V(101.31, 0.01, 524.14), Middle = V(2.4141, -26.88, -161.34) },
} :: { [string]: { Size: Vector3, Middle: Vector3 } }

-- The simple invisible shapes that players stand on: shape, size and place. Cylinders are upright.
GroveData.Solids = {
	Mesa = {
		{ "Cylinder", V(7, 3, 7), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	MesaB = {
		{ "Cylinder", V(5.8, 3, 5.8), CF(0, -1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	MesaTall = {
		{ "Cylinder", V(6.3, 9, 6.3), CF(0, -4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	DomeS = {
		{ "Ball", V(10, 10, 10), CF(0, -5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	DomeM = {
		{ "Ball", V(13.2, 13.2, 13.2), CF(0, -6.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	DomeP = {
		{ "Ball", V(8.8, 8.8, 8.8), CF(0, -4.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Saucer = {
		{ "Cylinder", V(7.1, 1.5, 7.1), CF(0, -0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	TreeTop = {
		{ "Ball", V(9.212, 9.212, 9.212), CF(0, -4.606, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	TreeTopB = {
		{ "Ball", V(8.036, 8.036, 8.036), CF(0, -4.018, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	Slab = {
		{ "Cylinder", V(7.056, 2.4, 7.056), CF(-0.22792, -1.1725, 0.11501, 0.98163, 0.18993, 0.01829, -0.19081, 0.97711, 0.09408, 0, -0.09585, 0.9954) },
	},
	SlabB = {
		{ "Cylinder", V(6.468, 2.4, 6.468), CF(0.28814, -1.1557, -0.14624, 0.9703, -0.24012, 0.02948, 0.24192, 0.96306, -0.11825, 0, 0.12187, 0.99255) },
	},
	Log = {
		{ "Block", V(2.6, 1.8, 13.6), CF(0, -0.9, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RockArch = {
		{ "Block", V(3, 1.6, 2.0294), CF(0, -0.41204, 5.2964, 1, 0, 0, 0, 0.9252, -0.37948, 0, 0.37948, 0.9252) },
		{ "Block", V(3, 1.6, 1.9673), CF(0, 0.12289, 3.7751, 1, 0, 0, 0, 0.95966, -0.28115, 0, 0.28115, 0.95966) },
		{ "Block", V(3, 1.6, 1.9245), CF(0, 0.47771, 2.2615, 1, 0, 0, 0, 0.9849, -0.17313, 0, 0.17313, 0.9849) },
		{ "Block", V(3, 1.6, 1.9027), CF(0, 0.65449, 0.75321, 1, 0, 0, 0, 0.99829, -0.05849, 0, 0.05849, 0.99829) },
		{ "Block", V(3, 1.6, 1.9027), CF(0, 0.65449, -0.75321, 1, 0, 0, 0, 0.99829, 0.05849, 0, -0.05849, 0.99829) },
		{ "Block", V(3, 1.6, 1.9245), CF(0, 0.47771, -2.2615, 1, 0, 0, 0, 0.9849, 0.17313, 0, -0.17313, 0.9849) },
		{ "Block", V(3, 1.6, 1.9673), CF(0, 0.12289, -3.7751, 1, 0, 0, 0, 0.95966, 0.28115, 0, -0.28115, 0.95966) },
		{ "Block", V(3, 1.6, 2.0294), CF(0, -0.41204, -5.2964, 1, 0, 0, 0, 0.9252, 0.37948, 0, -0.37948, 0.9252) },
	},
	RockStairs = {
		{ "Cylinder", V(5.044, 3, 5.044), CF(-0.7, -1.5, 5.8, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.753, 3, 4.753), CF(0.9, -0.1, 1.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(4.85, 3, 4.85), CF(-0.6, 1.3, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(5.238, 3, 5.238), CF(0.6, 2.7, -5.9, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	LongHouse = {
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
	GrassSlide = {
		{ "Block", V(5, 1.6, 2.3515), CF(0, -1.0084, 10.178, 1, 0, 0, 0, 0.97488, 0.22274, 0, -0.22274, 0.97488) },
		{ "Block", V(5, 1.6, 2.3723), CF(0, -1.5004, 8.2095, 1, 0, 0, 0, 0.96509, 0.26191, 0, -0.26191, 0.96509) },
		{ "Block", V(5, 1.6, 2.4148), CF(0, -2.0999, 6.2599, 1, 0, 0, 0, 0.94573, 0.32494, 0, -0.32494, 0.94573) },
		{ "Block", V(5, 1.6, 2.4709), CF(0, -2.8461, 4.3111, 1, 0, 0, 0, 0.92127, 0.38892, 0, -0.38892, 0.92127) },
		{ "Block", V(5, 1.6, 2.5203), CF(0, -3.734, 2.3474, 1, 0, 0, 0, 0.90077, 0.4343, 0, -0.4343, 0.90077) },
		{ "Block", V(5, 1.6, 2.5401), CF(0, -4.7142, 0.36034, 1, 0, 0, 0, 0.89281, 0.45043, 0, -0.45043, 0.89281) },
		{ "Block", V(5, 1.6, 2.5203), CF(0, -5.7073, -1.6526, 1, 0, 0, 0, 0.90077, 0.4343, 0, -0.4343, 0.90077) },
		{ "Block", V(5, 1.6, 2.4709), CF(0, -6.628, -3.6889, 1, 0, 0, 0, 0.92127, 0.38892, 0, -0.38892, 0.92127) },
		{ "Block", V(5, 1.6, 2.4148), CF(0, -7.4133, -5.7401, 1, 0, 0, 0, 0.94573, 0.32494, 0, -0.32494, 0.94573) },
		{ "Block", V(5, 1.6, 2.3723), CF(0, -8.0437, -7.7905, 1, 0, 0, 0, 0.96509, 0.26191, 0, -0.26191, 0.96509) },
		{ "Block", V(5, 1.6, 2.3515), CF(0, -8.5514, -9.8218, 1, 0, 0, 0, 0.97488, 0.22274, 0, -0.22274, 0.97488) },
	},
	RunCliff = {
		{ "Block", V(1.7, 33, 15.4), CF(0.85, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RunHull = {
		{ "Block", V(1.7, 32, 15.2), CF(0.85, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RunLong = {
		{ "Block", V(1.7, 30, 32), CF(0.85, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	PegBranch = {
		{ "Cylinder", V(6.4, 60, 6.4), CF(6.6, -9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(6.4, 1.4, 6.4), CF(-0.2, -0.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	PegDisc = {
		{ "Cylinder", V(6.8, 56, 6.8), CF(6.8, -8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Cylinder", V(6.5, 1.4, 6.5), CF(0, -0.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	BarTrees = {
		{ "Block", V(2, 56, 2), CF(-7.8, -20, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2, 56, 2), CF(7.8, -20, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	RopeTrees = {
		{ "Block", V(2.4, 55.6, 2.4), CF(-6.6, -18.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Block", V(2.4, 54.2, 2.4), CF(6.6, -18.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
	GreatHouse = {
		{ "Ball", V(27, 27, 27), CF(0, -11.5, -2.5, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Ball", V(8.8, 8.8, 8.8), CF(0, -4.5, 13.5, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "Ball", V(8.8, 8.8, 8.8), CF(0, -4.5, -18.6, 1, 0, 0, 0, 1, 0, 0, 0, 1) },
	},
} :: { [string]: { any } }

-- The steps of each stage. The start, the biggest house in the middle and the finish are the same in all.
GroveData.Stages = {
	{ -- Stage 1
		{ Model = "Mesa", X = -26, Along = 5.9, Up = 0.321, Turn = 0.0989, Scale = 1.037, Pitch = -0.068, Roll = -0.0374 },
		{ Model = "PegBranch", X = -32.4, Along = 16.567, Up = 1.635, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = -23.6, Along = 24.467, Up = 2.408, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -32.4, Along = 32.167, Up = 3.511, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = -23.6, Along = 40.267, Up = 4.444, Turn = 0, Scale = 1 },
		{ Model = "DomeS", X = -28, Along = 52.067, Up = 2.645, Turn = -0.1189, Scale = 1.014, Pitch = -0.0986, Roll = -0.0681 },
		{ Model = "TreeTopB", X = -27.991, Along = 64.034, Up = 3.462, Turn = -0.1492, Scale = 1.102, Pitch = -0.0555, Roll = -0.0562 },
		{ Model = "DomeM", X = -27.984, Along = 76.65, Up = 4.08, Turn = 0.0228, Scale = 1.107, Pitch = 0.066, Roll = 0.0359 },
		{ Model = "TreeTop", X = -27.994, Along = 89.818, Up = 3.6, Turn = -0.2082, Scale = 1.061, Pitch = -0.088, Roll = 0.042 },
		{ Model = "DomeP", X = -28.005, Along = 101.994, Up = 4.169, Turn = -0.1677, Scale = 1.042, Pitch = 0.0572, Roll = -0.0686 },
		{ Model = "DomeS", X = -27.994, Along = 114.008, Up = 3.943, Turn = 0.0247, Scale = 1.068, Pitch = 0.0849, Roll = 0.101 },
		{ Model = "Saucer", X = -28.008, Along = 126.562, Up = 4.188, Turn = 0.0381, Scale = 1.084, Pitch = -0.0612, Roll = 0.0031 },
		{ Model = "Mesa", X = 0, Along = 7.9, Up = 0.294, Turn = -0.1953, Scale = 1.006, Pitch = -0.0838, Roll = 0.0712 },
		{ Model = "MesaTall", X = 0, Along = 15.069, Up = 6.594, Turn = 0, Scale = 1.2 },
		{ Model = "GrassSlide", X = 0, Along = 37.649, Up = 8.194, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 62.349, Up = -0.806, Turn = 0.1768, Scale = 1.106, Pitch = 0.103, Roll = -0.0693 },
		{ Model = "DomeM", X = 0, Along = 76.143, Up = 0.395, Turn = 0.1471, Scale = 1.048, Pitch = 0.102, Roll = 0.0156 },
		{ Model = "DomeP", X = -0.005, Along = 89.422, Up = 1.653, Turn = -0.2185, Scale = 1.054, Pitch = -0.0752, Roll = 0.0579 },
		{ Model = "MesaB", X = -0.01, Along = 101.044, Up = 2.264, Turn = -0.0674, Scale = 1.022, Pitch = 0.061, Roll = -0.0557 },
		{ Model = "Log", X = -0.005, Along = 118.152, Up = 3.136, Turn = 0.1857, Scale = 1.14, Pitch = 0.0816 },
		{ Model = "Saucer", X = 13, Along = 5.5, Up = 0.383, Turn = -0.1386, Scale = 1.068, Pitch = -0.062, Roll = -0.0597 },
		{ Model = "DomeS", X = 22, Along = 14.571, Up = 1.37, Turn = -0.1547, Scale = 1.081, Pitch = 0.0576, Roll = -0.076 },
		{ Model = "Mesa", X = 28, Along = 25.553, Up = 2.092, Turn = -0.0733, Scale = 1.039, Pitch = 0.103, Roll = 0.1 },
		{ Model = "RunCliff", X = 23.5, Along = 35.426, Up = 2.092, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 33.3, Along = 47.026, Up = 3.492, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = 22.7, Along = 58.626, Up = 4.892, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 75.326, Up = 4.492, Turn = 0, Scale = 1.42 },
		{ Model = "Slab", X = 26.78, Along = 90.641, Up = 3.589, Turn = 0.2157, Scale = 1.133, Pitch = -0.0575, Roll = 0.0584 },
		{ Model = "MesaB", X = 29.84, Along = 103.712, Up = 3.084, Turn = -0.0962, Scale = 1.073, Pitch = 0.0567, Roll = -0.0236 },
		{ Model = "Mesa", X = 26.622, Along = 116.355, Up = 3.706, Turn = 0.1996, Scale = 1.135, Pitch = -0.0939, Roll = -0.0883 },
		{ Model = "DomeP", X = 27.311, Along = 129.63, Up = 4.386, Turn = 0.1068, Scale = 1.023, Pitch = -0.0605, Roll = 0.0067 },
		{ Model = "BarTrees", X = -28, Along = 164.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = -28, Along = 179.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = -28, Along = 203.847, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "DomeS", X = -24.625, Along = 226.187, Up = 4.692, Turn = -0.1905, Scale = 1.016, Pitch = 0.0585, Roll = -0.0302 },
		{ Model = "Saucer", X = -22.088, Along = 238.991, Up = 4.999, Turn = -0.0836, Scale = 1.054, Pitch = 0.0868, Roll = 0.0072 },
		{ Model = "DomeP", X = -18.294, Along = 250.816, Up = 5.603, Turn = 0.1079, Scale = 1.037, Pitch = -0.0918, Roll = 0.0679 },
		{ Model = "Mesa", X = -16.403, Along = 263.888, Up = 5.717, Turn = 0.0802, Scale = 1.036, Pitch = -0.0602, Roll = -0.0803 },
		{ Model = "Saucer", X = 0, Along = 178.3, Up = 4.5, Turn = -0.1145, Scale = 1.113, Pitch = 0.0566, Roll = -0.0968 },
		{ Model = "RunLong", X = -4.5, Along = 194.817, Up = 4.5, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 210.617, Up = 5, Turn = 0, Scale = 1.12 },
		{ Model = "DomeP", X = 0, Along = 223.357, Up = 6.452, Turn = -0.1995, Scale = 1.027, Pitch = -0.0584, Roll = -0.0199 },
		{ Model = "Slab", X = 0.902, Along = 236.112, Up = 7.484, Turn = -0.1321, Scale = 1.11, Pitch = 0.0734, Roll = 0.0464 },
		{ Model = "Log", X = -1.725, Along = 253.108, Up = 6.986, Turn = 0.1522, Scale = 1.039, Pitch = 0.0619 },
		{ Model = "DomeS", X = 2.488, Along = 267.942, Up = 6.679, Turn = 0.137, Scale = 1.044, Pitch = 0.0713, Roll = 0.103 },
		{ Model = "PegBranch", X = 23.6, Along = 162.447, Up = 5.261, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 170.147, Up = 6.535, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = 23.6, Along = 178.247, Up = 7.197, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 186.547, Up = 8.449, Turn = 0, Scale = 1 },
		{ Model = "DomeM", X = 28, Along = 199.147, Up = 6.675, Turn = -0.2105, Scale = 1.136, Pitch = 0.0892, Roll = -0.0616 },
		{ Model = "Mesa", X = 25.314, Along = 213.013, Up = 6.557, Turn = -0.0254, Scale = 1.062, Pitch = -0.0982, Roll = -0.0496 },
		{ Model = "DomeP", X = 22.611, Along = 225.258, Up = 7.231, Turn = -0.1407, Scale = 1.13, Pitch = -0.0821, Roll = 0.0099 },
		{ Model = "Saucer", X = 20.58, Along = 238.865, Up = 6.874, Turn = -0.1146, Scale = 1.097, Pitch = -0.0715, Roll = -0.0624 },
		{ Model = "DomeS", X = 17.54, Along = 252.23, Up = 7.187, Turn = -0.1087, Scale = 1.119, Pitch = -0.0927, Roll = 0.0332 },
		{ Model = "DomeP", X = 16.015, Along = 264.287, Up = 7.581, Turn = 0.193, Scale = 1.063, Pitch = -0.0759, Roll = -0.0908 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 2
		{ Model = "Saucer", X = -26, Along = 6.3, Up = 1.169, Turn = 0.2101, Scale = 1.068, Pitch = 0.0808, Roll = -0.117 },
		{ Model = "MesaTall", X = -28, Along = 13.571, Up = 7.469, Turn = 0, Scale = 1.2 },
		{ Model = "GrassSlide", X = -28, Along = 36.051, Up = 9.069, Turn = 0, Scale = 1 },
		{ Model = "DomeS", X = -28, Along = 60.451, Up = 0.284, Turn = -0.2167, Scale = 1.08, Pitch = 0.0629, Roll = -0.0821 },
		{ Model = "Slab", X = -26.301, Along = 73.93, Up = -1.268, Turn = -0.1596, Scale = 1.062, Pitch = 0.102, Roll = -0.113 },
		{ Model = "TreeTopB", X = -29.052, Along = 86.671, Up = -2.31, Turn = 0.0715, Scale = 0.994, Pitch = -0.0774, Roll = -0.121 },
		{ Model = "Mesa", X = -26.587, Along = 99.44, Up = -1.597, Turn = 0.1658, Scale = 1.111, Pitch = 0.093, Roll = 0.023 },
		{ Model = "DomeM", X = -27.294, Along = 113.44, Up = 0.621, Turn = 0.2136, Scale = 1.098, Pitch = 0.12, Roll = -0.0264 },
		{ Model = "Slab", X = -27.647, Along = 127.69, Up = 2.183, Turn = -0.0908, Scale = 1.037, Pitch = -0.116, Roll = 0.096 },
		{ Model = "Saucer", X = 0, Along = 8.3, Up = 1.16, Turn = 0.1894, Scale = 1.077, Pitch = -0.0858, Roll = 0.0256 },
		{ Model = "BarTrees", X = 0, Along = 21.8, Up = 1.16, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 0, Along = 36.8, Up = 1.16, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 0, Along = 61, Up = -0.218, Turn = 0, Scale = 1.2 },
		{ Model = "DomeM", X = 0, Along = 84.44, Up = 1.538, Turn = -0.0114, Scale = 1.056, Pitch = -0.102, Roll = 0.0443 },
		{ Model = "DomeS", X = -0.005, Along = 97.903, Up = 2.077, Turn = 0.1413, Scale = 1.041, Pitch = -0.0705, Roll = 0.0437 },
		{ Model = "DomeP", X = -0.006, Along = 109.55, Up = 3.352, Turn = -0.1564, Scale = 1.002, Pitch = 0.0825, Roll = 0.122 },
		{ Model = "TreeTop", X = -0.014, Along = 121.675, Up = 3.119, Turn = 0.0962, Scale = 0.99, Pitch = -0.117, Roll = 0.0727 },
		{ Model = "Saucer", X = 13, Along = 6.8, Up = 0.882, Turn = 0.2135, Scale = 1.108, Pitch = 0.107, Roll = -0.0673 },
		{ Model = "DomeS", X = 22, Along = 16.501, Up = 1.565, Turn = 0.1009, Scale = 1.079, Pitch = -0.109, Roll = -0.107 },
		{ Model = "DomeP", X = 28, Along = 26.947, Up = 1.767, Turn = 0.0932, Scale = 1.03, Pitch = -0.0985, Roll = -0.0923 },
		{ Model = "PegBranch", X = 23.6, Along = 38.204, Up = 2.086, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 46.304, Up = 2.6, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = 23.6, Along = 54.304, Up = 3.268, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 63.104, Up = 4.417, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 75.504, Up = 2.417, Turn = -0.1578, Scale = 1.065, Pitch = 0.106, Roll = 0.0204 },
		{ Model = "Mesa", X = 28, Along = 89.765, Up = 2.917, Turn = 0, Scale = 1.12 },
		{ Model = "MesaTall", X = 28, Along = 97.293, Up = 9.217, Turn = 0, Scale = 1.2 },
		{ Model = "LongHouse", X = 28, Along = 119.273, Up = 4.069, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -32.5, Along = 161.248, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = -22.7, Along = 172.847, Up = 5.4, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -33.3, Along = 184.447, Up = 6.8, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 201.147, Up = 6.4, Turn = 0, Scale = 1.42 },
		{ Model = "DomeM", X = -25.3, Along = 215.562, Up = 6.712, Turn = 0.0499, Scale = 1.06, Pitch = 0.116, Roll = -0.114 },
		{ Model = "DomeS", X = -22.583, Along = 228.485, Up = 7.338, Turn = -0.05, Scale = 1.045, Pitch = 0.111, Roll = 0.0402 },
		{ Model = "MesaB", X = -18.545, Along = 240.282, Up = 6.635, Turn = -0.124, Scale = 1.09, Pitch = -0.0741, Roll = 0.0565 },
		{ Model = "DomeP", X = -16.523, Along = 252.87, Up = 6.966, Turn = 0.1464, Scale = 0.996, Pitch = -0.105, Roll = 0.041 },
		{ Model = "DomeS", X = -15.514, Along = 265.138, Up = 6.633, Turn = 0.1994, Scale = 1.079, Pitch = -0.071, Roll = -0.106 },
		{ Model = "PegBranch", X = -4.4, Along = 176.3, Up = 5, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 185, Up = 5.699, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -4.4, Along = 193.5, Up = 6.544, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 201.7, Up = 7.288, Turn = 0, Scale = 1 },
		{ Model = "DomeM", X = 0, Along = 213.9, Up = 5.5, Turn = 0.0347, Scale = 1.069, Pitch = -0.105, Roll = -0.0658 },
		{ Model = "TreeTopB", X = 0.011, Along = 226.306, Up = 5.629, Turn = 0.1853, Scale = 0.998, Pitch = -0.103, Roll = -0.0663 },
		{ Model = "DomeS", X = 0.021, Along = 238.78, Up = 6.041, Turn = 0.1259, Scale = 1.08, Pitch = 0.0718, Roll = 0.0098 },
		{ Model = "DomeP", X = 0.008, Along = 251.065, Up = 5.984, Turn = 0.2019, Scale = 0.998, Pitch = -0.0694, Roll = 0.0308 },
		{ Model = "TreeTop", X = 0.002, Along = 263.945, Up = 7.188, Turn = -0.038, Scale = 1.119, Pitch = 0.0851, Roll = -0.0137 },
		{ Model = "RunLong", X = 23.5, Along = 167.825, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 183.847, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "RockArch", X = 25.75, Along = 201.987, Up = 6.11, Turn = -0.1492, Scale = 1.095, Pitch = 0.101 },
		{ Model = "Log", X = 24.329, Along = 224.26, Up = 6.183, Turn = -0.008, Scale = 1.083, Pitch = -0.106 },
		{ Model = "DomeP", X = 19.438, Along = 239.229, Up = 6.536, Turn = -0.0667, Scale = 1.056, Pitch = -0.103, Roll = -0.0848 },
		{ Model = "Mesa", X = 16.977, Along = 251.446, Up = 6.798, Turn = -0.0402, Scale = 1.024, Pitch = 0.0697, Roll = -0.0576 },
		{ Model = "Saucer", X = 15.739, Along = 264.472, Up = 6.985, Turn = 0.0477, Scale = 1.081, Pitch = -0.121, Roll = -0.0751 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 3
		{ Model = "DomeP", X = -26, Along = 5.6, Up = 1.204, Turn = -0.1741, Scale = 0.979, Pitch = 0.123, Roll = -0.0548 },
		{ Model = "RunHull", X = -32.5, Along = 14.669, Up = 1.01, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = -22.7, Along = 26.269, Up = 2.41, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -33.3, Along = 37.869, Up = 3.81, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 54.469, Up = 3.41, Turn = 0, Scale = 1.42 },
		{ Model = "TreeTop", X = -28, Along = 69.484, Up = 3.588, Turn = -0.1493, Scale = 1.102, Pitch = 0.132, Roll = 0.0264 },
		{ Model = "DomeS", X = -28.001, Along = 82.914, Up = 3.901, Turn = 0.1287, Scale = 1.061, Pitch = -0.0821, Roll = -0.0292 },
		{ Model = "RockArch", X = -27.994, Along = 100.115, Up = 4.745, Turn = 0.0944, Scale = 0.979, Pitch = 0.0934 },
		{ Model = "Mesa", X = -28.291, Along = 118.147, Up = 4.843, Turn = 0.1047, Scale = 0.997, Pitch = -0.139, Roll = -0.0451 },
		{ Model = "DomeP", X = -28.145, Along = 130.588, Up = 4.313, Turn = -0.0488, Scale = 1.042, Pitch = 0.0768, Roll = 0.0535 },
		{ Model = "DomeP", X = 0, Along = 7.8, Up = 0.71, Turn = 0.175, Scale = 1.098, Pitch = -0.0731, Roll = 0.022 },
		{ Model = "PegBranch", X = -4.4, Along = 19.428, Up = 1.004, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 28.228, Up = 2.084, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -4.4, Along = 37.128, Up = 3.037, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 46.128, Up = 3.895, Turn = 0, Scale = 1 },
		{ Model = "DomeS", X = 0, Along = 58.128, Up = 2.113, Turn = 0.1, Scale = 1.096, Pitch = -0.0856, Roll = -0.0481 },
		{ Model = "DomeM", X = 0, Along = 71.824, Up = 2.621, Turn = -0.2097, Scale = 1.057, Pitch = 0.121, Roll = 0.0724 },
		{ Model = "RockArch", X = 1.077, Along = 90.94, Up = 2.026, Turn = -0.1217, Scale = 1.048, Pitch = 0.0931 },
		{ Model = "Slab", X = 1.474, Along = 109.684, Up = 2.096, Turn = -0.1359, Scale = 1.063, Pitch = -0.0951, Roll = -0.0906 },
		{ Model = "DomeP", X = -0.246, Along = 123.128, Up = 3.998, Turn = 0.0987, Scale = 1.064, Pitch = 0.133, Roll = -0.125 },
		{ Model = "DomeP", X = 13, Along = 5.3, Up = 1.23, Turn = -0.205, Scale = 1.029, Pitch = 0.0748, Roll = 0.0343 },
		{ Model = "Mesa", X = 21.996, Along = 13.689, Up = 1.035, Turn = 0.0229, Scale = 1.034, Pitch = -0.105, Roll = 0.0283 },
		{ Model = "Saucer", X = 28, Along = 25.746, Up = 2.11, Turn = -0.1291, Scale = 1.038, Pitch = -0.126, Roll = 0.0641 },
		{ Model = "RunLong", X = 23.5, Along = 42.575, Up = 2.11, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 58.92, Up = 2.61, Turn = 0, Scale = 1.12 },
		{ Model = "Log", X = 28, Along = 76.36, Up = 3.892, Turn = -0.2133, Scale = 1.042, Pitch = 0.102 },
		{ Model = "RockStairs", X = 28, Along = 98.333, Up = 4.466, Turn = 0, Scale = 1.05 },
		{ Model = "DomeS", X = 28, Along = 117.238, Up = 7.569, Turn = -0.0312, Scale = 0.976, Pitch = -0.122, Roll = 0.0839 },
		{ Model = "DomeP", X = 27.991, Along = 129.399, Up = 5.66, Turn = -0.1403, Scale = 1.063, Pitch = -0.106, Roll = -0.128 },
		{ Model = "Saucer", X = -28, Along = 165.447, Up = 4.8, Turn = 0.1743, Scale = 1.084, Pitch = -0.126, Roll = 0.105 },
		{ Model = "MesaTall", X = -28, Along = 172.97, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "GrassSlide", X = -28, Along = 195.75, Up = 12.7, Turn = 0, Scale = 1 },
		{ Model = "DomeS", X = -28, Along = 220.65, Up = 3.9, Turn = 0.1072, Scale = 1.014, Pitch = 0.103, Roll = 0.134 },
		{ Model = "RockArch", X = -24.647, Along = 237.956, Up = 4.486, Turn = -0.1392, Scale = 0.984, Pitch = -0.0948 },
		{ Model = "DomeM", X = -19.139, Along = 254.693, Up = 5.161, Turn = 0.1476, Scale = 0.979, Pitch = -0.0865, Roll = 0.0509 },
		{ Model = "TreeTop", X = -16.823, Along = 267.706, Up = 6.502, Turn = 0.1132, Scale = 1.036, Pitch = 0.121, Roll = -0.114 },
		{ Model = "Saucer", X = 0, Along = 178.8, Up = 4.5, Turn = -0.1478, Scale = 1.067, Pitch = -0.0718, Roll = 0.0162 },
		{ Model = "BarTrees", X = 0, Along = 192.268, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 0, Along = 207.268, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 0, Along = 231.468, Up = 3.122, Turn = 0, Scale = 1.2 },
		{ Model = "DomeS", X = 0, Along = 254.808, Up = 5.285, Turn = -0.16, Scale = 0.986, Pitch = 0.0929, Roll = 0.104 },
		{ Model = "DomeP", X = -0.009, Along = 267.641, Up = 5.741, Turn = -0.0611, Scale = 1.069, Pitch = -0.136, Roll = -0.115 },
		{ Model = "RunHull", X = 32.5, Along = 161.248, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = 22.7, Along = 172.847, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 33.3, Along = 184.447, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 201.147, Up = 6.4, Turn = 0, Scale = 1.42 },
		{ Model = "TreeTopB", X = 25.3, Along = 215.762, Up = 7.101, Turn = -0.1169, Scale = 1.085, Pitch = -0.0988, Roll = 0.118 },
		{ Model = "SlabB", X = 22.579, Along = 228.235, Up = 6.879, Turn = 0.144, Scale = 0.998, Pitch = 0.121 },
		{ Model = "RockArch", X = 18.54, Along = 245.199, Up = 7.823, Turn = -0.134, Scale = 1.056, Pitch = 0.0962 },
		{ Model = "DomeS", X = 16.969, Along = 263.691, Up = 7.644, Turn = 0.1105, Scale = 1.028, Pitch = 0.124, Roll = 0.0488 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 4
		{ Model = "TreeTop", X = -26, Along = 5.8, Up = 0.748, Turn = -0.0598, Scale = 1.031, Pitch = 0.103, Roll = 0.0519 },
		{ Model = "RockStairs", X = -28, Along = 24.135, Up = 0.543, Turn = 0, Scale = 1.05 },
		{ Model = "MesaTall", X = -28, Along = 36.84, Up = 10.953, Turn = 0, Scale = 1.25 },
		{ Model = "RopeTrees", X = -28, Along = 42.165, Up = 10.953, Turn = 0, Scale = 1 },
		{ Model = "RopeTrees", X = -28, Along = 78.332, Up = 3.153, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = -28, Along = 91.265, Up = 1.132, Turn = 0, Scale = 1.15 },
		{ Model = "Mesa", X = -28, Along = 114.657, Up = 3.101, Turn = 0.1502, Scale = 1.016, Pitch = 0.0928, Roll = -0.133 },
		{ Model = "DomeS", X = -28, Along = 128.057, Up = 4.165, Turn = 0.1415, Scale = 1.008, Pitch = -0.108, Roll = 0.016 },
		{ Model = "Saucer", X = 0, Along = 9.1, Up = 1.21, Turn = -0.1746, Scale = 1.039, Pitch = -0.123, Roll = 0.0296 },
		{ Model = "RunLong", X = 4.5, Along = 26.21, Up = 1.21, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 42.877, Up = 1.71, Turn = 0, Scale = 1.12 },
		{ Model = "DomeS", X = 0, Along = 56.817, Up = 1.944, Turn = -0.1333, Scale = 1.014, Pitch = -0.11, Roll = 0.0502 },
		{ Model = "PegBranch", X = 4.4, Along = 68.485, Up = 3.038, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 78.085, Up = 3.915, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = 4.4, Along = 87.685, Up = 4.796, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 97.185, Up = 5.744, Turn = 3.142, Scale = 1 },
		{ Model = "DomeM", X = 0, Along = 109.785, Up = 3.951, Turn = -0.0205, Scale = 1.039, Pitch = 0.0851, Roll = 0.0227 },
		{ Model = "TreeTop", X = -0.002, Along = 122.931, Up = 3.398, Turn = -0.044, Scale = 1.016, Pitch = 0.0856 },
		{ Model = "Mesa", X = 13, Along = 6.9, Up = 0.927, Turn = -0.053, Scale = 1.035, Pitch = 0.152, Roll = -0.0189 },
		{ Model = "Saucer", X = 22, Along = 17.06, Up = 2.161, Turn = 0.1476, Scale = 1.053, Pitch = 0.125, Roll = 0.0875 },
		{ Model = "DomeP", X = 28, Along = 28.282, Up = 2.713, Turn = 0.1608, Scale = 0.996, Pitch = 0.128, Roll = 0.155 },
		{ Model = "BarTrees", X = 28, Along = 40.792, Up = 2.518, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 28, Along = 55.792, Up = 2.518, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 28, Along = 79.992, Up = 1.14, Turn = 0, Scale = 1.2 },
		{ Model = "SlabB", X = 28.814, Along = 103.632, Up = 2.094, Turn = 0.177, Scale = 1.035, Pitch = 0.138, Roll = 0.116 },
		{ Model = "MesaB", X = 26.043, Along = 116.906, Up = 2.756, Turn = -0.2051, Scale = 1.053, Pitch = 0.127, Roll = -0.157 },
		{ Model = "Mesa", X = 25.087, Along = 130.996, Up = 2.272, Turn = -0.001, Scale = 1.095, Pitch = -0.113, Roll = 0.0709 },
		{ Model = "PegBranch", X = -23.6, Along = 163.547, Up = 5.134, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 172.547, Up = 6.029, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = -23.6, Along = 181.747, Up = 7.109, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 190.647, Up = 8.503, Turn = 3.142, Scale = 1 },
		{ Model = "DomeM", X = -28, Along = 203.247, Up = 6.7, Turn = -0.1973, Scale = 1.008, Pitch = 0.155, Roll = 0.131 },
		{ Model = "Mesa", X = -25.316, Along = 217.309, Up = 6.901, Turn = -0.1942, Scale = 1.031, Pitch = 0.151, Roll = -0.155 },
		{ Model = "Saucer", X = -22.612, Along = 231.757, Up = 6.636, Turn = 0.1197, Scale = 1.076, Pitch = -0.123, Roll = 0.0495 },
		{ Model = "DomeP", X = -18.556, Along = 244.154, Up = 7.09, Turn = 0.1842, Scale = 1.022, Pitch = -0.089, Roll = -0.0149 },
		{ Model = "RockArch", X = -16.525, Along = 262.692, Up = 6.182, Turn = -0.0047, Scale = 1.045, Pitch = -0.083 },
		{ Model = "Saucer", X = 0, Along = 178.5, Up = 4.5, Turn = 0.0252, Scale = 0.968, Pitch = -0.121, Roll = 0.141 },
		{ Model = "RunHull", X = 4.5, Along = 188.246, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 199.846, Up = 5.9, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 5.3, Along = 211.446, Up = 7.3, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 228.146, Up = 6.9, Turn = 0, Scale = 1.42 },
		{ Model = "Mesa", X = 0, Along = 242.861, Up = 7.341, Turn = -0.161, Scale = 1.089, Pitch = -0.113, Roll = -0.116 },
		{ Model = "RockArch", X = 0, Along = 260.991, Up = 5.913, Turn = -0.068, Scale = 0.968, Pitch = -0.154 },
		{ Model = "Saucer", X = 28, Along = 165.947, Up = 4.8, Turn = -0.1174, Scale = 1.077, Pitch = -0.0984, Roll = 0.0854 },
		{ Model = "MesaTall", X = 28, Along = 173.447, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "GrassSlide", X = 28, Along = 197.027, Up = 12.7, Turn = 0, Scale = 1 },
		{ Model = "DomeM", X = 28, Along = 222.727, Up = 3.908, Turn = 0.0584, Scale = 1.049, Pitch = -0.121, Roll = 0.0481 },
		{ Model = "DomeS", X = 24.619, Along = 236.863, Up = 4.659, Turn = -0.0213, Scale = 1.067, Pitch = -0.0909, Roll = 0.145 },
		{ Model = "Mesa", X = 19.544, Along = 250.479, Up = 4.731, Turn = 0.06, Scale = 1.086, Pitch = 0.0787, Roll = 0.105 },
		{ Model = "Slab", X = 17.022, Along = 264.7, Up = 5.434, Turn = 0.1984, Scale = 1.077, Pitch = -0.131, Roll = 0.101 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 5
		{ Model = "Mesa", X = -26, Along = 6.7, Up = 1.018, Turn = 0.0092, Scale = 1.003, Pitch = -0.131, Roll = -0.0547 },
		{ Model = "BarTrees", X = -28, Along = 19.859, Up = 1.018, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = -28, Along = 34.859, Up = 1.018, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = -28, Along = 58.959, Up = -0.36, Turn = 0, Scale = 1.2 },
		{ Model = "RockStairs", X = -28, Along = 87.999, Up = 0.712, Turn = 0, Scale = 1.05 },
		{ Model = "DomeS", X = -28, Along = 107.804, Up = 3.826, Turn = 0.1971, Scale = 1.034, Pitch = -0.148, Roll = -0.0703 },
		{ Model = "RockArch", X = -27.99, Along = 125.621, Up = 3.299, Turn = -0.2029, Scale = 0.977, Pitch = -0.147 },
		{ Model = "DomeP", X = 0, Along = 8.1, Up = 1.234, Turn = 0.0388, Scale = 0.949, Pitch = -0.114, Roll = 0.058 },
		{ Model = "RunCliff", X = -4.5, Along = 17.05, Up = 1.046, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 5.3, Along = 28.65, Up = 2.446, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 40.25, Up = 3.846, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 56.95, Up = 3.446, Turn = 0, Scale = 1.42 },
		{ Model = "RockArch", X = 0.677, Along = 77.165, Up = 4.05, Turn = -0.0524, Scale = 0.965, Pitch = -0.144 },
		{ Model = "MesaB", X = -1.273, Along = 94.571, Up = 2.483, Turn = -0.0817, Scale = 0.98, Pitch = -0.143, Roll = -0.0941 },
		{ Model = "TreeTop", X = -1.753, Along = 107.868, Up = 1.971, Turn = -0.0714, Scale = 0.978, Pitch = 0.092, Roll = 0.13 },
		{ Model = "DomeS", X = -0.888, Along = 121.062, Up = 2.583, Turn = -0.1485, Scale = 1.006, Pitch = -0.0897, Roll = -0.089 },
		{ Model = "DomeP", X = 13, Along = 5.8, Up = 1.024, Turn = -0.0048, Scale = 1.023, Pitch = -0.0876, Roll = 0.165 },
		{ Model = "Mesa", X = 21.966, Along = 15.14, Up = 1.125, Turn = -0.1644, Scale = 0.994, Pitch = -0.129, Roll = 0.0289 },
		{ Model = "TreeTop", X = 28, Along = 26.871, Up = 1.621, Turn = -0.1647, Scale = 1.086, Pitch = -0.15, Roll = -0.138 },
		{ Model = "RunLong", X = 23.5, Along = 43.704, Up = 1.408, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 60.593, Up = 1.908, Turn = 0, Scale = 1.12 },
		{ Model = "MesaTall", X = 28, Along = 68.233, Up = 8.208, Turn = 0, Scale = 1.2 },
		{ Model = "GrassSlide", X = 28, Along = 91.613, Up = 9.808, Turn = 0, Scale = 1 },
		{ Model = "DomeS", X = 28, Along = 117.013, Up = 1.001, Turn = -0.132, Scale = 0.976, Pitch = 0.12, Roll = 0.0563 },
		{ Model = "MesaB", X = 27.996, Along = 130.022, Up = 2.725, Turn = -0.1233, Scale = 0.98, Pitch = 0.168, Roll = -0.129 },
		{ Model = "PegBranch", X = -23.6, Along = 164.047, Up = 4.972, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 173.547, Up = 5.49, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = -23.6, Along = 183.247, Up = 6.433, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 192.847, Up = 7.123, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 206.247, Up = 5.123, Turn = 0.1102, Scale = 1.061, Pitch = 0.124, Roll = 0.0871 },
		{ Model = "DomeP", X = -25.3, Along = 219.595, Up = 6.206, Turn = -0.1691, Scale = 1.02, Pitch = -0.162, Roll = 0.0633 },
		{ Model = "DomeS", X = -22.614, Along = 232.515, Up = 6.991, Turn = 0.0596, Scale = 1.057, Pitch = 0.172, Roll = 0.0097 },
		{ Model = "Mesa", X = -18.559, Along = 245.758, Up = 6.398, Turn = -0.2164, Scale = 0.996, Pitch = -0.156, Roll = -0.0353 },
		{ Model = "RockArch", X = -16.529, Along = 263.495, Up = 7.121, Turn = -0.0158, Scale = 0.948, Pitch = 0.127 },
		{ Model = "Saucer", X = 0, Along = 179.2, Up = 4.5, Turn = 0.0381, Scale = 1.001, Pitch = 0.171, Roll = -0.171 },
		{ Model = "RunLong", X = 4.5, Along = 196.464, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 213.353, Up = 5, Turn = 0, Scale = 1.12 },
		{ Model = "TreeTopB", X = 0, Along = 226.793, Up = 5.991, Turn = -0.1021, Scale = 0.997, Pitch = 0.166, Roll = -0.0773 },
		{ Model = "DomeP", X = 0.014, Along = 239.513, Up = 5.882, Turn = -0.0984, Scale = 1.026, Pitch = 0.12, Roll = 0.0552 },
		{ Model = "TreeTop", X = 0.003, Along = 253.004, Up = 6.868, Turn = -0.1492, Scale = 1.079, Pitch = -0.11, Roll = -0.0301 },
		{ Model = "Mesa", X = 0.003, Along = 267.22, Up = 7.268, Turn = -0.1603, Scale = 1.072, Pitch = 0.0941, Roll = -0.139 },
		{ Model = "BarTrees", X = 28, Along = 164.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 28, Along = 179.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 28, Along = 203.847, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "Mesa", X = 24.625, Along = 227.587, Up = 4.297, Turn = 0.0994, Scale = 0.996, Pitch = -0.0938, Roll = 0.0524 },
		{ Model = "TreeTop", X = 22.094, Along = 241.424, Up = 5.105, Turn = -0.0497, Scale = 1.078, Pitch = -0.149, Roll = -0.113 },
		{ Model = "DomeP", X = 18.308, Along = 253.728, Up = 5.481, Turn = -0.1309, Scale = 0.96, Pitch = -0.0908, Roll = -0.116 },
		{ Model = "Mesa", X = 16.414, Along = 267.108, Up = 5.884, Turn = 0.1936, Scale = 0.977, Pitch = -0.12, Roll = -0.163 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 6
		{ Model = "TreeTop", X = -26, Along = 6, Up = 0.405, Turn = -0.1019, Scale = 0.941, Pitch = 0.191, Roll = 0.0651 },
		{ Model = "RockStairs", X = -28, Along = 24.913, Up = 0.221, Turn = 0, Scale = 1.05 },
		{ Model = "MesaTall", X = -28, Along = 37.618, Up = 10.631, Turn = 0, Scale = 1.25 },
		{ Model = "RopeTrees", X = -28, Along = 42.943, Up = 10.631, Turn = 0, Scale = 1 },
		{ Model = "RopeTrees", X = -28, Along = 80.887, Up = 2.831, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = -28, Along = 93.843, Up = 0.81, Turn = 0, Scale = 1.15 },
		{ Model = "DomeS", X = -28, Along = 117.335, Up = 2.952, Turn = 0.1821, Scale = 1.07, Pitch = 0.0976 },
		{ Model = "DomeP", X = -28.002, Along = 131.298, Up = 3.211, Turn = 0.0606, Scale = 0.99, Pitch = -0.186, Roll = 0.138 },
		{ Model = "Saucer", X = 0, Along = 9.9, Up = 0.78, Turn = 0.1624, Scale = 1.029, Pitch = 0.122, Roll = 0.0965 },
		{ Model = "PegBranch", X = -4.4, Along = 23.144, Up = 1.38, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 32.644, Up = 1.9, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -4.4, Along = 42.544, Up = 2.996, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 52.544, Up = 3.957, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -4.4, Along = 62.044, Up = 5.201, Turn = 3.142, Scale = 1 },
		{ Model = "DomeM", X = 0, Along = 75.144, Up = 3.393, Turn = 0.1687, Scale = 0.98, Pitch = 0.158, Roll = -0.107 },
		{ Model = "TreeTop", X = 0, Along = 89.112, Up = 3.913, Turn = -0.0125, Scale = 1.006, Pitch = 0.137, Roll = 0.164 },
		{ Model = "RunCliff", X = 4.5, Along = 98.387, Up = 3.716, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -5.3, Along = 109.987, Up = 5.116, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = 5.3, Along = 121.587, Up = 6.516, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -5.3, Along = 133.187, Up = 7.916, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 149.887, Up = 7.316, Turn = 0, Scale = 1.42 },
		{ Model = "TreeTop", X = 13, Along = 6.8, Up = 1.387, Turn = 0.1711, Scale = 1.01, Pitch = -0.11, Roll = -0.101 },
		{ Model = "Mesa", X = 22.024, Along = 16.84, Up = 2.08, Turn = -0.1918, Scale = 1.073, Pitch = -0.155, Roll = 0.0384 },
		{ Model = "DomeP", X = 28, Along = 29.02, Up = 2.3, Turn = -0.2009, Scale = 0.978, Pitch = 0.174, Roll = 0.0607 },
		{ Model = "RunLong", X = 23.5, Along = 45.789, Up = 2.108, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 63, Up = 2.608, Turn = 0, Scale = 1.12 },
		{ Model = "RockStairs", X = 28, Along = 82.84, Up = 2.608, Turn = 0, Scale = 1.05 },
		{ Model = "RockArch", X = 28, Along = 107.945, Up = 4.659, Turn = -0.1075, Scale = 0.994, Pitch = -0.135 },
		{ Model = "Mesa", X = 28.338, Along = 127.254, Up = 4.333, Turn = 0.2143, Scale = 1.024, Pitch = -0.149, Roll = 0.115 },
		{ Model = "BarTrees", X = -28, Along = 164.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = -28, Along = 179.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = -28, Along = 203.847, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "DomeM", X = -24.625, Along = 227.587, Up = 4.874, Turn = -0.1795, Scale = 0.96, Pitch = 0.114, Roll = -0.134 },
		{ Model = "RockArch", X = -22.072, Along = 246.672, Up = 4.567, Turn = -0.0083, Scale = 1.018, Pitch = -0.137 },
		{ Model = "DomeP", X = -18.259, Along = 264.8, Up = 5.876, Turn = 0.0849, Scale = 1.005, Pitch = -0.128, Roll = 0.101 },
		{ Model = "DomeS", X = 0, Along = 178.7, Up = 4.698, Turn = -0.0429, Scale = 1.018, Pitch = 0.156, Roll = 0.188 },
		{ Model = "RunHull", X = 4.5, Along = 188.132, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 199.732, Up = 5.9, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 5.3, Along = 211.332, Up = 7.3, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 222.932, Up = 8.7, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 239.632, Up = 8.1, Turn = 0, Scale = 1.42 },
		{ Model = "MesaB", X = 0, Along = 254.647, Up = 7.434, Turn = -0.1826, Scale = 0.99, Pitch = -0.131, Roll = 0.0952 },
		{ Model = "DomeP", X = 0, Along = 267.771, Up = 7.159, Turn = 0.0749, Scale = 1.046, Pitch = 0.137 },
		{ Model = "PegBranch", X = 23.6, Along = 164.247, Up = 5.293, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 174.247, Up = 5.8, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = 23.6, Along = 184.547, Up = 6.765, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 194.247, Up = 8.076, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = 23.6, Along = 204.347, Up = 9.43, Turn = 3.142, Scale = 1 },
		{ Model = "DomeS", X = 28, Along = 217.147, Up = 7.635, Turn = 0.0321, Scale = 1.041, Pitch = -0.175, Roll = -0.0278 },
		{ Model = "DomeP", X = 24.63, Along = 229.974, Up = 7.783, Turn = -0.0985, Scale = 0.979, Pitch = -0.119, Roll = -0.0432 },
		{ Model = "Log", X = 19.568, Along = 246.698, Up = 6.816, Turn = -0.0904, Scale = 1.034, Pitch = -0.187 },
		{ Model = "Mesa", X = 17.282, Along = 264.454, Up = 6.262, Turn = 0.2117, Scale = 0.985, Pitch = 0.13, Roll = -0.186 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 7
		{ Model = "TreeTop", X = -26, Along = 7.2, Up = 1.184, Turn = 0.0814, Scale = 0.992, Pitch = 0.105, Roll = 0.207 },
		{ Model = "BarTrees", X = -28, Along = 19.828, Up = 0.991, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = -28, Along = 34.828, Up = 0.991, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = -28, Along = 49.828, Up = 0.991, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = -28, Along = 74.028, Up = -0.387, Turn = 0, Scale = 1.2 },
		{ Model = "DomeM", X = -28, Along = 98.468, Up = 1.504, Turn = -0.0325, Scale = 0.942, Pitch = -0.129, Roll = 0.107 },
		{ Model = "DomeP", X = -28.01, Along = 112.753, Up = 2.515, Turn = 0.1488, Scale = 1.051, Pitch = 0.16, Roll = -0.0121 },
		{ Model = "DomeS", X = -28.006, Along = 127.214, Up = 3.19, Turn = 0.1299, Scale = 1.053, Pitch = -0.208, Roll = -0.171 },
		{ Model = "DomeS", X = 0, Along = 9.3, Up = 0.461, Turn = -0.1414, Scale = 0.926, Pitch = -0.182, Roll = -0.0834 },
		{ Model = "RunLong", X = -4.5, Along = 26.378, Up = 0.279, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 43.811, Up = 0.779, Turn = 0, Scale = 1.12 },
		{ Model = "RunCliff", X = -4.5, Along = 54.051, Up = 0.779, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 5.3, Along = 65.651, Up = 2.179, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 77.251, Up = 3.579, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 5.3, Along = 88.851, Up = 4.979, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 105.551, Up = 4.379, Turn = 0, Scale = 1.42 },
		{ Model = "MesaB", X = 0, Along = 120.466, Up = 4.595, Turn = -0.0555, Scale = 0.944, Pitch = 0.182, Roll = 0.0316 },
		{ Model = "DomeP", X = 13, Along = 6.2, Up = 0.414, Turn = 0.0808, Scale = 0.935, Pitch = -0.198, Roll = -0.0351 },
		{ Model = "TreeTop", X = 22.01, Along = 15.101, Up = 0.854, Turn = -0.1492, Scale = 1.025, Pitch = -0.122, Roll = 0.102 },
		{ Model = "DomeS", X = 28, Along = 27.177, Up = 1.344, Turn = 0.2026, Scale = 1.036, Pitch = -0.155, Roll = -0.18 },
		{ Model = "RunCliff", X = 23.5, Along = 36.603, Up = 1.143, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 33.3, Along = 48.203, Up = 2.543, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = 22.7, Along = 59.803, Up = 3.943, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 33.3, Along = 71.403, Up = 5.343, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 88.103, Up = 4.743, Turn = 0, Scale = 1.42 },
		{ Model = "Slab", X = 29.308, Along = 104.218, Up = 6.514, Turn = -0.1779, Scale = 0.924, Pitch = -0.176, Roll = 0.0651 },
		{ Model = "DomeP", X = 30.123, Along = 118.012, Up = 7.229, Turn = 0.184, Scale = 1.034, Pitch = 0.157, Roll = 0.205 },
		{ Model = "DomeS", X = 25.197, Along = 130.72, Up = 7.81, Turn = 0.1331, Scale = 1.046, Pitch = 0.127, Roll = 0.152 },
		{ Model = "PegBranch", X = -23.6, Along = 164.247, Up = 4.921, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 174.347, Up = 5.877, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = -23.6, Along = 184.947, Up = 6.592, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -32.4, Along = 195.447, Up = 7.285, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = -23.6, Along = 205.647, Up = 7.978, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 219.647, Up = 5.978, Turn = 0.0769, Scale = 1.045, Pitch = -0.208, Roll = -0.073 },
		{ Model = "Log", X = -24.625, Along = 237.143, Up = 6.64, Turn = -0.1974, Scale = 0.951, Pitch = 0.19 },
		{ Model = "DomeP", X = -19.068, Along = 252.477, Up = 7.484, Turn = -0.2028, Scale = 0.945, Pitch = 0.142, Roll = 0.0932 },
		{ Model = "Slab", X = -16.79, Along = 266.269, Up = 7.549, Turn = -0.0107, Scale = 1.044, Pitch = 0.126, Roll = 0.0803 },
		{ Model = "Saucer", X = 0, Along = 179.8, Up = 4.5, Turn = 0.0887, Scale = 0.96, Pitch = -0.156, Roll = 0.125 },
		{ Model = "RunLong", X = -4.5, Along = 197.487, Up = 4.5, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 214.92, Up = 5, Turn = 0, Scale = 1.12 },
		{ Model = "RockArch", X = 0, Along = 233.66, Up = 7.182, Turn = -0.0925, Scale = 0.96, Pitch = 0.188 },
		{ Model = "DomeS", X = 0.279, Along = 252.666, Up = 7.758, Turn = 0.017, Scale = 1.029, Pitch = 0.119, Roll = 0.135 },
		{ Model = "TreeTop", X = 0.125, Along = 266.52, Up = 7.648, Turn = 0.0943, Scale = 1.048, Pitch = -0.13, Roll = -0.0444 },
		{ Model = "RunCliff", X = 23.5, Along = 161.248, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 33.3, Along = 172.847, Up = 5.4, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = 22.7, Along = 184.447, Up = 6.8, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 33.3, Along = 196.048, Up = 8.2, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 212.747, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "MesaB", X = 24.625, Along = 227.662, Up = 7.414, Turn = 0.0827, Scale = 1.048, Pitch = 0.163, Roll = -0.184 },
		{ Model = "Slab", X = 22.094, Along = 241.639, Up = 6.803, Turn = -0.1486, Scale = 0.944, Pitch = -0.109, Roll = 0.0901 },
		{ Model = "TreeTopB", X = 18.297, Along = 254.898, Up = 7.055, Turn = -0.0551, Scale = 1.057, Pitch = 0.137, Roll = 0.148 },
		{ Model = "DomeS", X = 16.384, Along = 268.055, Up = 7.449, Turn = -0.0357, Scale = 1.046, Pitch = 0.134, Roll = -0.0767 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 8
		{ Model = "Mesa", X = -26, Along = 8.1, Up = 0.403, Turn = 0.2066, Scale = 0.976, Pitch = -0.139, Roll = 0.193 },
		{ Model = "RockStairs", X = -28, Along = 28.074, Up = 0.403, Turn = 0, Scale = 1.05 },
		{ Model = "MesaTall", X = -28, Along = 40.779, Up = 10.813, Turn = 0, Scale = 1.25 },
		{ Model = "RopeTrees", X = -28, Along = 46.104, Up = 10.813, Turn = 0, Scale = 1 },
		{ Model = "RopeTrees", X = -28, Along = 85.826, Up = 3.013, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = -28, Along = 98.804, Up = 0.992, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -28, Along = 126.696, Up = 3.933, Turn = 0.2008, Scale = 0.992, Pitch = 0.226 },
		{ Model = "Mesa", X = 0, Along = 10.3, Up = 0.17, Turn = -0.0224, Scale = 1.019, Pitch = -0.183, Roll = -0.0564 },
		{ Model = "RunHull", X = 4.5, Along = 20.11, Up = 0.17, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 31.71, Up = 1.57, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 5.3, Along = 43.31, Up = 2.97, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 54.91, Up = 4.37, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 71.61, Up = 3.77, Turn = 0, Scale = 1.42 },
		{ Model = "PegBranch", X = 4.4, Along = 86.725, Up = 4.41, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 97.725, Up = 5.082, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = 4.4, Along = 108.725, Up = 5.768, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 119.825, Up = 6.712, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = 4.4, Along = 130.125, Up = 7.642, Turn = 0, Scale = 1 },
		{ Model = "DomeS", X = 0, Along = 143.425, Up = 5.82, Turn = -0.1664, Scale = 0.922, Pitch = 0.148, Roll = -0.213 },
		{ Model = "Mesa", X = 13, Along = 7.9, Up = 1.09, Turn = 0.1631, Scale = 0.911, Pitch = -0.167, Roll = -0.014 },
		{ Model = "DomeP", X = 22, Along = 17.97, Up = 1.69, Turn = 0.204, Scale = 0.915, Pitch = -0.163, Roll = -0.0532 },
		{ Model = "Saucer", X = 28, Along = 29.83, Up = 1.878, Turn = 0.0029, Scale = 0.961, Pitch = -0.148, Roll = 0.0628 },
		{ Model = "RunLong", X = 23.5, Along = 47.798, Up = 1.878, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 65.553, Up = 2.378, Turn = 0, Scale = 1.12 },
		{ Model = "RunHull", X = 23.5, Along = 75.793, Up = 2.378, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = 33.3, Along = 87.393, Up = 3.778, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = 22.7, Along = 98.993, Up = 5.178, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = 33.3, Along = 110.593, Up = 6.578, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 127.293, Up = 5.978, Turn = 0, Scale = 1.42 },
		{ Model = "Saucer", X = -28, Along = 166.747, Up = 4.8, Turn = -0.0657, Scale = 1.027, Pitch = 0.137, Roll = 0.0457 },
		{ Model = "MesaTall", X = -28, Along = 174.085, Up = 11.1, Turn = 0, Scale = 1.2 },
		{ Model = "GrassSlide", X = -28, Along = 198.065, Up = 12.7, Turn = 0, Scale = 1 },
		{ Model = "DomeM", X = -28, Along = 224.065, Up = 3.882, Turn = 0.0484, Scale = 0.932, Pitch = 0.152, Roll = -0.157 },
		{ Model = "TreeTop", X = -24.604, Along = 237.87, Up = 4.867, Turn = 0.1871, Scale = 1.002, Pitch = -0.154, Roll = -0.216 },
		{ Model = "DomeS", X = -19.528, Along = 250.786, Up = 6.026, Turn = -0.0962, Scale = 0.921, Pitch = 0.163, Roll = 0.0623 },
		{ Model = "Mesa", X = -17.018, Along = 264.149, Up = 6.908, Turn = 0.1152, Scale = 0.981, Pitch = -0.148, Roll = -0.215 },
		{ Model = "PegBranch", X = 4.4, Along = 178.1, Up = 4.455, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 189, Up = 5.096, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = 4.4, Along = 199.6, Up = 6.418, Turn = 0, Scale = 1 },
		{ Model = "PegDisc", X = -4.4, Along = 210, Up = 7.518, Turn = 3.142, Scale = 1 },
		{ Model = "PegBranch", X = 4.4, Along = 221.1, Up = 8.398, Turn = 0, Scale = 1 },
		{ Model = "DomeS", X = 0, Along = 234.7, Up = 6.588, Turn = 0.1736, Scale = 0.989, Pitch = -0.186, Roll = 0.21 },
		{ Model = "MesaB", X = -0.017, Along = 248.577, Up = 7.032, Turn = -0.069, Scale = 0.907, Pitch = 0.168, Roll = 0.0884 },
		{ Model = "Saucer", X = -0.009, Along = 263.381, Up = 7.223, Turn = 0.0413, Scale = 1.039, Pitch = 0.13, Roll = -0.0729 },
		{ Model = "RunLong", X = 23.5, Along = 169.492, Up = 4, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 187.247, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Slab", X = 29.489, Along = 202.787, Up = 6.241, Turn = -0.1876, Scale = 0.996, Pitch = 0.189, Roll = -0.13 },
		{ Model = "DomeS", X = 25.834, Along = 216.614, Up = 5.254, Turn = -0.0192, Scale = 1.008, Pitch = 0.141, Roll = 0.148 },
		{ Model = "TreeTop", X = 26.879, Along = 230.715, Up = 3.945, Turn = 0.0046, Scale = 1.026, Pitch = -0.174, Roll = 0.0965 },
		{ Model = "Slab", X = 20.68, Along = 243.38, Up = 5.383, Turn = -0.1017, Scale = 0.935, Pitch = -0.125, Roll = 0.1 },
		{ Model = "Log", X = 17.59, Along = 262.309, Up = 7.447, Turn = -0.0309, Scale = 1.038, Pitch = 0.129 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 9
		{ Model = "DomeS", X = -26, Along = 7.6, Up = 0.307, Turn = -0.1497, Scale = 0.911, Pitch = -0.191, Roll = 0.18 },
		{ Model = "RunHull", X = -32.5, Along = 16.677, Up = 0.131, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = -22.7, Along = 28.277, Up = 1.531, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -33.3, Along = 39.877, Up = 2.931, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = -22.7, Along = 51.477, Up = 4.331, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 68.077, Up = 3.731, Turn = 0, Scale = 1.42 },
		{ Model = "Slab", X = -30.632, Along = 84.692, Up = 5.2, Turn = -0.2027, Scale = 0.97, Pitch = -0.193, Roll = 0.239 },
		{ Model = "MesaB", X = -26.1, Along = 98.635, Up = 6.793, Turn = 0.1655, Scale = 0.979, Pitch = -0.232, Roll = 0.19 },
		{ Model = "DomeP", X = -28.004, Along = 112.829, Up = 6.39, Turn = -0.1223, Scale = 0.967, Pitch = -0.185, Roll = -0.0886 },
		{ Model = "Mesa", X = -27.996, Along = 127.009, Up = 5.402, Turn = 0.1244, Scale = 1.029, Pitch = 0.181, Roll = -0.152 },
		{ Model = "Mesa", X = 0, Along = 10, Up = 0.691, Turn = -0.1239, Scale = 0.965, Pitch = 0.188, Roll = -0.0731 },
		{ Model = "RunCliff", X = 4.5, Along = 19.64, Up = 0.691, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -5.3, Along = 31.24, Up = 2.091, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = 5.3, Along = 42.84, Up = 3.491, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -5.3, Along = 54.44, Up = 4.891, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 71.14, Up = 4.291, Turn = 0, Scale = 1.42 },
		{ Model = "TreeTop", X = 0, Along = 87.255, Up = 4.498, Turn = 0.2044, Scale = 0.994, Pitch = -0.157, Roll = -0.0893 },
		{ Model = "BarTrees", X = 0, Along = 99.844, Up = 4.302, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 0, Along = 114.844, Up = 4.302, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 0, Along = 129.844, Up = 4.302, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 0, Along = 154.044, Up = 2.924, Turn = 0, Scale = 1.2 },
		{ Model = "TreeTop", X = 13, Along = 7.3, Up = 0.232, Turn = 0.2023, Scale = 0.958, Pitch = 0.137, Roll = -0.0207 },
		{ Model = "Mesa", X = 21.999, Along = 17.348, Up = 0.977, Turn = 0.0561, Scale = 0.894, Pitch = 0.185, Roll = -0.0399 },
		{ Model = "DomeS", X = 28, Along = 30.264, Up = 1.697, Turn = -0.0444, Scale = 1.014, Pitch = -0.172, Roll = -0.193 },
		{ Model = "PegBranch", X = 23.6, Along = 43.517, Up = 2.375, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 54.717, Up = 3.234, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = 23.6, Along = 65.417, Up = 4.035, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 32.4, Along = 76.417, Up = 5.155, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = 23.6, Along = 87.417, Up = 5.767, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 101.217, Up = 3.767, Turn = -0.1475, Scale = 0.942, Pitch = -0.14, Roll = 0.203 },
		{ Model = "DomeP", X = 28, Along = 115.478, Up = 4.132, Turn = -0.0787, Scale = 0.952, Pitch = 0.161, Roll = -0.132 },
		{ Model = "TreeTop", X = 28.014, Along = 128.886, Up = 4.32, Turn = 0.0414, Scale = 0.996, Pitch = 0.213, Roll = -0.137 },
		{ Model = "RunLong", X = -23.5, Along = 169.77, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 187.747, Up = 4.5, Turn = 0, Scale = 1.12 },
		{ Model = "Log", X = -25.75, Along = 205.887, Up = 3.256, Turn = 0.0954, Scale = 0.955, Pitch = -0.237 },
		{ Model = "DomeS", X = -23.882, Along = 222.571, Up = 2.998, Turn = 0.0476, Scale = 0.918, Pitch = 0.152, Roll = -0.113 },
		{ Model = "SlabB", X = -21.522, Along = 236.524, Up = 3.836, Turn = 0.2008, Scale = 0.929, Pitch = -0.177, Roll = 0.0325 },
		{ Model = "DomeP", X = -18.011, Along = 250.483, Up = 4.93, Turn = 0.1525, Scale = 0.945, Pitch = -0.214, Roll = 0.224 },
		{ Model = "Slab", X = -16.273, Along = 264.7, Up = 6.075, Turn = 0.1751, Scale = 0.978, Pitch = 0.179, Roll = 0.165 },
		{ Model = "PegBranch", X = -4.4, Along = 178.7, Up = 4.843, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 190.1, Up = 5.555, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -4.4, Along = 201.1, Up = 6.631, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = 4.4, Along = 212.2, Up = 7.819, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -4.4, Along = 222.9, Up = 8.97, Turn = 3.142, Scale = 1 },
		{ Model = "DomeS", X = 0, Along = 236.9, Up = 7.174, Turn = -0.0378, Scale = 1.03, Pitch = -0.135, Roll = -0.0605 },
		{ Model = "SlabB", X = 0.006, Along = 251.604, Up = 6.862, Turn = 0.1032, Scale = 0.92, Pitch = -0.221, Roll = 0.0625 },
		{ Model = "TreeTop", X = 0.003, Along = 265.836, Up = 6.593, Turn = -0.1473, Scale = 0.976, Pitch = -0.131, Roll = 0.199 },
		{ Model = "RunHull", X = 32.5, Along = 161.248, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = 22.7, Along = 172.847, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 33.3, Along = 184.447, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = 22.7, Along = 196.048, Up = 8.2, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 28, Along = 212.747, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "DomeP", X = 24.625, Along = 228.262, Up = 8.108, Turn = -0.0021, Scale = 0.973, Pitch = -0.148, Roll = 0.0832 },
		{ Model = "MesaB", X = 22.082, Along = 241.566, Up = 7.519, Turn = 0.0128, Scale = 1.002, Pitch = 0.127, Roll = 0.122 },
		{ Model = "Slab", X = 18.291, Along = 254.921, Up = 7.302, Turn = -0.1773, Scale = 0.917, Pitch = -0.155, Roll = 0.0881 },
		{ Model = "DomeP", X = 16.395, Along = 268.692, Up = 6.749, Turn = -0.0331, Scale = 0.903, Pitch = 0.18, Roll = -0.209 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
	{ -- Stage 10
		{ Model = "DomeS", X = -26, Along = 8.1, Up = 0.945, Turn = -0.0487, Scale = 1.001, Pitch = 0.168, Roll = 0.0309 },
		{ Model = "PegBranch", X = -32.4, Along = 20.786, Up = 1.887, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = -23.6, Along = 31.786, Up = 2.95, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -32.4, Along = 42.986, Up = 3.901, Turn = 3.142, Scale = 1 },
		{ Model = "PegDisc", X = -23.6, Along = 54.386, Up = 5.031, Turn = 0, Scale = 1 },
		{ Model = "PegBranch", X = -32.4, Along = 65.586, Up = 5.787, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 79.486, Up = 3.787, Turn = -0.1185, Scale = 0.892, Pitch = 0.181, Roll = -0.0737 },
		{ Model = "RunLong", X = -23.5, Along = 97.785, Up = 3.787, Turn = 0, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 116.085, Up = 4.287, Turn = 0, Scale = 1.12 },
		{ Model = "DomeP", X = -28, Along = 131.525, Up = 4.111, Turn = -0.1498, Scale = 0.911, Pitch = 0.228, Roll = 0.233 },
		{ Model = "Mesa", X = 0, Along = 10.2, Up = 0.062, Turn = -0.0941, Scale = 0.952, Pitch = 0.211, Roll = -0.0931 },
		{ Model = "RunCliff", X = 4.5, Along = 19.799, Up = 0.062, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -5.3, Along = 31.399, Up = 1.462, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = 5.3, Along = 42.999, Up = 2.862, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -5.3, Along = 54.599, Up = 4.262, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 71.299, Up = 3.662, Turn = 0, Scale = 1.42 },
		{ Model = "DomeP", X = 0, Along = 87.814, Up = 4.292, Turn = -0.1865, Scale = 0.958, Pitch = -0.235, Roll = 0.167 },
		{ Model = "BarTrees", X = 0, Along = 100.172, Up = 4.108, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 0, Along = 115.172, Up = 4.108, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 0, Along = 130.172, Up = 4.108, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 0, Along = 154.372, Up = 2.73, Turn = 0, Scale = 1.2 },
		{ Model = "DomeP", X = 13, Along = 7.3, Up = 0.498, Turn = 0.0249, Scale = 0.899, Pitch = 0.152, Roll = -0.101 },
		{ Model = "TreeTop", X = 22.018, Along = 16.975, Up = 1.147, Turn = 0.0525, Scale = 0.893, Pitch = -0.233, Roll = -0.0418 },
		{ Model = "DomeS", X = 28, Along = 28.885, Up = 1.296, Turn = -0.2028, Scale = 0.934, Pitch = -0.139, Roll = -0.231 },
		{ Model = "RockStairs", X = 28, Along = 48.82, Up = 1.116, Turn = 0, Scale = 1.05 },
		{ Model = "MesaTall", X = 28, Along = 61.525, Up = 11.526, Turn = 0, Scale = 1.25 },
		{ Model = "RopeTrees", X = 28, Along = 66.85, Up = 11.526, Turn = 0, Scale = 1 },
		{ Model = "RopeTrees", X = 28, Along = 108.35, Up = 3.726, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 28, Along = 121.25, Up = 1.705, Turn = 0, Scale = 1.15 },
		{ Model = "RunCliff", X = -23.5, Along = 161.248, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -33.3, Along = 172.847, Up = 5.4, Turn = 3.142, Scale = 1 },
		{ Model = "RunCliff", X = -22.7, Along = 184.447, Up = 6.8, Turn = 0, Scale = 1 },
		{ Model = "RunHull", X = -33.3, Along = 196.048, Up = 8.2, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = -28, Along = 212.747, Up = 7.6, Turn = 0, Scale = 1.42 },
		{ Model = "Log", X = -24.625, Along = 232.362, Up = 5.496, Turn = 0.1494, Scale = 1.02, Pitch = -0.245 },
		{ Model = "DomeP", X = -19.96, Along = 249.121, Up = 5.878, Turn = -0.2046, Scale = 0.992, Pitch = -0.234, Roll = -0.112 },
		{ Model = "Slab", X = -17.224, Along = 263.952, Up = 6.045, Turn = 0.0306, Scale = 0.998, Pitch = 0.219, Roll = 0.0504 },
		{ Model = "Saucer", X = 0, Along = 180.3, Up = 4.5, Turn = 0.1106, Scale = 0.91, Pitch = -0.192, Roll = -0.104 },
		{ Model = "RunHull", X = 4.5, Along = 189.858, Up = 4.5, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 201.458, Up = 5.9, Turn = 3.142, Scale = 1 },
		{ Model = "RunHull", X = 5.3, Along = 213.058, Up = 7.3, Turn = 0, Scale = 1 },
		{ Model = "RunCliff", X = -5.3, Along = 224.658, Up = 8.7, Turn = 3.142, Scale = 1 },
		{ Model = "Saucer", X = 0, Along = 241.357, Up = 8.1, Turn = 0, Scale = 1.42 },
		{ Model = "Log", X = 0, Along = 261.472, Up = 6.146, Turn = -0.1006, Scale = 0.94, Pitch = -0.236 },
		{ Model = "BarTrees", X = 28, Along = 164.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 28, Along = 179.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "BarTrees", X = 28, Along = 194.648, Up = 4, Turn = 0, Scale = 1 },
		{ Model = "LongHouse", X = 28, Along = 218.847, Up = 2.622, Turn = 0, Scale = 1.2 },
		{ Model = "Saucer", X = 21.25, Along = 242.987, Up = 4.617, Turn = -0.077, Scale = 0.977, Pitch = 0.212, Roll = -0.194 },
		{ Model = "Log", X = 17.875, Along = 260.762, Up = 6.137, Turn = -0.0461, Scale = 0.933, Pitch = 0.182 },
		{ Model = "Log", X = -28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = 28, Along = 147, Up = 4, Turn = 0, Scale = 1.15 },
		{ Model = "Log", X = -15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
		{ Model = "Log", X = 15, Along = 155, Up = 4.5, Turn = 1.571, Scale = 1 },
	},
} :: { { Step } }

-- The ropes to slide down in each stage: both ends, as X, Up and Along from the start.
GroveData.Ropes = {
	{  },
	{  },
	{  },
	{ { V(-28, 18.253, 42.165), V(-28, 10.453, 78.332) } },
	{  },
	{ { V(-28, 17.931, 42.943), V(-28, 10.131, 80.887) } },
	{  },
	{ { V(-28, 18.113, 46.104), V(-28, 10.313, 85.826) } },
	{  },
	{ { V(28, 18.826, 66.85), V(28, 11.026, 108.35) } },
} :: { { { Vector3 } } }

-- One line for each piece: model, X, Along, Up, turn, scale and lean.
GroveData.Scenery = [[
LandNear,0,0,0,0,1,0
LandFar,0,0,0,0,1,0
Water,0,0,0,0,1,0
WaterLines,0,0,0,0,1,0
FarCliffs,0,0,0,0,2,0
GreenSky,0,150,-60,0,1.27,0
Planet,300,850,330,0.4,7.5,0.35
RedPlanet,-330,860,250,0,4.2,0
CloudA,-719.03,500.7,150,1.117,3.2,0
CloudB,-492.53,780.41,210,0.663,2.6,0
CloudA,-193.54,926.24,150,0.244,2.8,0
CloudB,166.33,932.52,300,-0.209,3,0
CloudA,447.35,813.23,170,-0.593,2.8,0
CloudB,678.44,573.93,250,-1.012,3.3,0
CloudA,796.96,80.275,190,-1.658,3,0
CloudB,514.23,-462.84,230,-2.443,3.2,0
CloudB,-787.85,11.081,240,1.745,3.1,0
CloudA,-400,-542.82,180,2.618,3,0
CloudA,0,-650,280,-3.142,3,0
Falls,4,398,-6,0,1.25,0
HouseTall,-62,356,-31.574,0.35,1.05,0
HouseLong,70,352,-27.738,-0.4,1,0
CliffB,-128,404,-12.385,0.5,1.3,0
Spire,132,412,-10.884,1,1.35,0
CliffA,-104,70,-20.644,0.3,0.95,0
CliffB,108,128,-27.262,2.2,0.9,0
CliffB,-112,226,-15.879,1.1,1.05,0
CliffA,114,262,-16.759,3.6,1,0
CliffC,104,18,-12.202,5,1,0
CliffB,-150,-40,-22.562,2,1.2,0
CliffA,170,-30,-22.442,0.8,1.4,0
CliffA,-210,150,-20.424,4,1.6,0
CliffB,215,190,-18.311,0.4,1.6,0
Spire,-230,320,-8.951,2,1.6,0
CliffA,240,330,-12.444,1.4,1.8,0
CliffC,-95,-130,-12.034,3,1.2,0
CliffA,95,-140,-9.02,2.6,1.1,0
CliffB,0,-190,-31.286,1.2,1.7,0
Spire,230,60,-12.68,5,1.3,0
House,-72,28,-14.892,1.303,0.8,0
HouseTall,74,72,-15.451,-1.419,0.62,0
HouseLong,-74,128,-20.437,1.679,0.62,0
House,76,196,-27.649,-1.588,0.9,0
House,-72,176,-21.539,1.344,0.7,0
HouseTall,-76,286,-20.863,1.805,0.7,0
House,76,306,-21.287,-1.325,0.8,0
HouseTall,-150,120,-21.12,1.581,0.9,0
House,160,150,-11.896,-1.567,1.2,0
House,66,150,-25.751,-1.782,0.55,0
Trees,-161.21,263.69,-10.107,3.87,1.025,-0.047
Trees,-75.339,310.65,-20.773,2.847,0.9,0.005
Trees,-119.65,284.31,-11.442,3.497,0.939,0.012
Trees,143.33,353.29,-13.031,0.412,0.948,0.031
Trees,160.79,61.973,-9.02,5.549,1.147,-0.001
Trees,-102.19,330.75,-20.601,6.179,1.108,0.025
Trees,-164.72,341.79,-20.876,5.538,0.996,0.01
Trees,112.26,342.98,-14.008,3.357,1.041,-0.022
Trees,142.18,308.62,-17.158,0.596,0.905,-0.041
Trees,158.76,283.83,-18.266,0.956,1.154,0
Trees,-160.28,65.873,-7.529,4.748,0.956,0.015
Trees,159.94,91.151,-11.242,3.392,1.09,0.031
TreeB,-144.26,44.407,-9.089,0.655,0.865,0.012
TreeC,61.313,277.83,-22.643,0.133,1.101,0.022
TreeB,113.04,177.26,-16.072,3.997,1.074,0.014
TreeA,141,199.66,-14.579,0.125,1.02,0.014
TreeB,-95.727,1.021,-23.3,2.054,0.807,-0.017
TreeC,-156.53,31.667,-17.235,4.042,0.856,0.013
TreeC,-146.06,23.452,-18.127,0.113,1.15,0.028
TreeA,161.02,122.16,-15.689,5.601,1.089,0.027
TreeB,141.08,174.09,-14.035,2.332,0.882,-0.001
TreeC,-112.9,307.48,-19.922,0.939,0.869,-0.019
TreeA,129.76,209.79,-14.531,2.674,1.017,-0.03
TreeA,-80.337,6.072,-21.195,4.191,1.282,-0.027
TreeA,84.092,93.138,-22.357,1.76,1.223,0.009
TreeC,-137.68,150.85,-22.516,0.916,0.964,0.018
TreeC,164.87,27.457,-10.95,1.449,1.292,-0.038
TreeB,-162.12,308.75,-17.876,4.09,1.289,0.017
TreeC,-171.28,231.32,-21.05,5.835,1.015,0.027
TreeA,59.857,258.03,-24.381,2.855,1.177,0.026
TreeC,-63.013,80.771,-20.015,1.858,0.888,-0.005
TreeB,129.65,73.806,-10.264,0.849,1.151,-0.015
TreeA,163.44,359.1,-13.196,3.872,1.209,-0.049
TreeC,-98.548,164.9,-20.431,1.27,1.256,-0.026
TreeB,-168.2,15.348,-16.594,2.661,1.216,0.004
TreeC,-156.57,189.05,-22.274,1.07,0.831,-0.049
TreeA,99.265,86.876,-22.386,1.657,1.014,-0.034
TreeB,-131.98,311.36,-18.945,0.249,0.85,0.047
TreeA,162.07,339.6,-13.212,1.967,1.239,0.034
TreeB,92.646,318.06,-19.074,1.429,1.012,-0.024
TreeA,168.58,259.15,-10.981,2.614,1.269,-0.027
TreeA,-94.403,112.76,-18.603,3.565,1.148,0.043
TreeB,152.61,245.77,-12.994,1.927,0.931,0.022
TreeC,-95.317,-15.222,-24.422,2.679,1.079,-0.023
TreeB,-88.411,-61.75,-12.322,5.169,0.924,-0.031
TreeB,-99.576,-34.885,-21.971,4.819,1.242,0.036
TreeB,103.2,-53.86,-9.516,5.662,1.041,-0.03
TreeA,69.042,110.54,-25.277,1.253,0.872,0.023
TreeA,-85.383,189.76,-15.328,6.136,0.88,-0.014
TreeB,-165.47,369.01,-19.556,3.9,1.203,-0.023
TreeB,141.68,218.62,-14.565,5.764,1.229,0.048
TreeA,-118.08,352.89,-20.938,1.819,0.804,-0.023
TreeB,-151.39,178.36,-21.756,4.534,0.959,-0.05
TreeA,80.782,-39.559,-17.687,5.091,0.814,-0.043
TreeC,-159.76,214.81,-12.864,5.873,1.084,0.034
TreeA,-104.98,270.93,-12.393,2.041,0.996,0.018
Rocks,-106.11,354.34,-21.02,6.074,0.782,-0.005
Rocks,-111.64,-1.914,-23.934,4.73,1.058,0.028
Rocks,-109.77,145.91,-22.36,2.882,1.092,-0.028
Rocks,-139.62,266.72,-11.136,3.376,0.862,0.033
Rocks,-142.1,330.26,-21.931,3.995,1.317,-0.001
Rocks,-106.88,17.875,-22.73,3.129,0.759,-0.027
Rocks,-146.77,292.46,-10.15,4.555,0.878,-0.015
Rocks,131.11,160.03,-12.867,5.774,0.748,-0.041
Rocks,128.86,185.96,-14.74,2.515,1.048,-0.045
Rocks,-68.426,100.75,-18.941,3.924,1.354,0.032
Rocks,121.4,317.67,-17.483,1.721,0.783,-0.043
Rocks,136.85,328.56,-14.459,4.586,1.03,0.04
Grass,-67.049,237.57,-21.657,5.2,1.153,-0.034
Grass,-79.918,259.59,-21.642,6.002,1.031,0.015
Grass,104.07,64.125,-10.615,0.479,0.815,-0.038
Grass,94.859,169.56,-25.304,0.818,1.014,0.036
Grass,-90,149,-20.58,4.805,0.981,-0.013
Grass,69.147,54.987,-18.013,4.599,0.837,-0.006
Grass,109.2,211.74,-17.308,1.567,0.818,0.042
Grass,-78.715,-16.794,-15.512,5.569,0.816,-0.018
Grass,-66.116,51.784,-20.282,1.025,0.989,0.048
Grass,62.096,88.092,-24.021,2.021,1.082,-0.03
Grass,109.48,304.3,-19.647,4.265,0.879,-0.018
Grass,-66.384,218.6,-21.76,4.635,0.815,-0.023
Grass,-99.542,292.46,-19.886,4.918,0.903,-0.027
Grass,-62.503,264.97,-21.82,4.053,0.843,0.033
Grass,65.255,227.71,-25.412,5.525,0.874,-0.024
Grass,-71.68,149.51,-19.425,0.47,0.872,0.047
]]

return GroveData
