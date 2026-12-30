extends RefCounted

const SEAFOOD := {
	"fish": {"hunger": 30.0, "health": 5.0, "thirst": 5.0},
	"cooked_fish": {"hunger": 55.0, "health": 8.0, "thirst": 0.0},
	"shark_meat": {"hunger": 20.0, "health": 0.0, "thirst": 0.0},
	"cooked_shark_meat": {"hunger": 70.0, "health": 12.0, "thirst": 0.0},
}
const ROASTS := {"fish": "cooked_fish", "shark_meat": "cooked_shark_meat"}
const CANTEENS := ["canteen", "empty_canteen", "salt_canteen"]
const ORE_COLORS := {"coal": "25252a", "copper": "439c79", "tin": "957857", "iron": "b75739", "titanium": "666984"}
const COIN_STACK := 999
const ITEMS := {
	"gold": {"name": "Ouro", "description": "Até 999 por pilha. Deposite no Banco para proteger as moedas. Clique direito no inventário para largar a pilha.",
		"icon": preload("res://assets/ui/items/gold.svg")},
	"tin_sword": {"name": "Espada de estanho", "description": "Sabre leve. Na fornalha, equipe uma barra de estanho. Requer 2 barras, madeira e carvão.",
		"icon": preload("res://assets/ui/items/tin_sword.svg")},
	"iron_sword": {"name": "Espada de ferro", "description": "Sabre de abordagem dos piratas. Mais resistente e afiado que o de estanho.",
		"icon": preload("res://assets/ui/items/iron_sword.svg")},
	"pistol": {"name": "Pistola", "description": "Pistola semiautomática dos saqueadores. Gasta um cartucho por disparo. Use acima da água.",
		"icon": preload("res://assets/ui/items/pistol.svg")},
	"ammo": {"name": "Cartuchos", "description": "Munição de pistola. Encontrada nos navios piratas.",
		"icon": preload("res://assets/ui/items/ammo.svg")},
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
	"shark_meat": {
		"name": "Carne de Tubarão",
		"description": "Uma posta crua. Equipe e use a fogueira acesa para assar. Recupera 20 de saciedade crua ou 70 depois de assada.",
		"icon": preload("res://assets/ui/items/shark_meat.png"),
	},
	"cooked_shark_meat": {
		"name": "Carne de Tubarão Assada",
		"description": "Dourada na brasa. Recupera 70 de saciedade e 12 de vida.",
		"icon": preload("res://assets/ui/items/cooked_shark_meat.png"),
	},
	"paddle": {
		"name": "Remo",
		"description": "Reme pela borda esquerda ou direita do convés. Segure [Clique Esq.] para avançar e virar para o lado da remada ou [Dir.] para dar ré.",
		"icon": preload("res://assets/ui/items/paddle.png"),
	},
	"chest": {
		"name": "Baú de armazenamento",
		"description": "Guarda até 50 itens. Equipe na HotBar e use [Clique Esq.] no convés ou em uma fundação livre.",
		"icon": preload("res://assets/ui/items/chest.png"),
	},
	"canteen": {
		"name": "Cantil metálico · água potável",
		"description": "Uma dose de água potável. Equipe e pressione [G] para recuperar 40% da hidratação e 5% da vida máximas.",
		"icon": preload("res://assets/ui/items/canteen.svg"),
	},
	"empty_canteen": {
		"name": "Cantil metálico · vazio",
		"description": "Use [G] na chuva para captar água potável ou na água para encher com água salgada.",
		"icon": preload("res://assets/ui/items/canteen.svg"),
	},
	"salt_canteen": {
		"name": "Cantil metálico · água salgada",
		"description": "Equipe e use [E] na fogueira com destilador. Use [G] para descartar a água.",
		"icon": preload("res://assets/ui/items/canteen.svg"),
	},
	"distiller": {
		"name": "Destilador de bordo",
		"description": "Procure o projeto no baú do naufrágio perto do ponto de partida. Equipe e use [E] para instalar numa fogueira livre.",
		"icon": preload("res://assets/ui/items/distiller.svg"),
	},
	"fishing_rod": {
		"name": "Vara de pesca",
		"description": "Mire em água livre e aperte [G] para lançar. Quando a boia afundar, aperte [G] de novo. À noite, a fisgada vem mais cedo.",
		"icon": preload("res://assets/ui/items/fishing_rod.png"),
	},
	"helm": {
		"name": "Leme com timão",
		"description": "Equipe e instale no suporte da popa. Fique entre a roda e a popa, de frente para a proa. Use [E] para assumir o timão e [A/D] para virar enquanto a jangada está em movimento. Pressione [E] para soltar o timão.",
		"icon": preload("res://assets/ui/items/helm.png"),
	},
	"fiber": {
		"name": "Fibra vegetal",
		"description": "Folhas resistentes colhidas nas ilhas. Servem para amarrar peças na fabricação de equipamentos.",
		"icon": preload("res://assets/ui/items/fiber.png"),
	},
	"coal": {
		"name": "Carvão mineral",
		"description": "Combustível da fornalha. Procure rochas negras nas ilhas e nas grutas submersas.",
		"icon": preload("res://assets/ui/items/coal.svg"),
	},
	"furnace": {
		"name": "Fornalha de pedra",
		"description": "Coloque no convés ou em uma fundação. Equipe o minério e use [E] com carvão na mochila. Recolha a barra com [E].",
		"icon": preload("res://assets/ui/items/furnace.svg"),
	},
	"copper_ingot": {
		"name": "Barra de cobre",
		"description": "Metal fundido na fornalha. Use na fabricação de ferramentas.",
		"icon": preload("res://assets/ui/items/copper_ingot.svg"),
	},
	"copper_axe": {
		"name": "Machado de cobre",
		"description": "Mesmo ritmo da pedra, com maior durabilidade.",
		"icon": preload("res://assets/ui/items/copper_axe.svg"),
	},
	"copper_pickaxe": {
		"name": "Picareta de cobre",
		"description": "Mesmo ritmo da pedra, com maior durabilidade.",
		"icon": preload("res://assets/ui/items/copper_pickaxe.svg"),
	},
	"copper_hammer": {
		"name": "Martelo de cobre",
		"description": "Use [Dir.] para construir ou consertar uma peça danificada. [Clique Esq.] desmonta estruturas e extensões. [R] recolhe mobília.",
		"icon": preload("res://assets/ui/items/copper_hammer.svg"),
	},
	"tin_ingot": {
		"name": "Barra de estanho",
		"description": "Metal fundido na fornalha. Use na fabricação de ferramentas.",
		"icon": preload("res://assets/ui/items/tin_ingot.svg"),
	},
	"tin_axe": {
		"name": "Machado de estanho",
		"description": "Mesmo ritmo da pedra, com maior durabilidade.",
		"icon": preload("res://assets/ui/items/tin_axe.svg"),
	},
	"tin_pickaxe": {
		"name": "Picareta de estanho",
		"description": "Mesmo ritmo da pedra, com maior durabilidade.",
		"icon": preload("res://assets/ui/items/tin_pickaxe.svg"),
	},
	"iron_ingot": {
		"name": "Barra de ferro",
		"description": "Metal fundido na fornalha. Use na fabricação de ferramentas.",
		"icon": preload("res://assets/ui/items/iron_ingot.svg"),
	},
	"iron_axe": {
		"name": "Machado de ferro",
		"description": "Reduz o número de golpes para extrair recursos.",
		"icon": preload("res://assets/ui/items/iron_axe.svg"),
	},
	"iron_pickaxe": {
		"name": "Picareta de ferro",
		"description": "Reduz o número de golpes para extrair recursos.",
		"icon": preload("res://assets/ui/items/iron_pickaxe.svg"),
	},
	"titanium_ingot": {
		"name": "Barra de titânio",
		"description": "Metal fundido na fornalha. Use na fabricação de ferramentas.",
		"icon": preload("res://assets/ui/items/titanium_ingot.svg"),
	},
	"titanium_axe": {
		"name": "Machado de titânio",
		"description": "Reduz o número de golpes para extrair recursos.",
		"icon": preload("res://assets/ui/items/titanium_axe.svg"),
	},
	"titanium_pickaxe": {
		"name": "Picareta de titânio",
		"description": "Reduz o número de golpes para extrair recursos.",
		"icon": preload("res://assets/ui/items/titanium_pickaxe.svg"),
	},
	"copper": {
		"name": "Minério de cobre",
		"description": "A crosta verde denuncia o cobre na rocha. Extraído nas grutas com a picareta de pedra.",
		"icon": preload("res://assets/ui/items/copper.svg"),
	},
	"tin": {
		"name": "Minério de estanho",
		"description": "Cristais castanhos de cassiterita. Encontrados em galerias submersas.",
		"icon": preload("res://assets/ui/items/tin.svg"),
	},
	"iron": {
		"name": "Minério de ferro",
		"description": "Uma faixa de hematita. Extraia com a picareta de cobre ou superior.",
		"icon": preload("res://assets/ui/items/iron.svg"),
	},
	"titanium": {
		"name": "Minério de titânio",
		"description": "Ilmenita de águas profundas. Extraia com a picareta de ferro ou superior.",
		"icon": preload("res://assets/ui/items/titanium.svg"),
	},
	"clay": {
		"name": "Argila",
		"description": "Extraída com a picareta ao quebrar rochas nas ilhas. As maiores rendem o suficiente para moldar o destilador de bordo.",
		"icon": preload("res://assets/ui/items/stone.png"),
	},
	"stone": {
		"name": "Pedra",
		"description": "Pedra recolhida nas ilhas ou extraída de rochas com a picareta. Serve para fabricar ferramentas.",
		"icon": preload("res://assets/ui/items/stone.png"),
	},
	"axe": {
		"name": "Machado de pedra",
		"description": "Equipe na HotBar e use [Clique Esq.] de perto para cortar árvores ou quebrar o baú inicial da jangada.",
		"icon": preload("res://assets/ui/items/axe.png"),
	},
	"pickaxe": {
		"name": "Picareta de pedra",
		"description": "Cabeça de pedra lascada amarrada com fibras a um cabo de madeira. Equipe na HotBar e use [Clique Esq.] de perto para minerar rochas grandes.",
		"icon": preload("res://assets/ui/items/pickaxe.png"),
	},
	"deck_tile": {
		"name": "Módulo de convés",
		"description": "Equipe e use [Clique Esq.] na borda da jangada. Após 4 módulos, abra a aba Estaleiro para construir seu navio.",
		"icon": preload("res://assets/ui/items/deck_tile.png"),
	},
	"bed": {
		"name": "Cama de fibras",
		"description": "Posicione no convés ou em uma fundação. Use [E] à noite para dormir até o amanhecer e recuperar vida.",
		"icon": preload("res://assets/ui/items/bed.png"),
	},
	"campfire": {
		"name": "Fogueira",
		"description": "Posicione no convés ou em uma fundação e use [E] com duas pedras no inventário para acender. Use [E] de novo para assar um peixe.",
		"icon": preload("res://assets/ui/items/campfire.png"),
	},
	"dagger": {
		"name": "Adaga de pedra",
		"description": "Lâmina improvisada de curto alcance. Use [Clique Esq.] para golpear. Causa mais dano que a lança.",
		"icon": preload("res://assets/ui/items/dagger.png"),
	},
	"spear": {
		"name": "Lança de pedra",
		"description": "Use [Clique Esq.] para estocar ou [Dir.] para arremessar. Pressione [E] perto da lança parada para recolhê-la.",
		"icon": preload("res://assets/ui/items/spear.png"),
	},
	"cooked_fish": {
		"name": "Peixe assado",
		"description": "Peixe preparado na fogueira. Comer recupera 55 pontos de fome e 8 de vida.",
		"icon": preload("res://assets/ui/items/cooked_fish.png"),
	},
	"compass": {
		"name": "Bússola náutica",
		"description": "Instrumento de navegação resgatado do naufrágio. Equipe na barra rápida. A ponta vermelha aponta para o norte e a marca na borda indica seu rumo.",
		"icon": preload("res://assets/ui/items/compass.png"),
	},
	"coconut": {
		"name": "Coco",
		"description": "A polpa sacia a fome e a água repõe a hidratação. Guarde um broto para plantar.",
		"icon": preload("res://assets/ui/items/coconut.png"),
	},
	"banana": {
		"name": "Banana",
		"description": "Doce e nutritiva. Ao comer, você separa uma muda de bananeira.",
		"icon": preload("res://assets/ui/items/banana.png"),
	},
	"apple": {
		"name": "Maçã",
		"description": "Fruta suculenta. Guarde a semente para iniciar um pomar.",
		"icon": preload("res://assets/ui/items/apple.png"),
	},
	"coconut_seed": {
		"name": "Broto de coqueiro",
		"description": "Equipe na barra rápida e use [Clique Esq.] em solo seco e livre na ilha para plantar.",
		"icon": preload("res://assets/ui/items/coconut_seed.png"),
	},
	"banana_seed": {
		"name": "Muda de bananeira",
		"description": "Equipe na barra rápida e use [Clique Esq.] em solo seco e livre na ilha para plantar.",
		"icon": preload("res://assets/ui/items/banana_seed.png"),
	},
	"apple_seed": {
		"name": "Semente de maçã",
		"description": "Equipe na barra rápida e use [Clique Esq.] em solo seco e livre na ilha para plantar.",
		"icon": preload("res://assets/ui/items/apple_seed.png"),
	},
}

