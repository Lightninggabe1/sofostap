class_name Letters
## The game's own lettering (Gabriel's choice, 2027-01-01: "Royal"): Cinzel, carved capitals, for titles and place names;
## Barlow for everything you have to read in a hurry. Both are free to use in games (Open Font License).

const BIG := 20.0  # from this size up, a line counts as a title

static var _text: FontVariation
static var _head: FontVariation


## Plain reading text. The few signs Barlow hasn't got (a star, a tick) come from the engine's own font.
static func text() -> Font:
	if _text == null:
		_text = _make("res://ui/fonts/Barlow-SemiBold.ttf")
	return _text


static func head() -> Font:
	if _head == null:
		_head = _make("res://ui/fonts/Cinzel.ttf")
		_head.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
		_head.fallbacks = [text()]
	return _head


## Which of the two a line this big is written in. Numbers stay plain, so a timer is easy to read.
static func fit(size: float, s := "A") -> Font:
	return head() if size >= BIG and s.to_lower() != s.to_upper() else text()


static func _make(path: String) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = load(path)
	v.fallbacks = [ThemeDB.fallback_font if not ThemeDB.has_meta("plain") else ThemeDB.get_meta("plain")]
	return v


## Every label in the game, flat or standing in the world, is written in Barlow unless it says otherwise.
static func use() -> void:
	if ThemeDB.has_meta("plain"):
		return
	ThemeDB.set_meta("plain", ThemeDB.fallback_font)
	_text = null
	_head = null
	var f := text()
	ThemeDB.fallback_font = f
	ThemeDB.get_default_theme().default_font = f
