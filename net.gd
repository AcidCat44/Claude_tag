extends Node
# The connection to the Claude Tag server.

signal received(message: Dictionary)
signal dropped(reason: String)

var socket: WebSocketPeer
var opened := false
var hello := {}
var waited := 0.0

func start(url: String, join: Dictionary) -> void:
	stop()
	socket = WebSocketPeer.new()
	hello = join
	waited = 0.0
	if socket.connect_to_url(url) != OK:
		socket = null
		dropped.emit("Bad server address.")

func stop() -> void:
	if socket:
		socket.close()
	socket = null
	opened = false

func send(message: Dictionary) -> void:
	if socket and opened:
		socket.send_text(JSON.stringify(message))

func _process(delta: float) -> void:
	if not socket:
		return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not opened:
			opened = true
			send(hello)
	# a free server can take a minute to wake up
	elif state == WebSocketPeer.STATE_CONNECTING:
		waited += delta
		if waited > 90.0:
			stop()
			dropped.emit("Server did not answer.")
			return
	while socket and socket.get_available_packet_count() > 0:
		var data: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
		if data is Dictionary:
			received.emit(data)
	if socket and socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		var socket_code := socket.get_close_code()
		stop()
		dropped.emit("Disconnected (code %d)." % socket_code)
