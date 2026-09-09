#!/usr/bin/env python3
"""
Genera PokemonRojoFuegoDex/PokemonRojoFuegoDex/pokemon_data.json a partir de los datos
públicos de PokeAPI (https://github.com/PokeAPI/pokeapi, data/v2/csv).

Los CSV se descargan a un caché local la primera vez:

    python3 Tools/build_pokemon_data.py [--cache DIR]

La fuente da, por versión de juego, cada slot de encuentro con su rareza (%), método y
niveles, así que las probabilidades del JSON son las del juego, no estimaciones.
"""
import argparse, csv, io, json, os, sys, urllib.request

BASE = "https://raw.githubusercontent.com/PokeAPI/pokeapi/master/data/v2/csv"
FILES = [
    "versions.csv", "encounters.csv", "encounter_slots.csv", "encounter_methods.csv",
    "encounter_condition_value_map.csv", "encounter_condition_values.csv",
    "location_areas.csv", "locations.csv", "location_names.csv",
    "pokemon_species.csv", "pokemon_species_names.csv",
    "types.csv", "pokemon_types.csv", "type_names.csv",
    "pokemon_evolution.csv", "evolution_triggers.csv", "items.csv", "item_names.csv",
]
FIRERED, LEAFGREEN = "10", "11"
ES, EN = "7", "9"
ART = ("https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/"
       "other/official-artwork/{}.png")

# --- Nombres de zona en español. En la app se muestra también el nombre oficial en inglés,
# que es el que usan las guías del juego.
ZONES = {
    "Pallet Town": "Pueblo Paleta", "Viridian City": "Ciudad Verde",
    "Viridian Forest": "Bosque Verde", "Mt. Moon": "Monte Moon",
    "Cerulean City": "Ciudad Celeste", "Cerulean Cave": "Cueva Celeste",
    "Vermilion City": "Ciudad Carmín", "S.S. Anne": "S.S. Anne",
    "Diglett's Cave": "Cueva Diglett", "Rock Tunnel": "Túnel Roca",
    "Kanto Power Plant": "Central de Energía", "Pokémon Tower": "Torre Pokémon",
    "Celadon City": "Ciudad Azulona", "Saffron City": "Ciudad Azafrán",
    "Kanto Underground Path": "Túnel subterráneo", "Fuchsia City": "Ciudad Fucsia",
    "Safari Zone": "Zona Safari", "Cinnabar Island": "Isla Canela",
    "Pokémon Mansion": "Mansión Pokémon", "Seafoam Islands": "Islas Espuma",
    "Victory Road": "Calle Victoria", "Roaming Kanto": "Kanto (Pokémon errante)",
    "kanto-pokecenter": "Centro Pokémon",
    # Islas Sete
    "One Island": "Isla Uno", "Four Island": "Isla Cuatro", "Five Island": "Isla Cinco",
    "Treasure Beach": "Playa del Tesoro", "Kindle Road": "Camino Ígneo",
    "Mt. Ember": "Monte Ascua", "Berry Forest": "Bosque Baya",
    "Cape Brink": "Cabo Borde", "Bond Bridge": "Puente Lazo",
    "Five Isle Meadow": "Prado de Isla Cinco", "Water Path": "Camino del Agua",
    "Ruin Valley": "Valle Ruina", "Memorial Pillar": "Pilar Conmemorativo",
    "Resort Gorgeous": "Complejo Fastuoso", "Water Labyrinth": "Laberinto Acuático",
    "Green Path": "Camino Verde", "Outcast Island": "Isla Marginada",
    "Sevault Canyon": "Cañón Sevault", "Tanoby Ruins": "Ruinas Tanoby",
    "Trainer Tower": "Torre Entrenador", "Icefall Cave": "Cueva Helada",
    "Lost Cave": "Cueva Perdida", "Altering Cave": "Cueva Cambiante",
    "Pattern Bush": "Bosque Laberinto", "Three Isle Port": "Puerto de Isla Tres",
    "Canyon Entrance": "Entrada del Cañón", "Navel Rock": "Roca Ombligo",
    "Birth Island": "Isla Génesis",
    "Monean Chamber": "Cámara Monean", "Liptoo Chamber": "Cámara Liptoo",
    "Weepth Chamber": "Cámara Weepth", "Dilford Chamber": "Cámara Dilford",
    "Scufib Chamber": "Cámara Scufib", "Rixy Chamber": "Cámara Rixy",
    "Viapos Chamber": "Cámara Viapos",
}

