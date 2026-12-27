-- ФОРМЫ ЭФФЕКТОВ: звенья разлома. Файл пишет tools/model/fx_forms.py, руками не править.
-- 2 форм, 48 треугольников. Собирает их MeshKit, рисует client/Forms.luau.
return {
-- те же формы из отрезков для игры без Mesh API: откуда, куда, ширина, толщина
bones = {
	chasm1 = { { 0, 0, 0.02, 0, 0, -1.02, 0.8, 0.02 } },
	chasm2 = { { 0, 0, 0.02, 0, 0, -1.02, 0.8, 0.02 } },
},
grain = 12,
-- краска: свет и тень
paints = {
	{ "FFFFFF", "FFFFFF" }, -- One
},
pieces = {
	{ joint = "chasm1", finish = "gem", at = { 0.0303, 0.0000, -0.5000 }, size = { 3.4712, 0.0080, 1.0000 }, verts = 36, faces = 24, from = 0 },
	{ joint = "chasm2", finish = "gem", at = { 0.0397, 0.0000, -0.5000 }, size = { 3.3727, 0.0080, 1.0000 }, verts = 36, faces = 24, from = 420 },
},
data = [[
EGz/////C3aP/////wsWev//CtULa0v//wrVCw+p///QjAsZdP//0IwLTX7//w1tC5hT//8NbQtGtf//Yi0LY3v//2ItC3aP//8BAAsQbP//AQALeJ7//7ueC/////+eNwt4nv//xnULIlz///h+CyJc//8DVgsB
AP//IgoLEGwBAP//CxZ6AQAK1Qt2jwEA//8La0sBAArVCw+pAQDQjAsZdAEA0IwLTX4BAA1tC5hTAQANbQtGtQEAYi0LY3sBAGItC3aPAQABAAsQbAEAAQALeJ4BALueC3ieAQDGdQv//wEAnjcLIlwBAPh+CwEA
AQAiCgsiXAEAA1YLAAAAAQACAAAAAAIAAwAAAwACAAQAAAMABAAFAAAFAAQABgAABQAGAAcAAAcABgAIAAAHAAgACQAACQAIAAoAAAkACgALAAAMAA0ADgAADwAQABEAABIAEwAUAAASABUAEwAAFQAWABMAABUA
FwAWAAAXABgAFgAAFwAZABgAABkAGgAYAAAZABsAGgAAGwAcABoAABsAHQAcAAAeAB8AIAAAIQAiACMAxmr/////CzWP/////wtiev//TMALNUH//0zAC72b//8NpgvDfP//DaYLSX7//wtrC7FA//8Laws0sv//
iiwLhof//4osCzWP//8BAAvGav//AQALi5X///i3C/////+wVwuLlf//A48LAk3///Z8CwJN//8BVAsBAP//Vx8LxmoBAP//C2J6AQBMwAs1jwEA//8LNUEBAEzAC72bAQANpgvDfAEADaYLSX4BAAtrC7FAAQAL
aws0sgEAiiwLhocBAIosCzWPAQABAAvGagEAAQALi5UBAPi3C4uVAQADjwv//wEAsFcLAk0BAPZ8CwEAAQBXHwsCTQEAAVQLAAAAAQACAAAAAAIAAwAAAwACAAQAAAMABAAFAAAFAAQABgAABQAGAAcAAAcABgAI
AAAHAAgACQAACQAIAAoAAAkACgALAAAMAA0ADgAADwAQABEAABIAEwAUAAASABUAEwAAFQAWABMAABUAFwAWAAAXABgAFgAAFwAZABgAABkAGgAYAAAZABsAGgAAGwAcABoAABsAHQAcAAAeAB8AIAAAIQAiACMA
]],
}
