class_name NetCommon
extends RefCounted
## Shared between client and server.

const PROTOCOL := 1
const DEFAULT_SERVER := "wss://classwars-server-production.up.railway.app"


## Fingerprint of the card data: client and server must use identical cards.
static func data_hash() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(("rules:" + GameConst.RULES_VERSION).to_utf8_buffer())
	var files: Array = [CardDB.CLASSES_FILE]
	for f in CardDB.CARD_FILES:
		files.append("res://data/cards/%s.json" % f)
	for path in files:
		var fa := FileAccess.open(path, FileAccess.READ)
		if fa:
			ctx.update(fa.get_as_text().replace("\r\n", "\n").to_utf8_buffer())
	return ctx.finish().hex_encode()