AREAS = {
    "": "", "area": "",
    "1f": "1F", "2f": "2F", "3f": "3F", "4f": "4F", "5f": "5F", "6f": "6F", "7f": "7F",
    "b1f": "B1F", "b2f": "B2F", "b3f": "B3F", "b4f": "B4F",
    "cave": "Cueva", "inside": "Interior", "summit": "Cima", "entrance": "Entrada",
    "waterfall": "Catarata", "item-rooms": "Salas con objetos",
    "1f-cave-behind-team-rocket": "1F, cueva tras el Team Rocket",
    "north-towards-pewter-city": "Norte (hacia Ciudad Plateada)",
    "south-towards-viridian-city": "Sur (hacia Ciudad Verde)",
    "pokemon-center": "Centro Pokémon",
    "celadon-mansion": "Mansión Azulona", "prize-corner": "Casino",
    "cinnabar-lab": "Laboratorio de Isla Canela", "fighting-dojo": "Dojo de Lucha",
    "silph-co-7f": "Silph S.A. 7F",
    "middle": "Zona central", "area-1-east": "Zona 1 este",
    "area-2-north": "Zona 2 norte", "area-3-west": "Zona 3 oeste",
}
for i in range(1, 11):
    AREAS[f"room-{i}"] = f"Sala {i}"
for letter in "abcdefghi":
    AREAS[letter] = f"Sala {letter.upper()}"

METHODS = {
    "walk": "Hierba alta / suelo", "surf": "Surf", "old-rod": "Caña vieja",
    "good-rod": "Caña buena", "super-rod": "Supercaña", "rock-smash": "Golpe Roca",
    "gift": "Regalo", "gift-egg": "Huevo de regalo", "static": "Encuentro fijo",
    "npc-trade": "Intercambio con PNJ", "pokeflute": "Poké Flauta",
    "roaming-grass": "Errante (hierba)",
    "colosseum-bonus-disc-jpn": "Disco extra de Pokémon Colosseum (Japón)",
}
METHOD_ORDER = ["walk", "surf", "rock-smash", "old-rod", "good-rod", "super-rod",
                "pokeflute", "static", "gift", "gift-egg", "npc-trade", "roaming-grass",
                "colosseum-bonus-disc-jpn"]

CONDITIONS = {
    "starter-bulbasaur": "Si eliges a Bulbasaur",
    "starter-charmander": "Si eliges a Charmander",
    "starter-squirtle": "Si eliges a Squirtle",
    "item-helix-fossil": "Revive el Fósil Hélix",
    "item-dome-fossil": "Revive el Fósil Domo",
    "item-old-amber": "Revive el Ámbar Viejo",
    "first-party-pokemon-high-friendship": "Con mucha amistad en el equipo",
    "story-progress-beat-elite-four-round-two": "Tras vencer al Alto Mando por 2ª vez",
}
for coins in (180, 500, 2800, 5500, 9999):
    CONDITIONS[f"coins-{coins}"] = f"Premio del Casino: {coins} fichas"

TRADE_CONDITION = {
    "trade-abra": "Abra", "trade-nidoran-m": "Nidoran♂", "trade-nidorino": "Nidorino",
    "trade-golduck": "Golduck", "trade-poliwhirl": "Poliwhirl", "trade-spearow": "Spearow",
    "trade-raichu": "Raichu", "trade-venonat": "Venonat", "trade-ponyta": "Ponyta",
}

# Especies que el juego no permite obtener aunque su evolución exista en los datos.
NOT_IN_FRLG = {196: "Espeon", 197: "Umbreon"}  # FRLG no tiene ciclo día/noche