const FRUITS := {
	"coconut": {"hunger": 18.0, "thirst": 28.0, "seed": "coconut_seed"},
	"banana": {"hunger": 26.0, "thirst": 5.0, "seed": "banana_seed"},
	"apple": {"hunger": 20.0, "thirst": 12.0, "seed": "apple_seed"},
}
const SEEDS := {"coconut_seed": "coconut", "banana_seed": "banana", "apple_seed": "apple"}

const RECIPES := {
	"axe": {"wood": 2, "fiber": 2, "stone": 1},
	"pickaxe": {"wood": 3, "fiber": 2, "stone": 2},
	"paddle": {"wood": 4},
	"chest": {"wood": 6},
	"fishing_rod": {"wood": 3, "fish": 1},
	"helm": {"wood": 6},
	"deck_tile": {"wood": 5, "fiber": 1},
	"bed": {"wood": 5, "fiber": 4},
	"campfire": {"wood": 4},
	"dagger": {"wood": 1, "stone": 2, "fiber": 1},
	"spear": {"wood": 3, "stone": 1, "fiber": 2},
	"distiller": {"wood": 2, "clay": 2, "fiber": 3},
	"furnace": {"stone": 6, "coal": 2},
	"copper_axe": {"copper_ingot": 2, "wood": 2, "fiber": 1},
	"copper_pickaxe": {"copper_ingot": 3, "wood": 2, "fiber": 1},
	"copper_hammer": {"copper_ingot": 2, "wood": 2, "fiber": 1},
	"tin_axe": {"tin_ingot": 2, "wood": 2, "fiber": 1},
	"tin_pickaxe": {"tin_ingot": 3, "wood": 2, "fiber": 1},
	"iron_axe": {"iron_ingot": 2, "wood": 2, "fiber": 1},
	"iron_pickaxe": {"iron_ingot": 3, "wood": 2, "fiber": 1},
	"titanium_axe": {"titanium_ingot": 2, "wood": 2, "fiber": 1},
	"titanium_pickaxe": {"titanium_ingot": 3, "wood": 2, "fiber": 1},
}
const UNIQUE_CRAFTS := ["axe", "pickaxe", "hammer", "paddle", "fishing_rod", "helm", "dagger"]


