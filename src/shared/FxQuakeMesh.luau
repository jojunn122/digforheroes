-- ФОРМЫ ЭФФЕКТОВ: мелкие осколки неба. Файл пишет tools/model/fx_forms.py, руками не править.
-- 44 форм, 424 треугольников. Собирает их MeshKit, рисует client/Forms.luau.
return {
glass = 44,
-- те же формы из отрезков для игры без Mesh API: откуда, куда, ширина, толщина
bones = {
	glass1 = { { 0.166, 0.018, -0.261, 0.276, 0.191, -0.167, 0.17, 0.03 } },
	glass2 = { { 0.452, 0.041, -0.11, 0.499, 0.321, -0.061, 0.17, 0.03 } },
	glass3 = { { 0.724, 0.071, -0.027, 0.714, 0.305, -0.018, 0.17, 0.03 } },
	glass4 = { { 0.126, 0.121, -0.258, 0.137, 0.31, -0.166, 0.17, 0.03 } },
	glass5 = { { 0.318, 0.25, -0.138, 0.477, 0.36, -0.064, 0.17, 0.03 } },
	glass6 = { { 0.292, 0.272, -0.138, 0.312, 0.563, -0.052, 0.17, 0.03 } },
	glass7 = { { 0.528, 0.378, -0.047, 0.682, 0.359, -0.02, 0.17, 0.03 } },
	glass8 = { { 0.491, 0.427, -0.047, 0.42, 0.749, -0.01, 0.17, 0.03 } },
	glass9 = { { 0.039, 0.152, -0.268, -0.065, 0.344, -0.161, 0.17, 0.03 } },
	glass10 = { { 0.154, 0.384, -0.134, 0.289, 0.586, -0.049, 0.17, 0.03 } },
	glass11 = { { 0.109, 0.389, -0.136, -0.042, 0.668, -0.046, 0.17, 0.03 } },
	glass12 = { { 0.32, 0.648, -0.031, 0.388, 0.789, -0.007, 0.17, 0.03 } },
	glass13 = { { 0.258, 0.672, -0.032, -0.08, 1.019, -0.005, 0.17, 0.03 } },
	glass14 = { { -0.05, 0.16, -0.265, -0.21, 0.323, -0.147, 0.17, 0.03 } },
	glass15 = { { -0.13, 0.397, -0.129, -0.418, 0.49, -0.05, 0.17, 0.03 } },
	glass16 = { { -0.149, 0.113, -0.253, -0.371, 0.141, -0.14, 0.17, 0.03 } },
	glass17 = { { -0.273, 0.364, -0.114, -0.447, 0.477, -0.048, 0.17, 0.03 } },
	glass18 = { { -0.28, 0.324, -0.119, -0.525, 0.185, -0.072, 0.17, 0.03 } },
	glass19 = { { -0.5, 0.527, -0.032, -0.629, 0.72, -0.005, 0.17, 0.03 } },
	glass20 = { { -0.511, 0.465, -0.034, -0.742, 0.272, -0.016, 0.17, 0.03 } },
	glass21 = { { -0.19, 0.023, -0.247, -0.355, -0.098, -0.152, 0.17, 0.03 } },
	glass22 = { { -0.436, 0.137, -0.112, -0.552, 0.153, -0.07, 0.17, 0.03 } },
	glass23 = { { -0.442, 0.096, -0.111, -0.638, -0.169, -0.045, 0.17, 0.03 } },
	glass24 = { { -0.604, 0.161, -0.056, -0.765, 0.22, -0.018, 0.17, 0.03 } },
	glass25 = { { -0.628, 0.091, -0.056, -1.002, -0.319, -0.008, 0.17, 0.03 } },
	glass26 = { { -0.178, -0.055, -0.251, -0.315, -0.262, -0.135, 0.17, 0.03 } },
	glass27 = { { -0.39, -0.161, -0.126, -0.408, -0.39, -0.071, 0.17, 0.03 } },
	glass28 = { { -0.685, -0.315, -0.029, -0.733, -0.959, -0.005, 0.17, 0.03 } },
	glass29 = { { -0.108, -0.164, -0.245, -0.078, -0.376, -0.145, 0.17, 0.03 } },
	glass30 = { { -0.34, -0.325, -0.106, -0.391, -0.423, -0.068, 0.17, 0.03 } },
	glass31 = { { -0.3, -0.355, -0.104, -0.091, -0.697, -0.035, 0.17, 0.03 } },
	glass32 = { { -0.01, -0.168, -0.262, 0.111, -0.322, -0.166, 0.17, 0.03 } },
	glass33 = { { -0.059, -0.458, -0.113, -0.05, -0.714, -0.035, 0.17, 0.03 } },
	glass34 = { { -0.019, -0.432, -0.119, 0.267, -0.552, -0.057, 0.17, 0.03 } },
	glass35 = { { -0.06, -0.797, -0.019, -0.126, -1.054, -0.003, 0.17, 0.03 } },
	glass36 = { { -0.008, -0.745, -0.023, 0.25, -0.687, -0.026, 0.17, 0.03 } },
	glass37 = { { 0.103, -0.133, -0.263, 0.277, -0.203, -0.165, 0.17, 0.03 } },
	glass38 = { { 0.19, -0.352, -0.135, 0.53, -0.369, -0.05, 0.17, 0.03 } },
	glass39 = { { 0.375, -0.565, -0.039, 0.74, -0.502, -0.007, 0.17, 0.03 } },
	glass40 = { { 0.181, -0.073, -0.247, 0.403, -0.017, -0.137, 0.17, 0.03 } },
	glass41 = { { 0.351, -0.226, -0.132, 0.56, -0.343, -0.048, 0.17, 0.03 } },
	glass42 = { { 0.361, -0.18, -0.134, 0.672, 0.002, -0.044, 0.17, 0.03 } },
	glass43 = { { 0.621, -0.376, -0.03, 0.783, -0.466, -0.005, 0.17, 0.03 } },
	glass44 = { { 0.623, -0.319, -0.032, 0.819, -0.046, -0.012, 0.17, 0.03 } },
},
grain = 12,
-- краска: свет и тень
paints = {
	{ "FFFFFF", "54483C" }, -- Bark
	{ "FFFFFF", "9A3F6A" }, -- Bloom
	{ "FFFFFF", "7F93B8" }, -- Fog
	{ "E9FAFF", "0E4FC8" }, -- Ice
	{ "D6F1FF", "0F3F9E" }, -- Mirror
	{ "FFFFFF", "FFFFFF" }, -- One
	{ "FFFFFF", "6F8FD8" }, -- Water
},
pieces = {
	{ joint = "glass1", finish = "gem", at = { 0.2808, 0.1048, -0.1983 }, size = { 0.2977, 0.2159, 0.1928 }, verts = 8, faces = 12, from = 0 },
	{ joint = "glass10", finish = "gem", at = { 0.1277, 0.5337, -0.0887 }, size = { 0.3571, 0.3489, 0.1567 }, verts = 6, faces = 8, from = 140 },
	{ joint = "glass11", finish = "gem", at = { 0.0240, 0.5281, -0.0912 }, size = { 0.2069, 0.3489, 0.1567 }, verts = 6, faces = 8, from = 238 },
	{ joint = "glass12", finish = "gem", at = { 0.1430, 0.8474, -0.0176 }, size = { 0.5075, 0.4346, 0.0774 }, verts = 6, faces = 8, from = 336 },
	{ joint = "glass13", finish = "gem", at = { 0.0890, 0.8454, -0.0182 }, size = { 0.4217, 0.4346, 0.0774 }, verts = 6, faces = 8, from = 434 },
	{ joint = "glass14", finish = "gem", at = { -0.1295, 0.2414, -0.2056 }, size = { 0.2000, 0.2533, 0.1917 }, verts = 8, faces = 12, from = 532 },
	{ joint = "glass15", finish = "gem", at = { -0.2647, 0.5316, -0.0859 }, size = { 0.3792, 0.3429, 0.1495 }, verts = 8, faces = 12, from = 672 },
	{ joint = "glass16", finish = "gem", at = { -0.2601, 0.1928, -0.1963 }, size = { 0.2782, 0.2889, 0.1845 }, verts = 8, faces = 12, from = 812 },
	{ joint = "glass17", finish = "gem", at = { -0.4043, 0.3340, -0.0809 }, size = { 0.3060, 0.3151, 0.1273 }, verts = 6, faces = 8, from = 952 },
	{ joint = "glass18", finish = "gem", at = { -0.4029, 0.2450, -0.0955 }, size = { 0.3060, 0.1928, 0.1020 }, verts = 6, faces = 8, from = 1050 },
	{ joint = "glass19", finish = "gem", at = { -0.6281, 0.5031, -0.0181 }, size = { 0.2890, 0.4825, 0.0780 }, verts = 6, faces = 8, from = 1148 },
	{ joint = "glass2", finish = "gem", at = { 0.5086, 0.1812, -0.0898 }, size = { 0.4042, 0.3495, 0.1590 }, verts = 8, faces = 12, from = 1246 },
	{ joint = "glass20", finish = "gem", at = { -0.6262, 0.3315, -0.0380 }, size = { 0.2890, 0.3151, 0.0918 }, verts = 6, faces = 8, from = 1386 },
	{ joint = "glass21", finish = "gem", at = { -0.2827, 0.0106, -0.1960 }, size = { 0.2394, 0.2468, 0.1835 }, verts = 8, faces = 12, from = 1484 },
	{ joint = "glass22", finish = "gem", at = { -0.5444, -0.0202, -0.0763 }, size = { 0.2456, 0.3503, 0.1264 }, verts = 6, faces = 8, from = 1624 },
	{ joint = "glass23", finish = "gem", at = { -0.5264, -0.0366, -0.0851 }, size = { 0.2729, 0.3309, 0.1406 }, verts = 6, faces = 8, from = 1722 },
	{ joint = "glass24", finish = "gem", at = { -0.8174, -0.0660, -0.0314 }, size = { 0.4668, 0.5862, 0.1033 }, verts = 6, faces = 8, from = 1820 },
	{ joint = "glass25", finish = "gem", at = { -0.8149, -0.1136, -0.0319 }, size = { 0.4668, 0.5123, 0.1033 }, verts = 6, faces = 8, from = 1918 },
	{ joint = "glass26", finish = "gem", at = { -0.2464, -0.1586, -0.1928 }, size = { 0.2531, 0.2579, 0.1896 }, verts = 8, faces = 12, from = 2016 },
	{ joint = "glass27", finish = "gem", at = { -0.5035, -0.2756, -0.0844 }, size = { 0.3133, 0.2868, 0.1406 }, verts = 8, faces = 12, from = 2156 },
	{ joint = "glass28", finish = "gem", at = { -0.7373, -0.6372, -0.0310 }, size = { 0.6154, 0.8054, 0.1026 }, verts = 8, faces = 12, from = 2296 },
	{ joint = "glass29", finish = "gem", at = { -0.1806, -0.2701, -0.1964 }, size = { 0.2887, 0.2655, 0.1968 }, verts = 8, faces = 12, from = 2436 },
	{ joint = "glass3", finish = "gem", at = { 0.6806, 0.1834, -0.0302 }, size = { 0.3215, 0.3494, 0.0852 }, verts = 8, faces = 12, from = 2576 },
	{ joint = "glass30", finish = "gem", at = { -0.2351, -0.5260, -0.0679 }, size = { 0.3254, 0.4275, 0.1299 }, verts = 6, faces = 8, from = 2716 },
	{ joint = "glass31", finish = "gem", at = { -0.1953, -0.5256, -0.0757 }, size = { 0.2617, 0.4275, 0.1424 }, verts = 6, faces = 8, from = 2814 },
	{ joint = "glass32", finish = "gem", at = { 0.0320, -0.2661, -0.2044 }, size = { 0.1885, 0.2749, 0.1861 }, verts = 8, faces = 12, from = 2912 },
	{ joint = "glass33", finish = "gem", at = { 0.1192, -0.5862, -0.0741 }, size = { 0.3580, 0.3195, 0.1424 }, verts = 6, faces = 8, from = 3052 },
	{ joint = "glass34", finish = "gem", at = { 0.1237, -0.4611, -0.0977 }, size = { 0.3580, 0.2120, 0.1414 }, verts = 6, faces = 8, from = 3150 },
	{ joint = "glass35", finish = "gem", at = { 0.0688, -0.8891, -0.0131 }, size = { 0.4059, 0.3940, 0.0680 }, verts = 6, faces = 8, from = 3248 },
	{ joint = "glass36", finish = "gem", at = { 0.1329, -0.6675, -0.0331 }, size = { 0.3474, 0.1693, 0.0653 }, verts = 6, faces = 8, from = 3346 },
	{ joint = "glass37", finish = "gem", at = { 0.1903, -0.2126, -0.2141 }, size = { 0.2170, 0.2492, 0.1669 }, verts = 8, faces = 12, from = 3444 },
	{ joint = "glass38", finish = "gem", at = { 0.3600, -0.3935, -0.0923 }, size = { 0.4241, 0.3375, 0.1504 }, verts = 8, faces = 12, from = 3584 },
	{ joint = "glass39", finish = "gem", at = { 0.5451, -0.5259, -0.0232 }, size = { 0.4805, 0.2878, 0.0845 }, verts = 8, faces = 12, from = 3724 },
	{ joint = "glass4", finish = "gem", at = { 0.1721, 0.2153, -0.2183 }, size = { 0.2211, 0.2368, 0.1704 }, verts = 8, faces = 12, from = 3864 },
	{ joint = "glass40", finish = "gem", at = { 0.2915, -0.1068, -0.1981 }, size = { 0.2775, 0.1939, 0.1928 }, verts = 8, faces = 12, from = 4004 },
	{ joint = "glass41", finish = "gem", at = { 0.5196, -0.1709, -0.0870 }, size = { 0.3891, 0.3738, 0.1557 }, verts = 6, faces = 8, from = 4144 },
	{ joint = "glass42", finish = "gem", at = { 0.5162, -0.0891, -0.0889 }, size = { 0.3891, 0.2272, 0.1557 }, verts = 6, faces = 8, from = 4242 },
	{ joint = "glass43", finish = "gem", at = { 0.7228, -0.2511, -0.0178 }, size = { 0.2439, 0.4532, 0.0754 }, verts = 6, faces = 8, from = 4340 },
	{ joint = "glass44", finish = "gem", at = { 0.7210, -0.1661, -0.0218 }, size = { 0.2439, 0.3738, 0.0688 }, verts = 6, faces = 8, from = 4438 },
	{ joint = "glass5", finish = "gem", at = { 0.3976, 0.4178, -0.0929 }, size = { 0.1988, 0.3642, 0.1518 }, verts = 6, faces = 8, from = 4536 },
	{ joint = "glass6", finish = "gem", at = { 0.2299, 0.4172, -0.0952 }, size = { 0.1693, 0.3642, 0.1518 }, verts = 6, faces = 8, from = 4634 },
	{ joint = "glass7", finish = "gem", at = { 0.5613, 0.5703, -0.0278 }, size = { 0.2809, 0.4263, 0.0897 }, verts = 6, faces = 8, from = 4732 },
	{ joint = "glass8", finish = "gem", at = { 0.4128, 0.5883, -0.0283 }, size = { 0.1738, 0.4028, 0.0897 }, verts = 6, faces = 8, from = 4830 },
	{ joint = "glass9", finish = "gem", at = { 0.0257, 0.2483, -0.2147 }, size = { 0.2069, 0.2397, 0.1777 }, verts = 8, faces = 12, from = 4928 },
},
data = [[
UxEBAAEAC///sASSxQv//7AE//8LUxEBAG46C5eH//+gmwuXh///DdYLAQC8bMoFCwEAvGw3QAsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQABgAHAAUEAAcABQAFBgAAAAMABQYAAwAHAAUAAAQAAQAF
AAAGAAQABQMAAgAFAAUDAAUABwCchgEAAQAL//+kuDKuC///pLgP9guchgEA3kcLAQD//yK4CwEA/////wsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQAAAADAAUEAAMABQAFAAAEAAEABQMAAgAFAP//
AQABAAu7F///IrgLuxf/////C///AQDeRwsBAMcWzwsLAQDHFqxTCwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAvNQBAAEAC///zWd9Ywv//81nGPULvNQB
AJuRCwEA//9lbgsBAP////8LBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAAAAwAFBAADAAUABQAABAABAAUDAAIABQD//wEAAQALAQD//2VuCwEA/////wv//wEAm5ELQydIOSMUC0MnSDm+pQsFAAAB
AAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQAAAADAAUEAAMABQAFAAAEAAEABQMAAgAFAP//VxkBAAsitv//jbALIrb//1PrC///VxnGOgsBALHmOsULAQCx5v//C1iVAQAvEAtYlQEA9EoLBQAAAQACAAUAAAIA
AwAFAQAEAAUABQEABQACAAUEAAYABwAFBAAHAAUABQYAAAADAAUGAAMABwAFAAAEAAEABQAABgAEAAUDAAIABQAFAwAFAAcADPOzEgEAC/////+ptAv///////8LDPOzEldLCwEA3Wk2qQsBAN1pjPQL+pIBAIEa
C/qSAQDYZQsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQABgAHAAUEAAcABQAFBgAAAAMABQYAAwAHAAUAAAQAAQAFAAAGAAQABQMAAgAFAAUDAAUABwD//781AQALoJT//x28C6CU//8t+Qv//781Ej0L
AQA0Ve7CCwEANFX//wsW1gEANQoLFtYBAEZHCwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAGAAcABQQABwAFAAUGAAAAAwAFBgADAAcABQAABAABAAUAAAYABAAFAwACAAUABQMABQAHAP//04wBAAvf
Sf//jKcL30n/////C///04x0WAsBAAEArXQLAQABACDNCwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUA/////wEACwEAyRmckQsBAMkZ//8L/////2RuC+J4
AQBVDAvieAEAuHoLBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAAAAwAFBAADAAUABQAABAABAAUDAAIABQD///9/AQAL1HD//4RvC9Rw/////wv///9/fJALAQABAPFJCwEAAQBr2gsFAAABAAIABQAA
AgADAAUBAAQABQAFAQAFAAIABQQAAAADAAUEAAMABQAFAAAEAAEABQMAAgAFAK9YAQDdMgv//2EYJ7kL//9hGP//C69YAQC1eQvqff//dpQL6n3//03bCwEAPZsBAAsBAD2b2UYLBQAAAQACAAUAAAIAAwAFAQAE
AAUABQEABQACAAUEAAYABwAFBAAHAAUABQYAAAADAAUGAAMABwAFAAAEAAEABQAABgAEAAUDAAIABQAFAwAFAAcA/////45GCwEACTxUhQsBAAk8//8L/////znBC8qxAQABAAvKsQEArHoLBQAAAQACAAUAAAIA
AwAFAQAEAAUABQEABQACAAUEAAAAAwAFBAADAAUABQAABAABAAUDAAIABQC6+ESc4QgLAQD//5rCCwEA/////wu6+EScRkYLOR0BAMSuCzkdAQAp7Av//1thAQAL//9bYWY9CwUAAAEAAgAFAAACAAMABQEABAAF
AAUBAAUAAgAFBAAGAAcABQQABwAFAAUGAAAAAwAFBgADAAcABQAABAABAAUAAAYABAAFAwACAAUABQMABQAHAP//z/EBAAtkaf//oWsLZGn//8TEC///z/EkWQsBAAEA3KYLAQABAP//CwUAAAEAAgAFAAACAAMA
BQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAXeb//+QZCwEAAQDfrwsBAAEA//8LXeb//wRqC///BUEBAAv//wVBIVALBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAAAAwAF
BAADAAUABQAABAABAAUDAAIABQD//7nfAQAL8JH//452C/CR//+h4wv//7nfFG0LAQABAOySCwEAAQD//wsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQAAAADAAUEAAMABQAFAAAEAAEABQMAAgAFAP//
//8BAAsBAAEA7JILAQABAP//C/////8UbQuPyPhQfEgLj8j4UI+1CwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAktb//wEACwEAzqIaqQsBAM6iguQLktb/
/2k7C88oAQCXxAvPKAEA//8L//9LnDkLC///S5yhRgsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQABgAHAAUEAAcABQAFBgAAAAMABQYAAwAHAAUAAAQAAQAFAAAGAAQABQMAAgAFAAUDAAUABwAI3///
AQALAQAAtd+vCwEAALX//wsI3///IVAL/8sBANd7C//LAQD3ywv//6RtFCUL//+kbTR1CwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAGAAcABQQABwAFAAUGAAAAAwAFBgADAAcABQAABAABAAUAAAYA
BAAFAwACAAUABQMABQAHACeY//9MRwsBAH7MN5ILAQB+zP//CyeY//8TtQsdfwEAN5ILHX8BAP//C///ib8BAAv//4m/yW0LBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAYABwAFBAAHAAUABQYAAAAD
AAUGAAMABwAFAAAEAAEABQAABgAEAAUDAAIABQAFAwAFAAcApLz//zUUCwEANmjFxgsBADZo//8LpLz//29NC7reAQCGtgu63gEAwO8L//9z9QEAC///c/U7OQsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIA
BQQABgAHAAUEAAcABQAFBgAAAAMABQYAAwAHAAUAAAQAAQAFAAAGAAQABQMAAgAFAAUDAAUABwCQo0cYdUQL//8BANZ7C///AQD//wuQo0cYnsgLjJnG7p5lC4yZxu7H6QsBAP//AQALAQD//yqECwUAAAEAAgAF
AAACAAMABQEABAAFAAUBAAUAAgAFBAAGAAcABQQABwAFAAUGAAAAAwAFBgADAAcABQAABAABAAUAAAYABAAFAwACAAUABQMABQAHABIy//8BAAsBAHG23V0LAQBxtoq0CxIy//+uVgv//wEAUqkL//8BAP//CwUA
AAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAAQD//3QWC///AQDssAv//wEA//8LAQD//4hlC6v1R78BAAur9Ue/FE8LBQAAAQACAAUAAAIAAwAFAQAEAAUABQEA
BQACAAUEAAAAAwAFBAADAAUABQAABAABAAUDAAIABQD1MhPtYwILAQABAHbDCwEAAQD//wv1MhPt7D4L//+GObCnC///hjk55Atptv//AQALabb//4o8CwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAG
AAcABQQABwAFAAUGAAAAAwAFBgADAAcABQAABAABAAUAAAYABAAFAwACAAUABQMABQAHAAEA//8BAAuOBwEA7LALjgcBAP//CwEA//8UTwv//6KHuYoL//+ih8zZCwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUA
AgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAAQBmtY8kC///AQBTsAv//wEA//8LAQBmtTt0C8mG//8BAAvJhv//rU8LBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAAAAwAFBAADAAUABQAABAAB
AAUDAAIABQAKNATRxQ0LAQABAD1aCwEAAQD//wsKNATRh7ML/////wEAC//////DpQsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQAAAADAAUEAAMABQAFAAAEAAEABQMAAgAFAAEAAQBjUwtI7l9tDUUL
SO5fbanxCwEAAQD//wv/////AQAL/////52sCwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAAQDz2gEAC+k/AQD0ugvpPwEAcf4LAQDz2n5DC///64CCvAv/
/+uA//8LB0z//48WCwdM//8MWgsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQABgAHAAUEAAcABQAFBgAAAAMABQYAAwAHAAUAAAQAAQAFAAAGAAQABQMAAgAFAAUDAAUABwABAMygAQALUmYBAL2lC1Jm
AQCg8AsBAMyg5EoL///RkBy1C///0ZD//wtPYv//uwELT2L//55MCwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAGAAcABQQABwAFAAUGAAAAAwAFBgADAAcABQAABAABAAUAAAYABAAFAwACAAUABQMA
BQAHANEMOFYBAAsBAAEAVjULAQABAKq6C9EMOFZVhQv//9+bq3oL///fm///C3WU//9fGwt1lP//sqALBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAYABwAFBAAHAAUABQYAAAADAAUGAAMABwAFAAAE
AAEABQAABgAEAAUDAAIABQAFAwAFAAcAdkkBAKsSC///ToYnvAv//06GPv4LdkkBAMJUC+NY///ovQvjWP////8LAQBVHgEACwEAVR4YQgsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQABgAHAAUEAAcA
BQAFBgAAAAMABQYAAwAHAAUAAAQAAQAFAAAGAAQABQMAAgAFAAUDAAUABwAMAEyjSxALyowBAPWfC8qMAQBi2gsMAEyjuEoL/////5LFC////////wsBAMj6AQALAQDI+m46CwUAAAEAAgAFAAACAAMABQEABAAF
AAUBAAUAAgAFBAAGAAcABQQABwAFAAUGAAAAAwAFBgADAAcABQAABAABAAUAAAYABAAFAwACAAUABQMABQAHAAEAYmQBAAvkqwEAP60L5KsBAJP1CwEAYmRVSAv/////q7cL////////CwUAAAEAAgAFAAACAAMA
BQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAAQABAAEAC/////+rtwv///////8LAQABAFVICzBSgNqRLgswUoDa5HYLBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAAAAwAF
BAADAAUABQAABAABAAUDAAIABQABAJg/AQAL3NMBALZqC9zTAQD//wsBAJg/SpUL/////xNUC/////9d6QsFAAABAAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQAAAADAAUEAAMABQAFAAAEAAEABQMAAgAFAAEA
AQABAAv//07pO1wL//9O6f//CwEAAQDFowsrhv//mxcLK4b//1+7CwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUAAQABAAEAC///tmB7mwv//7Zgq+ULAQAB
ADJKCycg///OtQsnIP////8LBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAAAAwAFBAADAAUABQAABAABAAUDAAIABQBA2gEAAQAL/////861C////////wtA2gEAMkoLAQAeT/kBCwEAHk8qTAsFAAAB
AAIABQAAAgADAAUBAAQABQAFAQAFAAIABQQAAAADAAUEAAMABQAFAAAEAAEABQMAAgAFAEVQHg4BAAv//wEAlGAL//8BAC7eC0VQHg6bfQsBAP//ZYILAQD/////CwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUA
AgAFBAAAAAMABQQAAwAFAAUAAAQAAQAFAwACAAUA//8BAAEAC09+//9lggtPfv////8L//8BAJt9CwEAApCTLAsBAAKQLaoLBQAAAQACAAUAAAIAAwAFAQAEAAUABQEABQACAAUEAAAAAwAFBAADAAUABQAABAAB
AAUDAAIABQAFoQEAAQAL///b3i62C///296V9QsFoQEAaD8LAQD//5jACwEA/////wtlR0UMJAILZUdFDIpBCwUAAAEAAgAFAAACAAMABQEABAAFAAUBAAUAAgAFBAAGAAcABQQABwAFAAUGAAAAAwAFBgADAAcA
BQAABAABAAUAAAYABAAFAwACAAUABQMABQAHAA
]],
}
