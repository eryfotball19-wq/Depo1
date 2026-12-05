extends RefCounted

static var source_cache: Dictionary = {}

static func texture(path: String) -> Texture2D:
	var cached := _cached_source(path) as Texture2D
	if cached != null:
		return cached
	var settings := ConfigFile.new()
	var imported := _load_imported(path, "Texture2D", settings) as Texture2D
	if imported != null:
		return imported
	if not FileAccess.file_exists(path):
		return null

	var image := Image.new()
	var bytes := FileAccess.get_file_as_bytes(path)
	var error: Error
	match path.get_extension():
		"jpg", "jpeg": error = image.load_jpg_from_buffer(bytes)
		"svg": error = image.load_svg_from_buffer(bytes)
		"webp": error = image.load_webp_from_buffer(bytes)
		_: error = image.load_png_from_buffer(bytes)
	if error != OK:
		return null
	if settings.get_value("params", "process/fix_alpha_border", false):
		image.fix_alpha_edges()
	var size_limit:int=int(settings.get_value("params","process/size_limit",0))
	var largest:int=maxi(image.get_width(),image.get_height())
	if size_limit>0 and largest>size_limit:
		var ratio:float=float(size_limit)/largest
		image.resize(maxi(1,roundi(image.get_width()*ratio)),maxi(1,roundi(image.get_height()*ratio)),Image.INTERPOLATE_LANCZOS)
	if settings.get_value("params", "mipmaps/generate", false):
		image.generate_mipmaps()
	var fallback := ImageTexture.create_from_image(image)
	source_cache[path] = weakref(fallback)
	return fallback

static func font(path: String) -> Font:
	var cached := _cached_source(path) as Font
	if cached != null:
		return cached
	var imported := _load_imported(path, "Font", ConfigFile.new()) as Font
	if imported != null:
		return imported
	var fallback := FontFile.new()
	if FileAccess.file_exists(path) and fallback.load_dynamic_font(path) == OK:
		source_cache[path] = weakref(fallback)
		return fallback
	return ThemeDB.fallback_font

static func _cached_source(path: String) -> Resource:
	var entry: WeakRef = source_cache.get(path)
	return entry.get_ref() as Resource if entry != null else null

static func _load_imported(path: String, type: String, settings: ConfigFile) -> Resource:
	# Exports resolve resources through their pack even without the source files.
	if ResourceLoader.has_cached(path) or not FileAccess.file_exists(path):
		return ResourceLoader.load(path, type) if ResourceLoader.exists(path, type) else null
	if settings.load(path + ".import") != OK:
		return null
	var cache_path := str(settings.get_value("remap", "path", ""))
	if cache_path.is_empty() or not FileAccess.file_exists(cache_path):
		return null
	return ResourceLoader.load(path, type)
