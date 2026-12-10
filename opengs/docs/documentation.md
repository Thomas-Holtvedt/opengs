# Open Grand Strategy — Documentation

## Contents
1. [About the Project](#1-about-the-project)
2. [Licence](#2-licence)
3. [Requirements and Building](#3-requirements-and-building)
4. [Repository Structure](#4-repository-structure)
5. [Architecture](#5-architecture)
6. [Data Files](#6-data-files)
7. [GDExtension Reference](#7-gdextension-reference)
8. [How To: Add a Map Mode (GDScript)](#8-how-to-add-a-map-mode-gdscript)
9. [How To: Add a Province Component (C++)](#9-how-to-add-a-province-component-c)
10. [Known Limitations](#10-known-limitations)

---

## 1. About the Project

**Open Grand Strategy (OpenGS)** is an open-source 3D grand strategy map for the Godot engine, built to follow the core methods of Paradox-style maps.

**Features**
- Selectable provinces
- Toggleable map modes (Political, Ideology, Province, Territory, Terrain)
- 3D map with flat, sphere and repeating projections
- Smooth, dynamic borders (SDF generated with Jump Flooding)
- Dynamic country name labels
- 3D terrain from height and normal maps
- In-game editor for provinces, countries and flags

**Links**
- Source: https://github.com/Thomas-Holtvedt/opengs
- YouTube series: https://www.youtube.com/playlist?list=PLz7HHPGLr7NLGJOin49X8VKNHoMHNfaKd
- Discord: https://discord.gg/6pRc9f6g6S

Created by Thomas Holtvedt (Good Solution Interactive).

---

## 2. Licence

OpenGS is released under the **MIT Licence** (see `opengs/LICENSE`).

In short, you may use, copy, change, merge, publish, distribute, sublicense and sell the software, for commercial and private use.
The only condition is that the copyright and licence notice is included in copies of the software. The software comes without warranty. 
Credit is appreciated but not required.

---

## 3. Requirements and Building

| Item | Version / Note |
|---|---|
| Godot | 4.7 (Forward+). The GDExtension sets `compatibility_minimum = 4.5` |
| C++ | C++23 (`/std:c++23preview`, MSVC) |
| Build tool | SCons |
| Bindings | `godot-cpp` (git submodule) |

**Build the GDExtension** from the repository root:

```bash
git submodule update --init
scons
```

The library goes to `opengs/bin/` (for example `opengs.windows.template_debug.x86_64.dll`) and is loaded through `opengs/bin/opengs.gdextension`.

**Run the project:** open `opengs/project.godot` in Godot and press Play. GDScript needs no build step. Rebuild with `scons` only after changing anything in `src/`.

---

## 4. Repository Structure

```
opengs/                     Repository root
├── SConstruct              C++ build script
├── godot-cpp/              Godot C++ bindings (submodule)
├── src/                    GDExtension source (C++)
│   ├── register_types.cpp  Registers the extension classes
│   ├── bridge/             Godot-facing nodes (DataBridge, DataImportBridge, SimulationBridge)
│   ├── ecs/                Entity, Components, Datatable, Database
│   ├── definitions/        Non-ECS objects (TerrainType, Ideology)
│   ├── import/             File importers (txt / json → Database)
│   ├── simulation/         TimeSimulation
│   ├── utilities/          Conversions, DateTime
│   └── external/           nlohmann/json
├── test/                   C++ test harness
└── opengs/                 Godot project
	├── main.tscn / main.gd Entry scene, bootstraps everything
	├── core/
	│   ├── database/       Database, Importer, BaseImporter, FlagData
	│   ├── controllers/    Camera and system controllers
	│   ├── simulation/     Simulation (extends SimulationBridge)
	│   ├── game_objects/   Flag
	│   ├── ui/             Menus, loading screen, map mode panel, date display
	│   └── utils/          GameCoordinator, flag generator, math helpers
	├── map/
	│   ├── map.gd          Map node: projection, textures, map modes
	│   ├── map_objects/    MapMode, LutGenerator, mesh generator, country labels
	│   └── map_shaders/    Land shader, LUT and JFA compute shaders
	├── editor/             In-game editor: mutators, exporters, editor UI
	├── game/               Game UI (province info)
	├── data/               Definitions, history and map images
	├── assets/             Flags, fonts
	└── docs/               Documentation
```

---

## 5. Architecture

### 5.1 Design Principles
- **Signal up, call down.** Nodes know their children, but not their parents or siblings.
- **No globals in GDScript.** The one shared state is the C++ `Database`, reached through bridge nodes.
- **Data and simulation in C++, presentation in GDScript.**

### 5.2 Data Flow

```
data/*.txt, *.json
	  │  (DataImportBridge → Importer:: functions)
	  ▼
C++ Database  ── ECS datatables (countries, provinces, territories)
	  │  (DataBridge getters/setters)
	  ▼
GDScript (Database node) → MapMode → shaders / UI / labels
```

### 5.3 The C++ ECS

| Concept | File | Description |
|---|---|---|
| `Entity` | `ecs/entity.hpp` | A string ID, e.g. `PRV000001`, `SOV`, `TRT000001` |
| Components | `ecs/components.hpp` | Plain structs holding one piece of data (`Color`, `Owner`, `Terrain`, …) |
| `Datatable<...>` | `ecs/datatable.hpp` | An archetype: one column (`std::vector`) per component, indexed by entity |
| `Database` | `ecs/database.hpp` | The world. Holds every table and the methods that span tables (`set_province_owner`, …) |

All bridges share one `Database` instance through `get_database()`.

**Tables**

| Table | Components |
|---|---|
| `countries` | Color, OwnedProvinces, ControlledProvinces, BaseName, Capital, Ideology |
| `provinces` | Type, Color, Position, Terrain, Owner, Controller, Territory, BoundingBox |
| `territories` | Type, Color, Position, OwnedProvinces |
| `terrain_types` | `unordered_map<string, TerrainType>` |
| `ideologies` | `unordered_map<string, Ideology>` |

### 5.4 Startup Order (`main.gd`)
1. `importer.import_definition_data()`: terrain, ideologies, countries, provinces, territories
2. `importer.import_history_data(db)`: country, province and territory history, plus flags
3. `importer.import_assets(db, map)`: flag images, province and normal images, map config, fonts
4. Text flags are generated
5. `map.generate_map_textures(db)`: lookup texture and one `MapMode` per map mode type
6. `map.set_map_mode(POLITICAL)`, then country labels are created
7. The main menu is shown

### 5.5 Map Rendering and Province Lookup
Provinces are identified by their unique RGB colour in `data/map/provinces.png`.

1. **`LutGenerator`** (compute shader) turns the province image into a *lookup texture*. Each pixel stores the province's index as `(index % 256, index / 256)` in its R and G channels. It also works out each province's bounding box.
2. **`MapMode`** builds two 256×256 *colour maps* (primary and secondary). The pixel at a province's index holds the colour that province shows in that mode.
3. **The land shader** reads the lookup texture for each pixel, then fetches the colour from the colour map, and mixes primary and secondary with a stripe (owner and controller).

Changing map mode only swaps the two colour map textures. The geometry and lookup texture are never rebuilt.

---

## 6. Data Files

All paths are relative to `opengs/data/`.

### 6.1 Definitions (static)

| File | Format | Fields |
|---|---|---|
| `definitions/provinces.txt` | `;` separated, one per line | `id;type;r;g;b;x;y;terrain` |
| `definitions/territories.txt` | `;` separated | `id;type;r;g;b;x;y` |
| `definitions/countries.txt` | One tag per line | `TAG` |
| `definitions/terrain_types.json` | JSON object | `{ "id": { "base_name", "map_color": [r,g,b] } }` |
| `definitions/ideologies.json` | JSON object | `{ "ID": { "base_name", "map_color": [r,g,b] } }` |

Example province line:
```
PRV000001;lake;37;131;175;1532;112;lakes
```

Province types are `land`, `lake` and `ocean`.

### 6.2 History (start state)

| File | Content |
|---|---|
| `history/countries/<TAG>.json` | `base_name`, `capital`, `ideology`, `map_color` |
| `history/provinces/provinces.json` | `{ "PRV…": { "province_owner", "province_controller" } }` |
| `history/territories/territories.json` | `{ "TRT…": { "provinces": [ "PRV…", … ] } }` |
| `history/flags/<TAG>.json` | Flag layout: colours, icons, offsets, canton |

Every country in `countries.txt` needs a matching `history/countries/<TAG>.json`.

### 6.3 Map

| File | Purpose |
|---|---|
| `map/provinces.png` | Province colour map (the source of truth for shapes) |
| `map/normal.png`, `map/height.png` | Terrain lighting and height |
| `map/map_config.json` | `{ "map_projection": "SPHERE" \| "FLAT" }` |

---

## 7. GDExtension Reference

Three classes are registered in `register_types.cpp`. Each is a `Node`, and GDScript classes extend them:

| C++ class | GDScript class | Scene node |
|---|---|---|
| `DataImportBridge` | `Importer` | `Main/Importer` |
| `DataBridge` | `Database` | `Main/GameCoordinator/Database` |
| `SimulationBridge` | `Simulation` | `Main/GameCoordinator/Simulation` |

IDs are always `String`. Colours are Godot `Color` values, converted from and to 8-bit RGB.

### 7.1 DataImportBridge
Reads data files into the C++ database. Every method takes a Godot path (`res://…`) and prints a status line.

| Method | Reads |
|---|---|
| `import_terrain_definitions(path: String)` | `terrain_types.json` |
| `import_ideology_definitions(path: String)` | `ideologies.json` |
| `import_country_definitions(path: String)` | `countries.txt` |
| `import_province_definitions(path: String)` | `provinces.txt` (also fills the colour → ID map) |
| `import_territory_definitions(path: String)` | `territories.txt` |
| `import_country_history(folder: String)` | `history/countries/` |
| `import_province_history(path: String)` | `provinces.json` (owner, controller) |
| `import_territory_history(path: String)` | `territories.json` (province membership) |

Import the definitions before the history.

### 7.2 DataBridge
Reads and writes the C++ database.

**Terrain**

| Method | Returns |
|---|---|
| `get_terrain_list()` | `PackedStringArray` |
| `get_terrain_color(id: String)` | `Color` |
| `set_terrain_color(id: String, color: Color)` | — |
| `get_terrain_base_name(id: String)` | `String` |
| `set_terrain_base_name(id: String, name: String)` | — |

**Ideology**

| Method | Returns |
|---|---|
| `get_ideology_list()` | `PackedStringArray` |
| `get_ideology_color(id: String)` | `Color` |
| `set_ideology_color(id: String, color: Color)` | — |
| `get_ideology_base_name(id: String)` | `String` |
| `set_ideology_base_name(id: String, name: String)` | — |

**Country**

| Method | Returns |
|---|---|
| `get_country_list()` | `PackedStringArray` |
| `get_country_color(tag: String)` | `Color` |
| `set_country_color(tag: String, color: Color)` | — |
| `get_country_owned_province_list(tag: String)` | `PackedStringArray` |
| `get_country_controlled_province_list(tag: String)` | `PackedStringArray` |
| `get_country_capital(tag: String)` | `String` (province ID) |
| `set_country_capital(tag: String, province_id: String)` | — |
| `get_country_base_name(tag: String)` | `String` |
| `set_country_base_name(tag: String, name: String)` | — |
| `get_country_ideology(tag: String)` | `String` |
| `set_country_ideology(tag: String, ideology: String)` | — |

**Province**

| Method | Returns |
|---|---|
| `get_province_list()` | `PackedStringArray` (in index order) |
| `get_province_id(color: Color)` | `String` (`""` if not found) |
| `get_province_color(id: String)` | `Color` |
| `get_province_color_list()` | `PackedColorArray` |
| `get_province_center(id: String)` | `Vector2` |
| `set_province_center(id: String, center: Vector2)` | — |
| `get_province_type(id: String)` | `String` (`land` / `lake` / `ocean`) |
| `set_province_type(id: String, type: String)` | — |
| `get_province_terrain(id: String)` | `String` |
| `set_province_terrain(id: String, terrain: String)` | — |
| `get_province_owner(id: String)` | `String` (country tag) |
| `set_province_owner(id: String, tag: String)` | — updates the old and new country's owned lists |
| `get_province_controller(id: String)` | `String` |
| `set_province_controller(id: String, tag: String)` | — updates the controlled lists |
| `get_province_territory(id: String)` | `String` |
| `set_province_territory(id: String, territory_id: String)` | — updates the territory province lists |
| `get_province_index(id: String)` | `int` (row in the datatable, used for colour maps) |
| `get_province_bounding_box(id: String)` | `Rect2i` (pixels on the province image) |
| `set_province_bounding_box(id: String, box: Rect2i)` | — (set by `LutGenerator`) |

**Territory**

| Method | Returns |
|---|---|
| `get_territory_list()` | `PackedStringArray` |
| `get_territory_color(id: String)` | `Color` |
| `get_territory_center(id: String)` | `Vector2` |
| `set_territory_center(id: String, center: Vector2)` | — |
| `get_territory_type(id: String)` | `String` |
| `set_territory_type(id: String, type: String)` | — |
| `get_territory_owned_province_list(id: String)` | `PackedStringArray` |

### 7.3 SimulationBridge
Keeps the in-game date. It uses a fixed calendar with 365 days and no leap years.

| Method | Returns |
|---|---|
| `set_date(year: int, month: int, day: int, hour: int)` | — |
| `get_date()` | `Dictionary` `{ year, month, day, hour }` |
| `advance_hour()` | — rolls over into days, months and years |
| `advance_day()` | — |

The GDScript `Simulation` node adds game speed (`PAUSED`, `NORMAL`, `FAST`, `MAX`), ticks the clock in `_process`, and emits `date_changed(date_time: Dictionary)`.

---

## 8. How To: Add a Map Mode (GDScript)

The example adds a **Controller** map mode that colours provinces by controller only.

### Step 1: Add the type
`map/map.gd`:
```gdscript
enum MapModeType {POLITICAL, IDEOLOGY, PROVINCE, TERRITORY, TERRAIN, CONTROLLER}
```
`Map.generate_map_textures()` loops over the enum, so the new mode's colour maps are built automatically.

### Step 2: Define the colours
In `map/map_objects/map_mode.gd`, add a branch to the `match` in `create_color_maps()`:
```gdscript
Map.MapModeType.CONTROLLER:
    if province_type == "land":
        var p_controller: String = db.get_province_controller(province_id)
        map_color_primary = db.get_country_color(p_controller)
    else:
        map_color_primary = WATER_COLOR
    map_color_secondary = map_color_primary
```
- `map_color_primary` is the base colour.
- `map_color_secondary` is the stripe colour. Give it the same value to get a solid colour.

Any data you can read from `Database` can drive a map mode.

### Step 3: Add a button
1. Open `core/ui/ui_map_mode.tscn` and add a `Button` named `ButtonController` under `GridContainer`.
2. In `core/ui/ui_map_mode.gd`, connect it and emit the new type:
```gdscript
func _ready() -> void:
    ...
    $GridContainer/ButtonController.button_up.connect(_on_button_controller_button_up)

func _on_button_controller_button_up() -> void:
    change_map_mode_requested.emit(Map.MapModeType.CONTROLLER)
```
The signal already reaches `Map.set_map_mode()` through `Main`.

### Updating colours at runtime
If the data changes during play (for example an owner change), rebuild that mode's `MapMode` and call `set_map_mode()` again, or call `map.generate_map_textures(db)` to rebuild every mode.

---

## 9. How To: Add a Province Component (C++)

The example adds **Population**: read from `provinces.json`, readable and writable from GDScript.

### Step 1: Define the component
`src/ecs/components.hpp`:
```cpp
struct Population
{
	int population {0};
};
```
Components are plain data. Give every field a default value, because `add_record` fills missing components with defaults.

### Step 2: Add it to the provinces table
`src/ecs/database.hpp`:
```cpp
using Provinces = Datatable
	<Component::Type
	,Component::Color
	,Component::Position
	,Component::Terrain
	,Component::Owner
	,Component::Controller
	,Component::Territory
	,Component::BoundingBox
	,Component::Population
	>;
```
A component type can appear only once per table, because columns are looked up by type.

### Step 3: Import it
Add the field to `history/provinces/provinces.json`:
```json
"PRV003148": { "province_owner": "NNN", "province_controller": "NNN", "population": 1200 }
```
Then read it in `Importer::province_history` (`src/import/importer.hpp`):
```cpp
if (it.value().contains("population"))
{
	province_table.set_component(id, Component::Population {it.value()["population"]});
}
```
(For static data, add a column to `provinces.txt` and read it in `province_definitions` instead.)

### Step 4: Expose it to GDScript
`src/bridge/data_bridge.hpp`:

1. Add the getter and setter:
```cpp
int64_t get_province_population(const String& province_id)
{
	std::string id = Conversions::godot_string_to_std(province_id);
	return database.provinces.get_component<Component::Population>(id).population;
}

void set_province_population(const String& province_id, int64_t population)
{
	std::string id = Conversions::godot_string_to_std(province_id);
	database.provinces.set_component(id, Component::Population {static_cast<int>(population)});
}
```
2. Bind them in `_bind_methods()`:
```cpp
ClassDB::bind_method(D_METHOD("get_province_population"), &DataBridge::get_province_population);
ClassDB::bind_method(D_METHOD("set_province_population"), &DataBridge::set_province_population);
```

If a change affects other tables (as with owner, controller and territory), put that logic in a `Database` method and call it from the bridge.

### Step 5: Build and use it
Run `scons`, then restart Godot (or let it reload the extension):
```gdscript
var population: int = db.get_province_population("PRV003148")
```
The new component can now drive a map mode as well (see chapter 8).

---

## 10. Known Limitations

- **Unknown IDs are not errors.** `Datatable` uses `operator[]`, so an unknown ID quietly resolves to record 0 instead of failing. Check your IDs.
- **At most 65,536 provinces.** Colour maps are 256×256, one pixel per province.
- **Calendar.** There are no leap years.
- **Build setup.** `SConstruct` currently sets MSVC flags only (`/std:c++23preview`). Other compilers need `-std=c++23`.
