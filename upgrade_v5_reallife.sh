#!/data/data/com.termux/files/usr/bin/bash
set -e
[ -f scripts/v5/Game.gd ] || { echo "ERROR: scripts/v5/Game.gd nahi mila"; exit 1; }
B="backups/pre_v5_reallife_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$B"
cp -r scripts/v5 "$B/"

python3 - << 'PY'
with open("scripts/v5/Game.gd", "r") as f:
    g = f.read()

if "var weather: String" not in g:
    g = g.replace(
        "var night: float = 0.0",
        "var night: float = 0.0\nvar game_minute: int = 510\nvar game_day: int = 1\nvar clock_acc: float = 0.0\nvar weather: String = \"Sunny\"\nvar weather_acc: float = 0.0\nvar traffic_acc: float = 0.0\nvar traffic_state: int = 0\nvar rain_drops: Array[Vector2] = []"
    )
    g = g.replace(
        "\tD.save(s)",
        "\tfor i: int in range(36):\n\t\train_drops.append(Vector2(randf_range(0.0, MAP.x), randf_range(0.0, MAP.y)))\n\tD.save(s)",
        1
    )
    g = g.replace(
        "\tnight = clampf(0.5 - cos(t * TAU / 120.0), 0.0, 1.0)",
        "\tclock_acc += dt\n\tif clock_acc >= 0.25:\n\t\tclock_acc = 0.0\n\t\tgame_minute += 1\n\t\tif game_minute >= 1440:\n\t\t\tgame_minute = 0\n\t\t\tgame_day += 1\n\tweather_acc += dt\n\tif weather_acc >= 45.0:\n\t\tweather_acc = 0.0\n\t\tvar wlist: Array[String] = [\"Sunny\", \"Breezy\", \"Light Rain\"]\n\t\tweather = wlist[randi() % 3]\n\ttraffic_acc += dt\n\tif traffic_acc >= 5.0:\n\t\ttraffic_acc = 0.0\n\t\ttraffic_state = (traffic_state + 1) % 3\n\tif weather == \"Light Rain\":\n\t\tfor i: int in range(rain_drops.size()):\n\t\t\tvar rp: Vector2 = rain_drops[i] + Vector2(60.0, 220.0) * dt\n\t\t\tif rp.y > MAP.y or rp.x > MAP.x:\n\t\t\t\trp = Vector2(randf_range(-40.0, MAP.x), -20.0)\n\t\t\train_drops[i] = rp\n\tnight = clampf(sin(float(game_minute) / 1440.0 * TAU + PI * 0.5) * 0.5 + 0.5, 0.0, 0.85)"
    )
    light_draw = """
# Traffic Lights & Weather
for rx: float in ROAD_X:
for ry: float in ROAD_Y:
var lp: Vector2 = Vector2(rx + 84.0, ry - 84.0)
lights.draw_rect(Rect2(lp + Vector2(-4, -36), Vector2(8, 38)), Color("262b33"))
lights.draw_rect(Rect2(lp + Vector2(-10, -64), Vector2(20, 42)), Color("11151b"))
lights.draw_circle(lp + Vector2(0, -54), 4.0, Color("f04444") if traffic_state == 0 else Color("4a2020"))
lights.draw_circle(lp + Vector2(0, -43), 4.0, Color("ffd34d") if traffic_state == 1 else Color("4a3f1a"))
lights.draw_circle(lp + Vector2(0, -32), 4.0, Color("4ce08a") if traffic_state == 2 else Color("1d452e"))
if weather == "Light Rain":
for rp: Vector2 in rain_drops:
lights.draw_line(rp, rp + Vector2(7, 16), Color(0.75, 0.88, 1.0, 0.55), 1.8)
"""
    g = g + light_draw.replace("\t# Traffic Lights & Weather", "func _draw_extra_lights() -> void:")
    g = g.replace(
        "\tfor f: Dictionary in fx:",
        "\t_draw_extra_lights()\n\tfor f: Dictionary in fx:"
    )
    with open("scripts/v5/Game.gd", "w") as f:
        f.write(g)

with open("scripts/v5/Hud.gd", "r") as f:
    h = f.read()

if "game_minute" not in h:
    h = h.replace(
        'top.text = "Lv.%d   Coins %d   Energy %d/%d" % [game.level(), s["coins"], s["energy"], game.max_energy()]',
        'var hr: int = int(game.game_minute / 60) % 24\n\tvar ampm: String = "AM" if hr < 12 else "PM"\n\tvar h12: int = hr % 12\n\tif h12 == 0: h12 = 12\n\ttop.text = "Lv.%d  Coins %d  Energy %d/%d  |  Day %d %02d:%02d %s  (%s)" % [game.level(), s["coins"], s["energy"], game.max_energy(), game.game_day, h12, game.game_minute % 60, ampm, game.weather]'
    )
    with open("scripts/v5/Hud.gd", "w") as f:
        f.write(h)
PY

echo "v5 Real-Life upgrade complete! Backup: $B"
