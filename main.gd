extends Node3D

const TAM = 48
const CH = 8
const CORES = [Color.BLACK, Color("54a85c"), Color("86603f"), Color("80848e"), Color("be9258")]
const NOMES = ["", "Relva", "Barro", "Rocha", "Tabua"]
const DIRS = [Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,1,0), Vector3i(0,-1,0), Vector3i(0,0,1), Vector3i(0,0,-1)]
const LUZ = [0.8, 0.8, 1.0, 0.5, 0.65, 0.65]

var blocos = {}
var malhas = {}
var mat = StandardMaterial3D.new()
var cam = Camera3D.new()
var texto = Label.new()
var botoes = {}
var dedos = {}
var pos = Vector3(24, 20, 24)
var vy = 0.0
var yaw = 0.0
var pitch = -0.5
var item = 1

func _ready():
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ruido = FastNoiseLite.new()
	ruido.seed = 2026
	ruido.frequency = 0.04
	for x in TAM:
		for z in TAM:
			var h = int(8 + ruido.get_noise_2d(x, z) * 6)
			for y in h + 1:
				blocos[Vector3i(x, y, z)] = 1 if y == h else (2 if y > h - 3 else 3)
	for cx in TAM / CH:
		for cz in TAM / CH:
			montar(Vector2i(cx, cz))
	var amb = WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("87c8f0")
	add_child(amb)
	cam.fov = 75
	add_child(cam)
	var tela = CanvasLayer.new()
	add_child(tela)
	texto.position = Vector2(20, 20)
	texto.add_theme_font_size_override("font_size", 36)
	tela.add_child(texto)
	var mira = Label.new()
	mira.text = "+"
	mira.add_theme_font_size_override("font_size", 40)
	tela.add_child(mira)
	mira.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var tam = get_viewport().get_visible_rect().size
	var lugares = {"Andar": Vector2(40, tam.y - 240), "Pular": Vector2(tam.x - 200, tam.y - 200), "Quebrar": Vector2(tam.x - 390, tam.y - 200), "Colocar": Vector2(tam.x - 200, tam.y - 390), "Item": Vector2(tam.x - 200, 30)}
	for nome in lugares:
		var r = ColorRect.new()
		r.color = Color(0, 0, 0, 0.4)
		r.position = lugares[nome]
		r.size = Vector2(160, 160)
		tela.add_child(r)
		var l = Label.new()
		l.text = nome
		l.position = Vector2(20, 60)
		l.add_theme_font_size_override("font_size", 30)
		r.add_child(l)
		botoes[nome] = r

func montar(c):
	if malhas.has(c):
		malhas[c].queue_free()
		malhas.erase(c)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tem = false
	for x in range(c.x * CH, c.x * CH + CH):
		for z in range(c.y * CH, c.y * CH + CH):
			for y in 24:
				var p = Vector3i(x, y, z)
				if not blocos.has(p):
					continue
				for i in 6:
					if blocos.has(p + DIRS[i]):
						continue
					var n = Vector3(DIRS[i])
					var u = Vector3.UP if n.y == 0 else Vector3.RIGHT
					var v = n.cross(u)
					var meio = Vector3(p) + Vector3(0.5, 0.5, 0.5) + n * 0.5
					var q = [meio - u * 0.5 - v * 0.5, meio + u * 0.5 - v * 0.5, meio + u * 0.5 + v * 0.5, meio - u * 0.5 + v * 0.5]
					var cor = CORES[blocos[p]] * (LUZ[i] - 0.06 * ((x + y + z) % 2))
					cor.a = 1.0
					for k in [0, 1, 2, 0, 2, 3]:
						st.set_color(cor)
						st.add_vertex(q[k])
					tem = true
	if tem:
		var m = MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = mat
		add_child(m)
		malhas[c] = m

func solido(p):
	return blocos.has(Vector3i(p.floor()))

func bate(p):
	if p.x < 0.3 or p.z < 0.3 or p.x > TAM - 0.3 or p.z > TAM - 0.3:
		return true
	for dx in [-0.3, 0.3]:
		for dz in [-0.3, 0.3]:
			for dy in [0.0, 0.9, 1.7]:
				if solido(p + Vector3(dx, dy, dz)):
					return true
	return false

func mexer(colocar):
	var olho = pos + Vector3(0, 1.6, 0)
	var antes = Vector3i(olho.floor())
	for i in range(1, 100):
		var p = Vector3i((olho - cam.basis.z * i * 0.05).floor())
		if blocos.has(p):
			var alvo = p
			if colocar:
				alvo = antes
				blocos[alvo] = item
				if bate(pos) or alvo.y >= 24 or alvo.x < 0 or alvo.z < 0 or alvo.x >= TAM or alvo.z >= TAM:
					blocos.erase(alvo)
					return
			elif p.y > 0:
				blocos.erase(p)
			else:
				return
			for d in [Vector3i.ZERO, DIRS[0], DIRS[1], DIRS[4], DIRS[5]]:
				var v = alvo + d
				if v.x >= 0 and v.z >= 0 and v.x < TAM and v.z < TAM:
					montar(Vector2i(v.x / CH, v.z / CH))
			return
		antes = p

func girar(d):
	yaw -= d.x * 0.005
	pitch = clamp(pitch - d.y * 0.005, -1.5, 1.5)

func acao(nome):
	if nome == "Quebrar":
		mexer(false)
	elif nome == "Colocar":
		mexer(true)
	elif nome == "Item":
		item = item % 4 + 1

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			dedos[e.index] = ""
			for nome in botoes:
				if botoes[nome].get_global_rect().has_point(e.position):
					dedos[e.index] = nome
					acao(nome)
		else:
			dedos.erase(e.index)
	elif e is InputEventScreenDrag and dedos.get(e.index, "") == "":
		girar(e.relative)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar(e.relative)
	elif e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_LEFT:
			acao("Quebrar")
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			acao("Colocar")
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_E:
			acao("Item")
		elif e.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta):
	delta = min(delta, 0.05)
	cam.rotation = Vector3(pitch, yaw, 0)
	var frente = Vector3(-sin(yaw), 0, -cos(yaw))
	var lado = Vector3(-frente.z, 0, frente.x)
	var mov = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W) or "Andar" in dedos.values():
		mov += frente
	if Input.is_physical_key_pressed(KEY_S):
		mov -= frente
	if Input.is_physical_key_pressed(KEY_D):
		mov += lado
	if Input.is_physical_key_pressed(KEY_A):
		mov -= lado
	mov = mov.normalized() * 4.5 * delta
	for passo in [Vector3(mov.x, 0, 0), Vector3(0, 0, mov.z)]:
		if not bate(pos + passo):
			pos += passo
	vy = max(vy - 22.0 * delta, -20.0)
	if bate(pos + Vector3(0, vy * delta, 0)):
		var pulo = Input.is_physical_key_pressed(KEY_SPACE) or "Pular" in dedos.values()
		vy = 7.5 if vy < 0 and pulo else 0.0
	else:
		pos.y += vy * delta
	cam.position = pos + Vector3(0, 1.6, 0)
	texto.text = NOMES[item]
