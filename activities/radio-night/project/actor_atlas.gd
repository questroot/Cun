extends RefCounted
## Validated atlas shared by the pose viewer and the station.
const ACTIONS := ["idle", "start", "walk", "stop", "turn", "reach"]
var sheet := {}
var pages := {}
var cell_anchor := Vector2.ZERO
var reach_reference := {}
var reach_first := -1
var reach_last := -1
var grip_frames: Array[int] = []
var grip_phases: Array[float] = []

## Verified [pixels/contact, foot lead, pixels/full sheet]; zero for uncalibrated sheets.
func walk_stride() -> Vector3:
	var walk: Array=sheet.get("walk",[])
	if walk.size()<8 or walk.size()%2!=0: return Vector3.ZERO
	var x0 := pair(walk[0].root).x
	var dx := (pair(walk.back().root).x-x0)/float(walk.size()-1)
	if dx<=0.0: return Vector3.ZERO
	for i in walk.size():
		if absf(pair(walk[i].root).x-x0-dx*i)>0.1: return Vector3.ZERO
	for span in range(2,floori(walk.size()*0.5)+1):
		var step := dx*span
		if walk.size()%(2*span)!=0 or step<12.0 or step>100.0: continue
		var lead := 0.0
		var valid := true
		for at in range(0,walk.size(),span):
			var side := "left" if at%(2*span)==0 else "right"
			if not walk[at].planted.has(side): valid=false; break
			var p := pair(walk[at].planted[side])
			if p.x<cell_anchor.x or p.x>cell_anchor.x+step*1.2: valid=false; break
			lead += p.x-cell_anchor.x
			for j in range(at,at+span):
				if not walk[j].planted.has(side) or absf(pair(walk[j].planted[side]).x-p.x+float(j-at)*dx)>0.75:
					valid=false
					break
			if not valid: break
		if valid: return Vector3(step,lead*span/walk.size(),dx*walk.size())
	return Vector3.ZERO

