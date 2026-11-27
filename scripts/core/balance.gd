class_name Balance
extends RefCounted

const GAME_TITLE := "Peinture Fraîche"
const TAGLINE := "100 étages. 400 pièces. Un pinceau."

const FLOORS := 100
const ROOMS_PER_FLOOR := 4
const FLOOR_SPACING := 4.0
const PX_CM := 2.0
const CM2_PER_PX := 4.0
const CM2_PER_LITER := 100000.0
const PANEL_FIXED := 6.0
const PANEL_PER_M2 := 24.0
const PAINT_PRICE_PER_LITER := 20.0
const COMPLETE_THRESHOLD := 0.97
const START_MONEY := 60.0
const START_PAINT := 0.0
const ROOM_BONUS_RATIO := 0.25
const FLOOR_BONUS_RATIO := 0.4
const ORDER_FEE := 0.15

const COLORS := [
	{"name": "Blanc cassé", "color": Color(0.95, 0.93, 0.87)},
	{"name": "Jaune beurre", "color": Color(0.98, 0.83, 0.42)},
	{"name": "Vert amande", "color": Color(0.6, 0.82, 0.55)},
	{"name": "Bleu ciel", "color": Color(0.52, 0.76, 0.95)},
	{"name": "Rose poudré", "color": Color(0.96, 0.64, 0.68)},
	{"name": "Terracotta", "color": Color(0.86, 0.46, 0.32)},
	{"name": "Lavande", "color": Color(0.72, 0.64, 0.93)},
	{"name": "Menthe", "color": Color(0.52, 0.9, 0.78)},
	{"name": "Corail", "color": Color(1.0, 0.48, 0.4)},
	{"name": "Or", "color": Color(0.96, 0.76, 0.24)},
]

const TINTS := [
	{"name": "Vert sauge", "color": Color(0.62, 0.69, 0.56)},
	{"name": "Lin", "color": Color(0.9, 0.85, 0.74)},
	{"name": "Gris perle", "color": Color(0.8, 0.8, 0.78)},
	{"name": "Ocre jaune", "color": Color(0.85, 0.65, 0.3)},
	{"name": "Vert d'eau", "color": Color(0.7, 0.86, 0.8)},
	{"name": "Vieux rose", "color": Color(0.8, 0.55, 0.56)},
	{"name": "Taupe", "color": Color(0.58, 0.51, 0.45)},
	{"name": "Sable", "color": Color(0.88, 0.78, 0.6)},
	{"name": "Bleu canard", "color": Color(0.12, 0.42, 0.47)},
	{"name": "Rouge brique", "color": Color(0.66, 0.27, 0.2)},
	{"name": "Moutarde", "color": Color(0.82, 0.64, 0.14)},
	{"name": "Céladon", "color": Color(0.67, 0.8, 0.66)},
	{"name": "Abricot", "color": Color(0.98, 0.7, 0.5)},
	{"name": "Glycine", "color": Color(0.66, 0.6, 0.8)},
	{"name": "Anis", "color": Color(0.8, 0.86, 0.45)},
	{"name": "Ardoise", "color": Color(0.36, 0.4, 0.45)},
	{"name": "Bleu pétrole", "color": Color(0.1, 0.3, 0.38)},
	{"name": "Kaki", "color": Color(0.5, 0.5, 0.33)},
	{"name": "Prune", "color": Color(0.45, 0.23, 0.36)},
	{"name": "Bleu nuit", "color": Color(0.12, 0.16, 0.3)},
	{"name": "Cappuccino", "color": Color(0.66, 0.53, 0.42)},
	{"name": "Pistache", "color": Color(0.64, 0.78, 0.5)},
	{"name": "Turquoise", "color": Color(0.25, 0.72, 0.72)},
	{"name": "Chocolat", "color": Color(0.36, 0.24, 0.17)},
]

const BUYERS := [
	"Mme Leroy", "M. Garnier", "Mme Petit", "M. et Mme Roux", "Mlle Faure", "M. Benali", "Mme Morel",
	"M. Lambert", "Mme Nguyen", "M. Chevalier", "Mme Da Silva", "M. Fontaine", "Mme Girard", "M. Mercier",
	"Mme Blanchard", "M. Haddad", "Mme Colin", "M. Perrin", "Mme Vidal", "M. et Mme Caron",
]

const OLD_PAINTER_BLUE := Color(0.13, 0.3, 0.62)
const ANSELME := 34
const NUANCIER := 10

const TOOLS := [
	{"id": "pinceau", "name": "Pinceau", "desc": "Petit, précis, ridicule.", "price": 0.0, "w0": 5.0, "w1": 16.0, "levels": 8, "lvl_cost": 10.0, "range": 1.9, "reach": 0.0, "speed": 1.0, "soft": false},
	{"id": "spalter", "name": "Spalter", "desc": "Une brosse plate et large : enfin des aplats.", "price": 60.0, "w0": 8.0, "w1": 18.0, "levels": 8, "lvl_cost": 28.0, "range": 1.9, "reach": 0.0, "speed": 1.08, "soft": false},
	{"id": "petit_rouleau", "name": "Petit rouleau", "desc": "Enfin un vrai outil.", "price": 350.0, "w0": 11.0, "w1": 26.0, "levels": 8, "lvl_cost": 80.0, "range": 1.9, "reach": 0.0, "speed": 1.15, "soft": false},
	{"id": "grand_rouleau", "name": "Grand rouleau", "desc": "Un mur en quelques passes.", "price": 1800.0, "w0": 22.0, "w1": 45.0, "levels": 10, "lvl_cost": 650.0, "range": 2.0, "reach": 0.0, "speed": 1.3, "soft": false},
	{"id": "perche", "name": "Rouleau sur perche", "desc": "Atteint le haut des murs sans échelle.", "price": 14000.0, "w0": 30.0, "w1": 55.0, "levels": 10, "lvl_cost": 4200.0, "range": 3.4, "reach": 0.95, "speed": 1.4, "soft": false},
	{"id": "pistolet", "name": "Pistolet à peinture", "desc": "On peint de loin, en nuage.", "price": 90000.0, "w0": 45.0, "w1": 95.0, "levels": 12, "lvl_cost": 22000.0, "range": 7.0, "reach": 2.0, "speed": 1.8, "soft": true},
]

