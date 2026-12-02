const http = require("http");
const { WebSocketServer } = require("ws");

const PORT = process.env.PORT || 8080;

// In-memory 5-digit rooms map: code -> { map_id, rules, started, members: [{ ws, id, name, token, dice_skin }] }
const rooms = new Map();

const server = http.createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "application/json" });
  res.end(JSON.stringify({
    service: "MONOPOLY World Edition Relay Server",
    status: "online",
    active_rooms: rooms.size
  }));
});

const wss = new WebSocketServer({ server });

function generateRoomCode() {
  for (let i = 0; i < 50; i++) {
    const code = String(Math.floor(10000 + Math.random() * 90000));
    if (!rooms.has(code)) return code;
  }
  return String(Date.now()).slice(-5);
}

function sendJson(ws, obj) {
  if (ws && ws.readyState === 1) {
    ws.send(JSON.stringify(obj));
  }
}

function broadcastRoomState(code) {
  const room = rooms.get(code);
  if (!room) return;
  const publicMembers = room.members.map((m) => ({
    id: m.id,
    name: m.name,
    token: m.token,
    dice_skin: m.dice_skin
  }));
  for (const m of room.members) {
    sendJson(m.ws, {
      type: "room_state",
      room_code: code,
      your_id: m.id,
      map_id: room.map_id,
      members: publicMembers
    });
  }
}

function broadcastAll(code, obj) {
  const room = rooms.get(code);
  if (!room) return;
  for (const m of room.members) {
    sendJson(m.ws, obj);
  }
}

wss.on("connection", (ws) => {
  ws.roomCode = null;
  ws.playerId = -1;

  ws.on("message", (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch {
      return;
    }

    if (msg.type === "create_room") {
      const code = generateRoomCode();
      const member = {
        ws,
        id: 0,
        name: String(msg.name || "Host").slice(0, 20),
        token: String(msg.token || "top_hat"),
        dice_skin: String(msg.dice_skin || "kintsugi_gold")
      };
      rooms.set(code, {
        map_id: String(msg.map_id || "atlantic_city"),
        rules: msg.rules || {},
        started: false,
        members: [member]
      });
      ws.roomCode = code;
      ws.playerId = 0;
      broadcastRoomState(code);
      return;
    }

    if (msg.type === "join_room") {
      const code = String(msg.room_code || "").trim();
      const room = rooms.get(code);
      if (!room) {
        sendJson(ws, { type: "error", message: `Room #${code} not found.` });
        return;
      }
      if (room.started) {
        sendJson(ws, { type: "error", message: `Room #${code} already started.` });
        return;
      }
      if (room.members.length >= 6) {
        sendJson(ws, { type: "error", message: `Room #${code} is full (max 6 players).` });
        return;
      }
      const newId = room.members.length;
      room.members.push({
        ws,
        id: newId,
        name: String(msg.name || `Player ${newId + 1}`).slice(0, 20),
        token: String(msg.token || "race_car"),
        dice_skin: String(msg.dice_skin || "classic_ivory")
      });
      ws.roomCode = code;
      ws.playerId = newId;
      broadcastRoomState(code);
      return;
    }

    if (msg.type === "start_match") {
      const code = ws.roomCode;
      const room = rooms.get(code);
      if (!room || ws.playerId !== 0) return;
      room.started = true;
      room.map_id = String(msg.map_id || room.map_id);
      room.rules = msg.rules || room.rules;
      broadcastAll(code, {
        type: "match_started",
        room_code: code,
        map_id: room.map_id,
        rules: room.rules,
        seed: Number(msg.seed || Date.now()),
        members: room.members.map((m) => ({
          id: m.id,
          name: m.name,
          token: m.token,
          dice_skin: m.dice_skin
        }))
      });
      return;
    }

    if (msg.type === "game_action") {
      const code = ws.roomCode;
      if (!code || !rooms.has(code)) return;
      broadcastAll(code, {
        type: "game_action",
        sender_id: ws.playerId,
        action: msg.action,
        data: msg.data || {}
      });
      return;
    }

    if (msg.type === "chat") {
      const code = ws.roomCode;
      const room = rooms.get(code);
      if (!room) return;
      const sender = room.members.find((m) => m.id === ws.playerId);
      broadcastAll(code, {
        type: "chat",
        sender_name: sender ? sender.name : "Player",
        text: String(msg.text || "").slice(0, 140),
        is_emoji: Boolean(msg.is_emoji)
      });
    }
  });

  ws.on("close", () => {
    const code = ws.roomCode;
    if (!code || !rooms.has(code)) return;
    const room = rooms.get(code);
    room.members = room.members.filter((m) => m.ws !== ws);
    if (room.members.length === 0) {
      rooms.delete(code);
    } else if (!room.started) {
      room.members.forEach((m, idx) => {
        m.id = idx;
        m.ws.playerId = idx;
      });
      broadcastRoomState(code);
    }
  });
});

server.listen(PORT, () => {
  console.log(`MONOPOLY World Edition Relay Server listening on port ${PORT}`);
});
