class_name Plan
extends RefCounted
## Ο όροφος σαν πλέγμα: ποιο κελί είναι τι, πόρτες, ρολά, τηλέφωνα, διαδρομές, συγκρούσεις.
const C := 2.6
const H := 2.9
const MAP := [
	"###################",
	"#LLLLL####DDDDD####",
	"#LLLLL####DDDDD####",
	"#LLLLL####DDDDD####",
	"#.................#",
	"#.#######.#######.#",
	"#.AAAAA##.III####.#",
	"#.AAAAA##.III#GGG.#",
	"#.AAAAA##.III#GGG.#",
	"#.................#",
	"#.#######.#######.#",
	"#.WWWW###.#KKK###.#",
	"#.WWWW###.#KKK###.#",
	"#.WWWW###.#KKK###.#",
	"#.................#",
	"#########E#########",
	"###################",
]
const ROOMS := {
	"L": {"name": "ΠΛΥΝΤΗΡΙΑ", "acc": "τα Πλυντήρια"}, "D": {"name": "ΚΟΙΤΩΝΕΣ", "acc": "τους Κοιτώνες"}, "A": {"name": "ΑΡΧΕΙΟ", "acc": "το Αρχείο"},
	"I": {"name": "ΙΑΤΡΕΙΟ", "acc": "το Ιατρείο"}, "G": {"name": "ΓΕΝΝΗΤΡΙΑ", "acc": "τη Γεννήτρια"}, "W": {"name": "ΑΝΤΛΙΕΣ", "acc": "τις Αντλίες"},
	"K": {"name": "ΚΕΝΤΡΟ", "acc": "το Κέντρο"}, "E": {"name": "ΑΣΑΝΣΕΡ", "acc": "το Ασανσέρ"},
}
## δωμάτιο: [κελί μέσα, κελί διαδρόμου]
const DOORS := {"L": [Vector2i(3, 3), Vector2i(3, 4)], "D": [Vector2i(12, 3), Vector2i(12, 4)], "A": [Vector2i(4, 8), Vector2i(4, 9)],
	"I": [Vector2i(10, 7), Vector2i(9, 7)], "G": [Vector2i(16, 7), Vector2i(17, 7)], "W": [Vector2i(2, 12), Vector2i(1, 12)],
	"K": [Vector2i(12, 13), Vector2i(12, 14)], "E": [Vector2i(9, 15), Vector2i(9, 14)]}
const GATES := {"mid": [Vector2i(9, 13), Vector2i(9, 12)], "west": [Vector2i(1, 10), Vector2i(1, 9)], "east": [Vector2i(14, 14), Vector2i(15, 14)]}
## τηλέφωνα τοίχου: κελί, πλευρά, εσωτερικό
const PHONES := [
	{"c": Vector2i(4, 4), "s": Vector2i(0, -1), "ext": 38}, {"c": Vector2i(14, 4), "s": Vector2i(0, -1), "ext": 41}, {"c": Vector2i(1, 7), "s": Vector2i(-1, 0), "ext": 33},
	{"c": Vector2i(17, 12), "s": Vector2i(1, 0), "ext": 37}, {"c": Vector2i(6, 14), "s": Vector2i(0, -1), "ext": 40}, {"c": Vector2i(6, 9), "s": Vector2i(0, 1), "ext": 34}, {"c": Vector2i(13, 9), "s": Vector2i(0, 1), "ext": 32}]
## Κάθε πτέρυγα έχει το χρώμα της στους τοίχους και στον χάρτη, και ένα σημάδι που φέγγει από μακριά.
static func wing(c: Vector2i) -> String: return "N" if c.y <= 5 else "E" if c.x >= 15 else "W" if c.x <= 3 else "S"
const MARKS := {"N": Vector2i(9, 4), "E": Vector2i(17, 9), "W": Vector2i(1, 9), "S": Vector2i(9, 14)}
const HWD := .56          # μισό άνοιγμα πόρτας
const HWE := .8           # μισό άνοιγμα ασανσέρ

var door_open := {}       # δωμάτιο -> bool
var gate_open := {}
var solids := []          # Rect2 εμπόδια (x, z)
var walk := AStar2D.new()  # μόνο διάδρομοι, για το τέρας
var all := AStar2D.new()   # όλα, για εσένα
var _edge := {}

func _init() -> void:
	for d in DOORS: door_open[d] = false; _edge[key(DOORS[d][0], DOORS[d][1])] = d
	for g in GATES: gate_open[g] = true; _edge[key(GATES[g][0], GATES[g][1])] = g
	for y in MAP.size():
		for x in 19:
			var ch := at(Vector2i(x, y))
			if ch == "#": continue
			all.add_point(id(Vector2i(x, y)), Vector2(x, y))
			if ch == ".": walk.add_point(id(Vector2i(x, y)), Vector2(x, y))
	rewire()