const HEIGHTS := [
	{"name": "Escabeau", "h": 2.65, "price": 0.0},
	{"name": "Grande échelle", "h": 3.05, "price": 3500.0},
	{"name": "Échafaudage roulant", "h": 3.6, "price": 45000.0},
]

const TRANSPORTS := [
	{"name": "Un pot à la main", "cap": 1.0, "price": 0.0},
	{"name": "Un pot dans chaque main", "cap": 2.0, "price": 40.0},
	{"name": "Diable", "cap": 4.0, "price": 320.0},
	{"name": "Chariot", "cap": 8.0, "price": 2200.0},
	{"name": "Gros chariot", "cap": 15.0, "price": 12000.0},
	{"name": "Transpalette", "cap": 25.0, "price": 60000.0},
	{"name": "Palette entière", "cap": 40.0, "price": 240000.0},
]

const UPGRADES := {
	"vitesse": {"shop": "peinture", "name": "Poignet rapide", "desc": "Ton outil suit ta main plus vite.", "max": 15, "base": 25.0, "growth": 1.52},
	"rendement": {"shop": "peinture", "name": "Peinture concentrée", "desc": "Plus de cm² par litre.", "max": 12, "base": 70.0, "growth": 1.62},
	"remise": {"shop": "peinture", "name": "Carte de fidélité", "desc": "Le litre te coûte moins cher.", "max": 8, "base": 220.0, "growth": 1.95},
	"tarif": {"shop": "concierge", "name": "Négocier le tarif", "desc": "Chaque pan de mur te rapporte plus.", "max": 20, "base": 110.0, "growth": 1.6},
	"ascenseur": {"shop": "concierge", "name": "Graisser l'ascenseur", "desc": "L'ascenseur monte plus vite.", "max": 8, "base": 260.0, "growth": 1.85},
	"monte_charge": {"shop": "concierge", "name": "Monte-charge", "desc": "Commande ta peinture depuis l'étage. Chaque niveau l'accélère.", "max": 6, "base": 900.0, "growth": 2.3},
	"porteur": {"shop": "concierge", "name": "Apprenti porteur", "desc": "Recommande la peinture tout seul quand ton stock est bas.", "max": 1, "base": 22000.0, "growth": 1.0, "requires": "monte_charge"},
	"apprentis": {"shop": "concierge", "name": "Embaucher un apprenti", "desc": "Il peint seul les pièces que tu as ouvertes.", "max": 12, "base": 3000.0, "growth": 1.72},
	"formation": {"shop": "concierge", "name": "Former les apprentis", "desc": "Tes apprentis peignent plus vite.", "max": 10, "base": 9000.0, "growth": 1.7, "requires": "apprentis"},
}

const BOMB_BASE_PRICE := 6000.0
const BOMB_PRICE_STEP := 1500.0
const KEY_BASE_PRICE := 15.0
const KEY_PRICE_STEP := 7.0
const FLOOR_BASE_PRICE := 140.0
const FLOOR_PRICE_GROWTH := 1.068
const APPRENTICE_RATE := 900.0
const PAINTING_BASE_VALUE := 180.0


static func tool_width(tool_index: int, level: int) -> float:
	var t: Dictionary = TOOLS[tool_index]
	return lerpf(t.w0, t.w1, float(level) / float(t.levels))


static func tool_level_cost(tool_index: int, level: int) -> float:
	var t: Dictionary = TOOLS[tool_index]
	return snappedf(t.lvl_cost * pow(1.48, level), 1.0)


static func upgrade_cost(id: String, level: int) -> float:
	var u: Dictionary = UPGRADES[id]
	return snappedf(u.base * pow(u.growth, level), 1.0)


static func key_price(opened: int) -> float:
	return KEY_BASE_PRICE + KEY_PRICE_STEP * opened


static func floor_price(f: int) -> float:
	return snappedf(FLOOR_BASE_PRICE * pow(FLOOR_PRICE_GROWTH, f - 2), 10.0)


static func bomb_price(bought: int) -> float:
	return BOMB_BASE_PRICE + BOMB_PRICE_STEP * bought


static func palette_size() -> int:
	return COLORS.size() + TINTS.size() + 1


static func palette_color(i: int) -> Color:
	if i < COLORS.size():
		return COLORS[maxi(i, 0)].color
	if i < COLORS.size() + TINTS.size():
		return TINTS[i - COLORS.size()].color
	return OLD_PAINTER_BLUE


static func palette_name(i: int) -> String:
	if i < 0:
		return "—"
	if i < COLORS.size():
		return COLORS[i].name
	if i < COLORS.size() + TINTS.size():
		return TINTS[i - COLORS.size()].name
	return "Bleu Anselme"
