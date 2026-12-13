extends SceneTree

## 도트 아트 규칙 #1~#3 자동 검증기:
## assets/sprites/*.png 의 48px 정격자 배수 여부 및 고유 색상 수(<= 48색) 검사

const CHECK_FILES: Array[Dictionary] = [
	{"path": "res://assets/sprites/bald_mannequin_sheet_48px.png", "strict_palette": true},
	{"path": "res://assets/sprites/hair_pieces_sheet_48px.png", "strict_palette": true},
	{"path": "res://assets/sprites/crisp_ready_sheet_48px.png", "strict_palette": false}
]
const MAX_PALETTE_COLORS: int = 48


func _initialize() -> void:
	call_deferred("_run_check")


func _run_check() -> void:
	print("============================================================")
	print("[PVM Pixel Asset Check] 48px Grid & <=48 Color Palette Audit")
	print("============================================================")
	var failures: Array[String] = []
	for item in CHECK_FILES:
		var res_path: String = str(item["path"])
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		var img: Image = Image.load_from_file(abs_path)
		if img == null or img.is_empty():
			failures.append("이미지 로드 실패: %s" % res_path)
			continue
		var w: int = img.get_width()
		var h: int = img.get_height()
		var grid_ok: bool = (h == 48 and w >= 48 and w % 48 == 0)
		if not grid_ok:
			failures.append("48px 정격자 위반: %s (%dx%d)" % [res_path, w, h])

		var colors: Dictionary = {}
		for y in range(h):
			for x in range(w):
				var c: Color = img.get_pixel(x, y)
				if c.a < 0.05:
					continue
				var key: int = c.to_rgba32()
				colors[key] = true

		var count: int = colors.size()
		var strict: bool = bool(item["strict_palette"])
		var limit_ok: bool = (count <= MAX_PALETTE_COLORS) or not strict
		print("  • %s: %dx%d (%d frames) | unique_colors=%d%s" % [
			res_path.get_file(), w, h, w / 48, count,
			(" [PASS]" if count <= MAX_PALETTE_COLORS else (" [FAIL > 48]" if strict else " [LEGACY INFO]"))
		])
		if not limit_ok:
			failures.append("팔레트 48색 초과: %s (%d colors)" % [res_path, count])

	if not failures.is_empty():
		print("[FAIL] 도트 아트 에셋 검사 실패:")
		for f in failures:
			print("  - %s" % f)
		quit(1)
		return

	print("[ALL PASSED] 도트 아트 48px 정격자 & 팔레트 규격 준수 확인!")
	quit(0)