static func id(c: Vector2i) -> int: return c.y * 19 + c.x
static func key(a: Vector2i, b: Vector2i) -> Vector4i: return Vector4i(mini(a.x, b.x), mini(a.y, b.y), maxi(a.x, b.x), maxi(a.y, b.y))
static func at(c: Vector2i) -> String:
	return MAP[c.y][c.x] if c.y >= 0 and c.y < MAP.size() and c.x >= 0 and c.x < 19 else "#"
static func pos(c: Vector2i) -> Vector3: return Vector3(c.x * C, 0, c.y * C)
static func cell(p: Vector3) -> Vector2i: return Vector2i(roundi(p.x / C), roundi(p.z / C))
func room(p: Vector3) -> String: return at(cell(p))

## "" ανοιχτό, "#" τοίχος, αλλιώς πόρτα ή ρολό
func edge(a: Vector2i, b: Vector2i) -> String:
	var k := key(a, b)
	if _edge.has(k): return _edge[k]
	return "" if at(a) == at(b) and at(a) != "#" else "#"

func blocked(a: Vector2i, b: Vector2i) -> bool:
	var e := edge(a, b)
	if e == "": return false
	if e == "#": return true
	return not door_open[e] if DOORS.has(e) else not gate_open[e]

func set_gate(g: String, open: bool) -> void: gate_open[g] = open; rewire()

func rewire() -> void:
	for y in MAP.size():
		for x in 19:
			var a := Vector2i(x, y)
			if at(a) == "#": continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b := a + d
				if at(b) == "#": continue
				var e := edge(a, b)
				var ok = e == "" or DOORS.has(e) or (GATES.has(e) and gate_open[e])
				_wire(all, a, b, ok)
				if at(a) == "." and at(b) == ".": _wire(walk, a, b, ok)

func _wire(s: AStar2D, a: Vector2i, b: Vector2i, ok: bool) -> void:
	if ok: s.connect_points(id(a), id(b))
	elif s.are_points_connected(id(a), id(b)): s.disconnect_points(id(a), id(b))

func path(a: Vector2i, b: Vector2i, corridors := false) -> PackedVector2Array:
	var s := walk if corridors else all
	if not s.has_point(id(a)) or not s.has_point(id(b)): return PackedVector2Array()
	return s.get_point_path(id(a), id(b))

## Απόσταση με τα πόδια σε μέτρα.
func dist(a: Vector3, b: Vector3) -> float:
	var p := path(cell(a), cell(b)); return p.size() * C if p.size() > 1 else (a - b).length()

## Κοντινότερο κελί διαδρόμου (για ήχους μέσα σε δωμάτια: έξω από την πόρτα).
func corridor_of(p: Vector3) -> Vector2i:
	var r := room(p)
	if DOORS.has(r): return DOORS[r][1]
	return cell(p)

## Ευθεία ορατότητα στο πλέγμα.
func sees(a: Vector3, b: Vector3) -> bool:
	var n := int((b - a).length() / .5) + 1; var last := cell(a)
	for i in range(1, n + 1):
		var c := cell(a.lerp(b, float(i) / n))
		if c == last: continue
		if absi(c.x - last.x) + absi(c.y - last.y) == 2:
			var m := Vector2i(c.x, last.y); var m2 := Vector2i(last.x, c.y)
			if (blocked(last, m) or blocked(m, c)) and (blocked(last, m2) or blocked(m2, c)): return false
		elif blocked(last, c): return false
		last = c
	return true

func collide(p: Vector3, r: float) -> Vector3:
	var c := cell(p); var o := Vector2(p.x - c.x * C, p.z - c.y * C); var h := C / 2.0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var into := o.dot(Vector2(d))
		if into < h - r: continue
		if blocked(c, c + d): o -= Vector2(d) * (into - (h - r))
		else:
			var e := edge(c, c + d)
			if DOORS.has(e):
				var hw := (HWE if e == "E" else HWD) - r * .75; var side := Vector2(absi(d.y), absi(d.x)); var l := o.dot(side)
				if absf(l) > hw:
					if absf(l) < hw + .35: o -= side * (l - signf(l) * hw)
					else: o -= Vector2(d) * (into - (h - r))
	for sx: int in [-1, 1]:       # γωνίες τοίχων
		for sy: int in [-1, 1]:
			var k := Vector2(sx, sy) * h; var v := o - k
			if v.length() < r and not blocked(c, c + Vector2i(sx, 0)) and not blocked(c, c + Vector2i(0, sy)) and at(c + Vector2i(sx, sy)) != at(c): o = k + v.normalized() * r
	var q := Vector2(c.x * C + o.x, c.y * C + o.y)
	for s: Rect2 in solids:
		var g := s.grow(r)
		if g.has_point(q):
			var dl := q.x - g.position.x; var dr := g.end.x - q.x; var dt := q.y - g.position.y; var db := g.end.y - q.y
			var m := minf(minf(dl, dr), minf(dt, db))
			if m == dl: q.x = g.position.x
			elif m == dr: q.x = g.end.x
			elif m == dt: q.y = g.position.y
			else: q.y = g.end.y
	return Vector3(q.x, p.y, q.y)