func load_atlas(path: String) -> bool:
	# Commit only once all pages and all frame bounds have passed.
	var loaded_pages := {}
	var first := -1
	var last := -1
	var pixels := 0
	if path.get_file()!="actor-atlas.json" or not FileAccess.file_exists(path): return false
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or parsed.get("schema")!="cun.radio-actor-atlas/1": return false
	if not vec_pair(parsed.get("canvas"),32,512): return false
	var canvas:=Vector2(parsed.canvas[0],parsed.canvas[1])
	if canvas!=canvas.floor() or not vec_pair(parsed.get("anchor"),0,512): return false
	var anchor:=Vector2(parsed.anchor[0],parsed.anchor[1])
	if anchor.x>=canvas.x or anchor.y>=canvas.y: return false
	var hash_map: Variant=parsed.get("atlas_sha256")
	var clips: Variant=parsed.get("clips")
	if not hash_map is Dictionary or not clips is Dictionary or clips.size()!=ACTIONS.size(): return false
	for clip: String in ACTIONS:
		var items: Variant=clips.get(clip)
		if not items is Array or items.size()<2 or items.size()>128: return false
		for index in items.size():
			var item: Variant=items[index]
			if not item is Dictionary: return false
			var page: Variant=item.get("atlas")
			if not page is String or page.get_file()!=page or not page.begins_with(clip+"-") or not page.ends_with(".png"): return false
			if not loaded_pages.has(page):
				var img_path:=path.get_base_dir().path_join(page)
				if not hash_map.has(page) or not FileAccess.file_exists(img_path): return false
				# The original PNG bytes are the source of truth, not a compressed
				# editor import. Read them through FileAccess so this also works in
				# a resource pack when the raw PNG is explicitly included.
				var file:=FileAccess.open(img_path,FileAccess.READ)
				if file==null or file.get_length()>32*1024*1024: return false
				var bytes:=file.get_buffer(file.get_length())
				file.close()
				var digest:=HashingContext.new()
				if bytes.is_empty() or digest.start(HashingContext.HASH_SHA256)!=OK or digest.update(bytes)!=OK or digest.finish().hex_encode()!=hash_map[page]: return false
				# Enforce PNG dimensions from IHDR before the decoder allocates pixels.
				if bytes.size()<33 or bytes.slice(0,16)!=PackedByteArray([137,80,78,71,13,10,26,10,0,0,0,13,73,72,68,82]): return false
				var dims:=Vector2i((bytes[16]<<24)|(bytes[17]<<16)|(bytes[18]<<8)|bytes[19],(bytes[20]<<24)|(bytes[21]<<16)|(bytes[22]<<8)|bytes[23])
				if dims.x<=0 or dims.y<=0 or dims.x>2048 or dims.y>2048 or pixels+dims.x*dims.y>32*1024*1024: return false
				var image:=Image.new()
				if image.load_png_from_buffer(bytes)!=OK or image.is_empty() or image.get_size()!=dims: return false
				pixels+=image.get_width()*image.get_height()
				if pixels>32*1024*1024: return false # At most 128 MiB of uncompressed RGBA pages.
				loaded_pages[page]=ImageTexture.create_from_image(image)
			var r: Variant=item.get("region")
			if not r is Array or r.size()!=4 or not vec_pair(r.slice(0,2),2,2048) or not vec_pair(r.slice(2,4),32,512): return false
			var tl:=Vector2(r[0],r[1])
			if tl!=tl.floor() or Vector2(r[2],r[3])!=canvas: return false
			var texture: Texture2D=loaded_pages[page]
			var edge:=tl+canvas+Vector2(2,2)
			if edge.x>texture.get_width() or edge.y>texture.get_height(): return false
			if not vec_pair(item.get("root"),-10000,10000): return false
			var feet: Variant=item.get("planted")
			if not feet is Dictionary or feet.is_empty(): return false
			for name: Variant in feet:
				if name not in ["left","right"] or not vec_pair(feet[name],0,512): return false
			if item.has("grip") and (clip!="reach" or item.has("hold") or not vec_pair(item.grip,0,512)):
				return false
			if item.has("hold"):
				var h: Variant=item.hold
				if clip!="reach" or not h is Dictionary or not vec_pair(h.get("palm"),0,512) or not vec_pair(h.get("target"),-10000,10000): return false
				if h.get("event")=="contact" and last<0:
					if first<0: first=index
				elif h.get("event")=="pulled" and first>=0:
					if last<0: last=index
				else: return false
	if first<1 or last<=first or last>=clips["reach"].size()-1: return false
	var reference: Variant=parsed.get("station_reach_reference",{})
	if not reference is Dictionary: return false
	for key: String in ["origin","contact","pulled"]:
		if not reference.is_empty() and not vec_pair(reference.get(key),-10000,10000): return false
	var indices: Array[int]=[]
	var phases: Array[float]=[]
	if not reference.is_empty():
		var grip_start := pair(reference.contact)
		var grip_end := pair(reference.pulled)
		var segment := grip_end-grip_start
		if segment.length_squared()<=0.0: return false
		for i in clips["reach"].size():
			var frame: Dictionary=clips["reach"][i]
			var root := pair(frame.root)
			if root.distance_to(pair(reference.origin))>1.0: return false
			if frame.has("hold"):
				var goal := pair(reference[frame.hold.event])
				if (root+pair(frame.hold.palm)-anchor).distance_to(goal)>2.0: return false
			if i<first or i>last:
				if frame.has("grip"): return false
				continue
			var phase := 0.0
			if i==last: phase=1.0
			elif i>first:
				if frame.has("hold"): continue # Repeated endpoint marker.
				if not frame.has("grip"): continue # Legacy sheets use verified endpoints only.
				var palm := root+pair(frame.grip)-anchor
				phase=(palm-grip_start).dot(segment)/segment.length_squared()
				if phase<=phases.back() or phase>=1.0 or palm.distance_to(grip_start+segment*phase)>2.0: return false
			indices.append(i)
			phases.append(phase)
	sheet=clips
	pages=loaded_pages
	cell_anchor=anchor
	reach_first=first
	reach_last=last
	reach_reference=reference
	grip_frames=indices
	grip_phases=phases
	return true

func grip_frame(openness: float) -> int:
	var best := 0
	for i in range(1,grip_phases.size()):
		if absf(grip_phases[i]-openness)<absf(grip_phases[best]-openness): best=i
	return grip_frames[best]

func pair(v: Array) -> Vector2:
	return Vector2(v[0],v[1])

func draw_frame(c: Node2D, data: Dictionary, tint: Color) -> void:
	var r: Array=data.region
	c.draw_texture_rect_region(pages[data.atlas],Rect2(-cell_anchor,Vector2(r[2],r[3])),Rect2(r[0],r[1],r[2],r[3]),tint,false,true)

func vec_pair(v: Variant, lo: float, hi: float) -> bool:
	if not v is Array or v.size()!=2: return false
	for n: Variant in v:
		if not (n is int or n is float) or not is_finite(n) or n<lo or n>hi: return false
	return true
