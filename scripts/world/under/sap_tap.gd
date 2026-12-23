class_name SapTap
extends Interactable
## The tap the Rootways' sap comes from (step 434): a wooden spile driven into a root as thick as a man.

func _ready() -> void:
	talk_range = 2.3
	BellKit.rod(self, Vector3(-1.4, 0.2, -1.6), Vector3(-0.2, 1.3, 0), 0.55, BarrowKit.root())
	BellKit.rod(self, Vector3(-0.2, 1.3, 0), Vector3(-1.6, 2.6, 1.2), 0.45, BarrowKit.root())
	BellKit.rod(self, Vector3(-0.1, 1.15, 0), Vector3(0.7, 0.9, 0), 0.13, EnvMaterials.flat(Color(0.5, 0.4, 0.26)))
	BellKit.rod(self, Vector3(0.35, 0.95, -0.35), Vector3(0.35, 1.15, 0.35), 0.06, BellKit.bronze())
	BellKit.part(self, BarrowKit.ball(), EnvMaterials.flat(BarrowKit.SAP, BarrowKit.SAP, 1.2), Vector3(0.72, 0.8, 0), Vector3(0.16, 0.24, 0.16))
	BarrowKit.sign_text(self, "Sap tap", Color(0.8, 1.0, 0.6), 2.7, 40)


func prompt() -> String:
	return "open the tap"


func map_icon() -> String:
	return "lever" if enabled else ""