EVENT_ONLY = {
    151: "Mew: solo por eventos oficiales de Nintendo; no aparece en el juego.",
    386: "Deoxys: solo con el Pase Aurora (evento) en Isla Génesis.",
    250: "Ho-Oh: solo con el Ticket Místico (evento) en Roca Ombligo.",
    251: "Celebi: solo por eventos oficiales; no se puede encontrar jugando.",
    249: "Lugia: solo con el Ticket Místico (evento) en Roca Ombligo.",
}


SEVII = {
    "One Island", "Four Island", "Five Island", "Treasure Beach", "Kindle Road", "Mt. Ember",
    "Berry Forest", "Cape Brink", "Bond Bridge", "Five Isle Meadow", "Water Path",
    "Ruin Valley", "Memorial Pillar", "Resort Gorgeous", "Water Labyrinth", "Green Path",
    "Outcast Island", "Sevault Canyon", "Tanoby Ruins", "Trainer Tower", "Icefall Cave",
    "Lost Cave", "Altering Cave", "Pattern Bush", "Three Isle Port", "Canyon Entrance",
    "Navel Rock", "Birth Island", "Monean Chamber", "Liptoo Chamber", "Weepth Chamber",
    "Dilford Chamber", "Scufib Chamber", "Rixy Chamber", "Viapos Chamber",
}

# Casos que los datos etiquetan como "regalo" pero que en el juego funcionan de otra forma.
SPECIAL_HOW = {
    129: "Un vendedor te lo ofrece por 500 en el Centro Pokémon de la Ruta 3.",
}


def es_zone(en, identifier):
    """Nombre de zona en español; las rutas se traducen por patrón."""
    if en in ZONES:
        return ZONES[en]
    if en.startswith("Sea Route "):
        return "Ruta marina " + en.split()[-1]
    if en.startswith("Route "):
        return "Ruta " + en.split()[-1]
    return ZONES.get(identifier, en)


def fetch(cache):
    os.makedirs(cache, exist_ok=True)
    for name in FILES:
        path = os.path.join(cache, name)
        if not os.path.exists(path):
            print(f"descargando {name}…", file=sys.stderr)
            with urllib.request.urlopen(f"{BASE}/{name}", timeout=120) as r:
                data = r.read()
            with open(path, "wb") as fh:
                fh.write(data)


