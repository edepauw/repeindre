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
const BASE_PAY_PER_CM2 := 0.0025
const PAINT_PRICE_PER_LITER := 20.0
const COMPLETE_THRESHOLD := 0.97
const START_MONEY := 60.0
const START_PAINT := 0.0
const ROOM_BONUS_RATIO := 0.15
const FLOOR_BONUS_RATIO := 0.4
const ORDER_FEE := 0.15

const COLORS := [
	{"name": "Blanc cassé", "color": Color(0.95, 0.93, 0.87), "price": 0.0},
	{"name": "Jaune beurre", "color": Color(0.98, 0.83, 0.42), "price": 0.0},
	{"name": "Vert amande", "color": Color(0.6, 0.82, 0.55), "price": 120.0},
	{"name": "Bleu ciel", "color": Color(0.52, 0.76, 0.95), "price": 400.0},
	{"name": "Rose poudré", "color": Color(0.96, 0.64, 0.68), "price": 1000.0},
	{"name": "Terracotta", "color": Color(0.86, 0.46, 0.32), "price": 2500.0},
	{"name": "Lavande", "color": Color(0.72, 0.64, 0.93), "price": 6000.0},
	{"name": "Menthe", "color": Color(0.52, 0.9, 0.78), "price": 15000.0},
	{"name": "Corail", "color": Color(1.0, 0.48, 0.4), "price": 40000.0},
	{"name": "Or", "color": Color(0.96, 0.76, 0.24), "price": 300000.0},
]

const OLD_PAINTER_BLUE := Color(0.13, 0.3, 0.62)

const TOOLS := [
	{"id": "pinceau", "name": "Pinceau", "desc": "Petit, précis, ridicule.", "price": 0.0, "w0": 5.0, "w1": 16.0, "levels": 8, "lvl_cost": 10.0, "range": 1.9, "reach": 0.0, "speed": 1.0, "soft": false},
	{"id": "spalter", "name": "Spalter", "desc": "Une brosse plate et large : enfin des aplats.", "price": 60.0, "w0": 8.0, "w1": 18.0, "levels": 8, "lvl_cost": 28.0, "range": 1.9, "reach": 0.0, "speed": 1.08, "soft": false},
	{"id": "petit_rouleau", "name": "Petit rouleau", "desc": "Enfin un vrai outil.", "price": 350.0, "w0": 11.0, "w1": 26.0, "levels": 8, "lvl_cost": 80.0, "range": 1.9, "reach": 0.0, "speed": 1.15, "soft": false},
	{"id": "grand_rouleau", "name": "Grand rouleau", "desc": "Un mur en quelques passes.", "price": 1800.0, "w0": 22.0, "w1": 45.0, "levels": 10, "lvl_cost": 650.0, "range": 2.0, "reach": 0.0, "speed": 1.3, "soft": false},
	{"id": "perche", "name": "Rouleau sur perche", "desc": "Atteint le haut des murs sans échelle.", "price": 14000.0, "w0": 30.0, "w1": 55.0, "levels": 10, "lvl_cost": 4200.0, "range": 3.4, "reach": 0.95, "speed": 1.4, "soft": false},
	{"id": "pistolet", "name": "Pistolet à peinture", "desc": "On peint de loin, en nuage.", "price": 90000.0, "w0": 45.0, "w1": 95.0, "levels": 12, "lvl_cost": 22000.0, "range": 7.0, "reach": 2.0, "speed": 1.8, "soft": true},
]

const HEIGHTS := [
	{"name": "Bras tendu", "h": 1.95, "price": 0.0},
	{"name": "Escabeau", "h": 2.65, "price": 45.0},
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
	"tarif": {"shop": "concierge", "name": "Négocier le tarif", "desc": "Chaque cm² te rapporte plus.", "max": 20, "base": 110.0, "growth": 1.6},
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
