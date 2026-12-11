extends RefCounted

const ITEMS := {
	"wood": {
		"name": "Madeira",
		"description": "Madeira recolhida no mar ou cortada nas ilhas. Serve para fabricar ferramentas e estruturas.",
		"icon": preload("res://assets/ui/items/wood.png"),
	},
	"fish": {
		"name": "Peixe",
		"description": "Peixe fresco do recife. Comer recupera 30 pontos de fome. Também serve de isca na criação da vara.",
		"icon": preload("res://assets/ui/items/fish.png"),
	},
	"paddle": {
		"name": "Remo",
		"description": "Reme pela borda esquerda ou direita do convés. Segure o botão esquerdo para avançar e virar para o lado da remada ou o direito para dar ré.",
		"icon": preload("res://assets/ui/items/paddle.png"),
	},
	"chest": {
		"name": "Baú de armazenamento",
		"description": "Guarda até 50 itens. Equipe na HotBar e clique sobre uma área livre do convés para posicioná-lo.",
		"icon": preload("res://assets/ui/items/chest.png"),
	},
	"water_bottle": {
		"name": "Garrafa de água",
		"description": "Uma dose de água potável. Equipe e pressione G para recuperar 40% da hidratação e 5% da vida máximas.",
		"icon": preload("res://assets/ui/items/water_bottle.png"),
	},
	"fishing_rod": {
		"name": "Vara de pesca",
		"description": "Vara improvisada com carretel. Equipe e pressione G na superfície. A chance de pegar um peixe aumenta à noite.",
		"icon": preload("res://assets/ui/items/fishing_rod.png"),
	},
	"helm": {
		"name": "Leme com timão",
		"description": "Equipe e instale no suporte da popa. Use E diante do timão e A/D para virar enquanto a jangada está em movimento. Pressione E para soltar o timão.",
		"icon": preload("res://assets/ui/items/helm.png"),
	},
	"fiber": {
		"name": "Fibra vegetal",
		"description": "Folhas resistentes colhidas nas ilhas. Servem para amarrar peças na fabricação de equipamentos.",
		"icon": preload("res://assets/ui/items/fiber.png"),
	},
	"stone": {
		"name": "Pedra",
		"description": "Pedra solta encontrada nas ilhas. Pode ser lascada para formar a lâmina de uma ferramenta.",
		"icon": preload("res://assets/ui/items/stone.png"),
	},
	"axe": {
		"name": "Machado de pedra",
		"description": "Equipe na HotBar e use o clique esquerdo de perto para cortar árvores ou quebrar o baú inicial da jangada.",
		"icon": preload("res://assets/ui/items/axe.png"),
	},
}

const RECIPES := {
	"axe": {"wood": 2, "fiber": 2, "stone": 1},
	"paddle": {"wood": 4},
	"chest": {"wood": 6},
	"water_bottle": {"wood": 2},
	"fishing_rod": {"wood": 3, "fish": 1},
	"helm": {"wood": 6},
}
const UNIQUE_CRAFTS := ["axe", "paddle", "water_bottle", "fishing_rod", "helm"]


static func can_craft(item_id: String, inventory: Dictionary, installed: Array[String]) -> bool:
	if item_id in installed:
		return false
	if not RECIPES.has(item_id) or (item_id in UNIQUE_CRAFTS and int(inventory.get(item_id, 0)) > 0):
		return false
	for ingredient: String in RECIPES[item_id]:
		if int(inventory.get(ingredient, 0)) < int(RECIPES[item_id][ingredient]):
			return false
	return true