const METALS := ["copper", "tin", "iron", "titanium"]
const METAL_COLORS := {"copper": "cc7647", "tin": "d7ceac", "iron": "85959e", "titanium": "98a0d6"}


static func kind(id: String) -> String:
	return id.get_slice("_", 1) if grade(id) > 0 else id


static func grade(id: String) -> int:
	if "_" not in id or id.get_slice("_", 1) not in ["axe", "pickaxe", "hammer"]:
		return 0
	return METALS.find(id.get_slice("_", 0)) + 1


static func power(id: String) -> int:
	return maxi(1, grade(id) - 1)


static func durability(id: String) -> int:
	if kind(id) in ["axe", "pickaxe", "hammer"]:
		return [60, 120, 180, 270, 420][grade(id)]
	return {"pistol": 160, "tin_sword": 85, "iron_sword": 240, "dagger": 60, "spear": 45, "fishing_rod": 60, "paddle": 300}.get(id, 0)


static func can_craft(item_id: String, inventory: Dictionary, installed: Array[String], knows_distiller := false) -> bool:
	if item_id == "distiller" and not knows_distiller:
		return false
	if item_id in installed:
		return false
	if not RECIPES.has(item_id) or (kind(item_id) in UNIQUE_CRAFTS and int(inventory.get(item_id, 0)) > 0):
		return false
	for ingredient: String in RECIPES[item_id]:
		if int(inventory.get(ingredient, 0)) < int(RECIPES[item_id][ingredient]):
			return false
	return true
