class_name Count
## Anonymous play counts for whoever runs the site. Each is one small message saying that something happened, never who
## it happened to. The page sends them (web/shell.html) and keeps the on/off switch; outside a browser nothing is sent.

static var tap: Callable      # playtests listen here

static func say(e: String, d := {}) -> void:
	d.e = e
	if tap.is_valid(): tap.call(d)
	if OS.has_feature("web"): JavaScriptBridge.eval("window.pawaCount&&pawaCount(%s)" % JSON.stringify(d), true)

static func on() -> bool: return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!(window.pawaCounting&&pawaCounting())", true))
static func turn(yes: bool) -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("window.pawaCounting&&pawaCounting(%s)" % str(yes).to_lower(), true)