def read(cache, name):
    with open(os.path.join(cache, name), encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def build(cache):
    fetch(cache)
    R = lambda n: read(cache, n)

    species = {r["id"]: r for r in R("pokemon_species.csv")}
    name_es = {r["pokemon_species_id"]: r["name"]
               for r in R("pokemon_species_names.csv") if r["local_language_id"] == ES}
    type_es = {r["type_id"]: r["name"]
               for r in R("type_names.csv") if r["local_language_id"] == ES}
    ptypes = {}
    for r in R("pokemon_types.csv"):
        ptypes.setdefault(r["pokemon_id"], []).append((int(r["slot"]), r["type_id"]))
    loc_en = {r["location_id"]: r["name"]
              for r in R("location_names.csv") if r["local_language_id"] == EN}
    locations = {r["id"]: r for r in R("locations.csv")}
    areas = {r["id"]: r for r in R("location_areas.csv")}
    slots = {r["id"]: r for r in R("encounter_slots.csv")}
    methods = {r["id"]: r["identifier"] for r in R("encounter_methods.csv")}
    cond_val = {r["id"]: r["identifier"] for r in R("encounter_condition_values.csv")}
    cond_map = {}
    for r in R("encounter_condition_value_map.csv"):
        cond_map.setdefault(r["encounter_id"], []).append(cond_val[r["encounter_condition_value_id"]])
    triggers = {r["id"]: r["identifier"] for r in R("evolution_triggers.csv")}
    item_es = {r["item_id"]: r["name"]
               for r in R("item_names.csv") if r["local_language_id"] == ES}
    items = {r["id"]: r for r in R("items.csv")}

    def zone_of(area_id):
        area = areas[area_id]
        loc = locations[area["location_id"]]
        en = loc_en.get(area["location_id"], loc["identifier"])
        return es_zone(en, loc["identifier"]), en, \
            AREAS.get(area["identifier"], area["identifier"].replace("-", " ").title())

    # --- encuentros: se suman las rarezas de todos los slots de la misma especie
    # en la misma zona y con el mismo método.
    def encounters_for(version):
        agg = {}
        for e in R("encounters.csv"):
            if e["version_id"] != version:
                continue
            slot = slots[e["encounter_slot_id"]]
            method = methods[slot["encounter_method_id"]]
            if method == "colosseum-bonus-disc-jpn":
                continue  # bonus japonés de Pokémon Colosseum, no se obtiene jugando
            zone, zone_en, area = zone_of(e["location_area_id"])
            notes = []
            for c in cond_map.get(e["id"], []):
                if c in TRADE_CONDITION:
                    notes.append(f"Pide a cambio un {TRADE_CONDITION[c]}")
                elif c in CONDITIONS:
                    notes.append(CONDITIONS[c])
            key = (e["pokemon_id"], zone, zone_en, area, method, " · ".join(sorted(set(notes))))
            cur = agg.setdefault(key, {"chance": 0.0, "min": 100, "max": 0})
            cur["chance"] += float(slot["rarity"] or 0)
            cur["min"] = min(cur["min"], int(e["min_level"]))
            cur["max"] = max(cur["max"], int(e["max_level"]))
        out = {}
        for (pid, zone, zone_en, area, method, note), v in agg.items():
            chance = min(round(v["chance"], 1), 100.0)
            out.setdefault(pid, []).append({
                "zone": zone, "zoneEn": zone_en, "area": area,
                "region": "Islas Sete" if zone_en in SEVII else "Kanto",
                "method": METHODS.get(method, method), "methodKey": method,
                "minLevel": v["min"], "maxLevel": v["max"],
                "chance": chance, "note": note,
            })
        for pid in out:
            out[pid].sort(key=lambda e: (METHOD_ORDER.index(e["methodKey"])
                                         if e["methodKey"] in METHOD_ORDER else 99,
                                         -e["chance"], e["zone"]))
        return out

    fr = encounters_for(FIRERED)
    lg = encounters_for(LEAFGREEN)

    # --- evoluciones (se prioriza la regla vigente en 3ª generación)
    evo = {}
    for r in R("pokemon_evolution.csv"):
        sid = r["evolved_species_id"]
        if int(sid) > 386:
            continue
        prev = evo.get(sid)
        if prev is None or int(r["version_group_id"]) < int(prev["version_group_id"]):
            evo[sid] = r

    def evo_text(sid):
        r = evo.get(sid)
        if not r:
            return None
        base = species[sid]["evolves_from_species_id"]
        base_name = name_es.get(base, "") if base else ""
        trigger = triggers[r["evolution_trigger_id"]]
        if trigger == "level-up":
            if r["minimum_level"]:
                how = f"sube a {base_name} al nivel {r['minimum_level']}"
            elif r["minimum_happiness"]:
                how = f"sube la amistad de {base_name} y sube un nivel"
            else:
                how = f"haz subir de nivel a {base_name}"
            if r["known_move_id"]:
                how += " conociendo un movimiento concreto"
        elif trigger == "trade":
            held = item_es.get(r["held_item_id"], items.get(r["held_item_id"], {}).get("identifier"))
            how = f"intercambia a {base_name}" + (f" con {held} equipado" if held else "")
        elif trigger == "use-item":
            stone = item_es.get(r["trigger_item_id"], "una piedra evolutiva")
            how = f"usa {stone} en {base_name}"
        else:
            how = f"evoluciona desde {base_name}"
        return how[0].upper() + how[1:] + "."

    # --- especies que se pueden conseguir en Rojo Fuego
    kanto = {str(i) for i in range(1, 152)}
    obtainable = set(fr) | kanto | {str(i) for i in EVENT_ONLY}
    changed = True
    while changed:  # evoluciones encadenadas de lo que sí se puede conseguir
        changed = False
        for sid, sp in species.items():
            if int(sid) > 386 or sid in obtainable:
                continue
            base = sp["evolves_from_species_id"]
            if base and base in obtainable and int(sid) not in NOT_IN_FRLG:
                obtainable.add(sid)
                changed = True

    entries = []
    for sid in sorted(obtainable, key=int):
        sp = species.get(sid)
        if not sp:
            continue
        encs = fr.get(sid, [])
        types = [type_es[t] for _, t in sorted(ptypes.get(sid, []))]
        base = sp["evolves_from_species_id"]
        etext = evo_text(sid) if base in obtainable else None

        if int(sid) in EVENT_ONLY:
            kind, how = "event", EVENT_ONLY[int(sid)]
        elif encs:
            guaranteed = [e for e in encs
                          if e["methodKey"] in ("gift", "gift-egg", "static", "npc-trade", "pokeflute")]
            main = max(guaranteed or encs, key=lambda e: e["chance"])
            kind = {"gift": "gift", "gift-egg": "gift", "static": "static",
                    "pokeflute": "static", "npc-trade": "npc-trade",
                    "roaming-grass": "roaming"}.get(main["methodKey"], "wild")
            where = main["zone"] + (f" ({main['area']})" if main["area"] else "")
            if kind == "wild":
                how = (f"Sale en estado salvaje. Mejor sitio: {where} — {main['method']}, "
                       f"{fmt_pct(main['chance'])} a Nv. {lvl(main)}.")
            elif kind == "gift":
                how = f"Te lo regalan en {where}." + (f" {main['note']}." if main["note"] else "")
            elif kind == "static":
                if main["methodKey"] == "pokeflute":
                    how = f"Despiértalo con la Poké Flauta en {where} (Nv. {lvl(main)})."
                else:
                    how = f"Encuentro fijo en {where} a Nv. {lvl(main)}."
                if main["note"]:
                    how += f" {main['note']}."
            elif kind == "npc-trade":
                how = f"Intercambio con un PNJ en {where}." + (f" {main['note']}." if main["note"] else "")
            elif kind == "roaming":
                how = "Pokémon errante por las rutas de Kanto." + (f" {main['note']}." if main["note"] else "")
            else:
                how = f"Evento: {where}."
            if etext:
                how += f" También: {etext[0].lower() + etext[1:]}"
            if int(sid) in SPECIAL_HOW:
                how = SPECIAL_HOW[int(sid)]
        elif etext and base in obtainable:
            kind = "evolution"
            how = etext
        elif sid in lg:
            kind = "leafgreen"
            main = lg[sid][0]
            where = main["zone"] + (f" ({main['area']})" if main["area"] else "")
            how = (f"Exclusivo de Pokémon Verde Hoja (allí sale en {where}). "
                   f"En Rojo Fuego solo por intercambio.")
        else:
            kind = "trade-only"
            how = "No aparece en Rojo Fuego: consíguelo por intercambio con otro juego."

        entries.append({
            "id": int(sid),
            "name": name_es.get(sid, sp["identifier"].title()),
            "types": types,
            "imageURL": ART.format(sid),
            "availability": kind,
            "howToGet": how,
            "evolutionNote": etext or "",
            "encounters": encs,
        })
    return entries


def lvl(e):
    return f"{e['minLevel']}" if e["minLevel"] == e["maxLevel"] else f"{e['minLevel']}-{e['maxLevel']}"


def fmt_pct(c):
    return (f"{c:.0f}%" if float(c).is_integer() else f"{c:g}%")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", default=".pokeapi-csv")
    ap.add_argument("--out", default="PokemonRojoFuegoDex/PokemonRojoFuegoDex/pokemon_data.json")
    a = ap.parse_args()
    entries = build(a.cache)
    with open(a.out, "w", encoding="utf-8") as fh:
        json.dump(entries, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    wild = sum(1 for e in entries if e["availability"] == "wild")
    print(f"{len(entries)} especies · {wild} salvajes · "
          f"{sum(len(e['encounters']) for e in entries)} encuentros → {a.out}")


if __name__ == "__main__":
    main()
