
#pragma once

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/color.hpp>
#include <vector>

#include "ecs/database.hpp"
#include "utilities/conversions.hpp"

class DataBridge : public Node
{
    GDCLASS(DataBridge, Node)

    private:
    Database& database = get_database();


    protected:
    static void _bind_methods()
    {
        // Terrain Types
        ClassDB::bind_method(D_METHOD("get_terrain_list"), &DataBridge::get_terrain_list);
        ClassDB::bind_method(D_METHOD("get_terrain_color"), &DataBridge::get_terrain_color);
        ClassDB::bind_method(D_METHOD("set_terrain_color"), &DataBridge::set_terrain_color);
        ClassDB::bind_method(D_METHOD("get_terrain_base_name"), &DataBridge::get_terrain_base_name);
        ClassDB::bind_method(D_METHOD("set_terrain_base_name"), &DataBridge::set_terrain_base_name);

        // Ideology
        ClassDB::bind_method(D_METHOD("get_ideology_list"), &DataBridge::get_ideology_list);
        ClassDB::bind_method(D_METHOD("get_ideology_color"), &DataBridge::get_ideology_color);
        ClassDB::bind_method(D_METHOD("set_ideology_color"), &DataBridge::set_ideology_color);
        ClassDB::bind_method(D_METHOD("get_ideology_base_name"), &DataBridge::get_ideology_base_name);
        ClassDB::bind_method(D_METHOD("set_ideology_base_name"), &DataBridge::set_ideology_base_name);

        // Country
        ClassDB::bind_method(D_METHOD("get_country_list"), &DataBridge::get_country_list);
        ClassDB::bind_method(D_METHOD("get_country_color"), &DataBridge::get_country_color);
        ClassDB::bind_method(D_METHOD("set_country_color"), &DataBridge::set_country_color);
        ClassDB::bind_method(D_METHOD("get_country_owned_province_list"), &DataBridge::get_country_owned_province_list);
        ClassDB::bind_method(D_METHOD("get_country_controlled_province_list"), &DataBridge::get_country_controlled_province_list);
        ClassDB::bind_method(D_METHOD("get_country_capital"), &DataBridge::get_country_capital);
        ClassDB::bind_method(D_METHOD("set_country_capital"), &DataBridge::set_country_capital);
        ClassDB::bind_method(D_METHOD("get_country_base_name"), &DataBridge::get_country_base_name);
        ClassDB::bind_method(D_METHOD("set_country_base_name"), &DataBridge::set_country_base_name);
        ClassDB::bind_method(D_METHOD("get_country_ideology"), &DataBridge::get_country_ideology);
        ClassDB::bind_method(D_METHOD("set_country_ideology"), &DataBridge::set_country_ideology);

        
        // Province
        ClassDB::bind_method(D_METHOD("get_province_list"), &DataBridge::get_province_list);
        ClassDB::bind_method(D_METHOD("get_province_id"), &DataBridge::get_province_id);
        ClassDB::bind_method(D_METHOD("get_province_color_list"), &DataBridge::get_province_color_list);
        ClassDB::bind_method(D_METHOD("get_province_color"), &DataBridge::get_province_color);
        ClassDB::bind_method(D_METHOD("get_province_center"), &DataBridge::get_province_center);
        ClassDB::bind_method(D_METHOD("set_province_center"), &DataBridge::set_province_center);
        ClassDB::bind_method(D_METHOD("get_province_type"), &DataBridge::get_province_type);
        ClassDB::bind_method(D_METHOD("set_province_type"), &DataBridge::set_province_type);
        ClassDB::bind_method(D_METHOD("get_province_terrain"), &DataBridge::get_province_terrain);
        ClassDB::bind_method(D_METHOD("set_province_terrain"), &DataBridge::set_province_terrain);
        ClassDB::bind_method(D_METHOD("get_province_owner"), &DataBridge::get_province_owner);
        ClassDB::bind_method(D_METHOD("set_province_owner"), &DataBridge::set_province_owner);
        ClassDB::bind_method(D_METHOD("get_province_controller"), &DataBridge::get_province_controller);
        ClassDB::bind_method(D_METHOD("set_province_controller"), &DataBridge::set_province_controller);
        ClassDB::bind_method(D_METHOD("get_province_territory"), &DataBridge::get_province_territory);
        ClassDB::bind_method(D_METHOD("set_province_territory"), &DataBridge::set_province_territory);
        ClassDB::bind_method(D_METHOD("get_province_index"), &DataBridge::get_province_index);
        ClassDB::bind_method(D_METHOD("get_province_bounding_box"), &DataBridge::get_province_bounding_box);
        ClassDB::bind_method(D_METHOD("set_province_bounding_box"), &DataBridge::set_province_bounding_box);

        // Province
        ClassDB::bind_method(D_METHOD("get_territory_list"), &DataBridge::get_territory_list);
        ClassDB::bind_method(D_METHOD("get_territory_color"), &DataBridge::get_territory_color);
        ClassDB::bind_method(D_METHOD("get_territory_center"), &DataBridge::get_territory_center);
        ClassDB::bind_method(D_METHOD("set_territory_center"), &DataBridge::set_territory_center);
        ClassDB::bind_method(D_METHOD("get_territory_type"), &DataBridge::get_territory_type);
        ClassDB::bind_method(D_METHOD("set_territory_type"), &DataBridge::set_territory_type);
        ClassDB::bind_method(D_METHOD("get_territory_owned_province_list"), &DataBridge::get_territory_owned_province_list);
    }

    public:
    // terrain Functions
    PackedStringArray get_terrain_list()
    {
        PackedStringArray result;
        result.resize(database.terrain_types.size());

        for (const auto& [key, value] : database.terrain_types) {
            result.push_back(Conversions::std_string_to_godot(key));
        }
        return result;
    }

    Color get_terrain_color(const String& tag)
    {
        std::string s = Conversions::godot_string_to_std(tag);
        Component::Color color = database.terrain_types[s].color;
        Color c(Color::from_rgba8(color.r, color.g, color.b));
        return c;
    }

    void set_terrain_color(const String& terrain, const Color& color)
    {
        std::string std_terrain = Conversions::godot_string_to_std(terrain);
        Component::Color c{color.get_r8(), color.get_g8(), color.get_b8()};
        database.terrain_types[std_terrain].color = c;
    }

    String get_terrain_base_name(const String& tag)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        Component::BaseName base_name_component = database.terrain_types[std_tag].base_name;
        std::string base_name = base_name_component.base_name;
        return Conversions::std_string_to_godot(base_name);
    }

    void set_terrain_base_name(const String& terrain, const String& name)
    {
        std::string std_terrain = Conversions::godot_string_to_std(terrain);
        std::string std_name = Conversions::godot_string_to_std(name);
        database.terrain_types[std_terrain].base_name = Component::BaseName{std_name};
    }

    // ideology Functions
    PackedStringArray get_ideology_list()
    {
        PackedStringArray result;
        result.resize(database.ideologies.size());

        for (const auto& [key, value] : database.ideologies) {
            result.push_back(Conversions::std_string_to_godot(key));
        }
        return result;
    }

    Color get_ideology_color(const String& id)
    {
        std::string s = Conversions::godot_string_to_std(id);
        Component::Color color = database.ideologies[s].color;
        Color c(Color::from_rgba8(color.r, color.g, color.b));
        return c;
    }

    void set_ideology_color(const String& id, const Color& color)
    {
        std::string std_id = Conversions::godot_string_to_std(id);
        Component::Color c{color.get_r8(), color.get_g8(), color.get_b8()};
        database.ideologies[std_id].color = c;
    }

    String get_ideology_base_name(const String& id)
    {
        std::string std_id = Conversions::godot_string_to_std(id);
        Component::BaseName base_name_component = database.ideologies[std_id].base_name;
        std::string base_name = base_name_component.base_name;
        return Conversions::std_string_to_godot(base_name);
    }

    void set_ideology_base_name(const String& id, const String& name)
    {
        std::string std_id = Conversions::godot_string_to_std(id);
        std::string std_name = Conversions::godot_string_to_std(name);
        database.ideologies[std_id].base_name = Component::BaseName{std_name};
    }

    // Country Functions
    PackedStringArray get_country_list()
    {
        std::vector<std::string> entities = database.countries.get_entity_list();
        PackedStringArray result;
        result.resize(entities.size());

        for (size_t i = 0; i < entities.size(); ++i)
        {
            result.set(i, Conversions::std_string_to_godot(entities[i]));
        }
        return result;
    }

    Color get_country_color(const String& tag)
    {
        std::string s = Conversions::godot_string_to_std(tag);
        Component::Color color = database.countries.get_component<Component::Color>(s);
        Color c(Color::from_rgba8(color.r, color.g, color.b));
        return c;
    }

    void set_country_color(const String& tag, const Color& color)
    {
        std::string s = Conversions::godot_string_to_std(tag);
        Component::Color c{color.get_r8(), color.get_g8(), color.get_b8()};
        database.countries.set_component<Component::Color>(s, c);
    }

    PackedStringArray get_country_owned_province_list(const String& tag)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        Component::OwnedProvinces owned_provinces = database.countries.get_component<Component::OwnedProvinces>(std_tag);
        
        PackedStringArray result;
        std::vector<std::string> province_list = owned_provinces.province_list;
        result.resize(province_list.size());

        for (size_t i = 0; i < province_list.size(); ++i)
        {
            result.set(i, Conversions::std_string_to_godot(province_list[i]));
        }
        return result;
    }

    PackedStringArray get_country_controlled_province_list(const String& tag)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        Component::ControlledProvinces controlled_provinces = database.countries.get_component<Component::ControlledProvinces>(std_tag);
        
        PackedStringArray result;
        std::vector<std::string> province_list = controlled_provinces.province_list;
        result.resize(province_list.size());

        for (size_t i = 0; i < province_list.size(); ++i)
        {
            result.set(i, Conversions::std_string_to_godot(province_list[i]));
        }
        return result;
    }


    String get_country_capital(const String& tag)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        Component::Capital capital_component = database.countries.get_component<Component::Capital>(std_tag);
        std::string capital = capital_component.capital;
        return Conversions::std_string_to_godot(capital);
    }

    void set_country_capital(const String& tag, const String& province_id)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        database.countries.set_component<Component::Capital>(std_tag, Component::Capital{std_province_id});
    }
    
    String get_country_base_name(const String& tag)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        Component::BaseName base_name_component = database.countries.get_component<Component::BaseName>(std_tag);
        std::string base_name = base_name_component.base_name;
        return Conversions::std_string_to_godot(base_name);
    }

    void set_country_base_name(const String& tag, const String& province_id)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        database.countries.set_component<Component::BaseName>(std_tag, Component::BaseName{std_province_id});
    }

    String get_country_ideology(const String& tag)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        Component::Ideology ideology_component = database.countries.get_component<Component::Ideology>(std_tag);
        std::string ideology = ideology_component.ideology;
        return Conversions::std_string_to_godot(ideology);
    }

    void set_country_ideology(const String& tag, const String& province_id)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        database.countries.set_component<Component::Ideology>(std_tag, Component::Ideology{std_province_id});
    }

    // Province Functions
    PackedStringArray get_province_list()
    {
        std::vector<std::string> entities = database.provinces.get_entity_list();
        PackedStringArray result;
        result.resize(entities.size());

        for (size_t i = 0; i < entities.size(); ++i)
        {
            result.set(i, String::utf8(entities[i].c_str()));
        }
        return result;
    }

    PackedColorArray get_province_color_list()
    {
        std::vector<Component::Color> color_list = database.provinces.get_column<Component::Color>();
        PackedColorArray color_array;
        color_array.resize(color_list.size());

        for (size_t i = 0; i < color_list.size(); ++i)
        {
            color_array.set(i, Color(color_list[i].r,color_list[i].g,color_list[i].b));
        }

        return color_array;
    }

    Color get_province_color(const String& id)
    {
        std::string s = Conversions::godot_string_to_std(id);
        Component::Color color = database.provinces.get_component<Component::Color>(s);
        Color c(Color::from_rgba8(color.r, color.g, color.b));
        return c;
    }

    String get_province_id(const Color& color)
    {
        Component::Color c{color.get_r8(), color.get_g8(), color.get_b8()};
        std::uint32_t color_int = Conversions::color_to_int(c);
        std::string std_id = database.provinces.get_id(color_int);
        String id = Conversions::std_string_to_godot(std_id);
        return id;
    }

    Vector2 get_province_center(const String& id)
    {
        std::string std_id = Conversions::godot_string_to_std(id);
        Component::Position province_center = database.provinces.get_component<Component::Position>(std_id);
        Vector2 pc(province_center.x, province_center.y);
        return pc;
    }

    void set_province_center(const String& id, const Vector2& pc)
    {
        std::string std_id = Conversions::godot_string_to_std(id);
        Component::Position pos{pc.x, pc.y};
        database.provinces.set_component<Component::Position>(std_id, pos);
    }

    String get_province_type(const String& province_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        Component::Type type_component = database.provinces.get_component<Component::Type>(std_province_id);
        std::string type = type_component.type;
        return Conversions::std_string_to_godot(type);
    }

    void set_province_type(const String& province_id, const String& type_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        std::string std_type_id = Conversions::godot_string_to_std(type_id);
        database.provinces.set_component<Component::Type>(std_province_id, Component::Type{std_type_id});
    }

    String get_province_terrain(const String& province_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        Component::Terrain terrain_component = database.provinces.get_component<Component::Terrain>(std_province_id);
        std::string terrain = terrain_component.terrain;
        return Conversions::std_string_to_godot(terrain);
    }

    void set_province_terrain(const String& province_id, const String& terrain_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        std::string std_terrain_id = Conversions::godot_string_to_std(terrain_id);
        database.provinces.set_component<Component::Terrain>(std_province_id, Component::Terrain{std_terrain_id});
    }
    
    String get_province_owner(const String& province_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        Component::Owner owner_component = database.provinces.get_component<Component::Owner>(std_province_id);
        std::string owner = owner_component.owner;
        return Conversions::std_string_to_godot(owner);
    }

    void set_province_owner(const String& province_id, const String& owner_tag)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        std::string std_owner_tag = Conversions::godot_string_to_std(owner_tag);
        database.set_province_owner(std_province_id, std_owner_tag); //Cross Table func
    }

    String get_province_controller(const String& province_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        Component::Controller controller_component = database.provinces.get_component<Component::Controller>(std_province_id);
        std::string controller = controller_component.controller;
        return Conversions::std_string_to_godot(controller);
    }

    void set_province_controller(const String& province_id, const String& controller_tag)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        std::string std_controller_tag = Conversions::godot_string_to_std(controller_tag);
        database.set_province_controller(std_province_id, std_controller_tag); //Cross Table func
    }

    String get_province_territory(const String& province_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        Component::Territory territory_component = database.provinces.get_component<Component::Territory>(std_province_id);
        std::string territory = territory_component.id;
        return Conversions::std_string_to_godot(territory);
    }

    void set_province_territory(const String& province_id, const String& territory_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        std::string std_territory_id = Conversions::godot_string_to_std(territory_id);
        database.set_province_territory(std_province_id, std_territory_id);
    }

    int64_t get_province_index(const String& province_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        size_t index = database.provinces.get_index(std_province_id);
        return Conversions::sizet_to_godot_int(index);
    }

    void set_province_bounding_box(const String& province_id, const Rect2i& bounding_box)
    {

        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        Component::BoundingBox bb {bounding_box.position.x, bounding_box.position.y, bounding_box.size.x, bounding_box.size.y};
        database.provinces.set_component<Component::BoundingBox>(std_province_id, bb);

    }

    Rect2i get_province_bounding_box(const String& province_id)
    {
        std::string std_province_id = Conversions::godot_string_to_std(province_id);
        Component::BoundingBox bb = database.provinces.get_component<Component::BoundingBox>(std_province_id);
        Rect2i godot_bb {bb.x, bb.y, bb.width, bb.height};
        return godot_bb;
    }
    
    // Territory Functions
    PackedStringArray get_territory_list()
    {
        std::vector<std::string> entities = database.territories.get_entity_list();
        PackedStringArray result;
        result.resize(entities.size());

        for (size_t i = 0; i < entities.size(); ++i)
        {
            result.set(i, String::utf8(entities[i].c_str()));
        }
        return result;
    }

    Color get_territory_color(const String& id)
    {
        std::string s = Conversions::godot_string_to_std(id);
        Component::Color color = database.territories.get_component<Component::Color>(s);
        Color c(Color::from_rgba8(color.r, color.g, color.b));
        return c;
    }
    
    Vector2 get_territory_center(const String& id)
    {
        std::string std_id = Conversions::godot_string_to_std(id);
        Component::Position territory_center = database.territories.get_component<Component::Position>(std_id);
        Vector2 pc(territory_center.x, territory_center.y);
        return pc;
    }

    void set_territory_center(const String& id, const Vector2& pc)
    {
        std::string std_id = Conversions::godot_string_to_std(id);
        Component::Position pos{pc.x, pc.y};
        database.territories.set_component<Component::Position>(std_id, pos);
    }

    String get_territory_type(const String& territory_id)
    {
        std::string std_territory_id = Conversions::godot_string_to_std(territory_id);
        Component::Type type_component = database.territories.get_component<Component::Type>(std_territory_id);
        std::string type = type_component.type;
        return Conversions::std_string_to_godot(type);
    }

    void set_territory_type(const String& territory_id, const String& type_id)
    {
        std::string std_territory_id = Conversions::godot_string_to_std(territory_id);
        std::string std_type_id = Conversions::godot_string_to_std(type_id);
        database.territories.set_component<Component::Type>(std_territory_id, Component::Type{std_type_id});
    }
    
    PackedStringArray get_territory_owned_province_list(const String& tag)
    {
        std::string std_tag = Conversions::godot_string_to_std(tag);
        Component::OwnedProvinces owned_provinces = database.territories.get_component<Component::OwnedProvinces>(std_tag);
        
        PackedStringArray result;
        std::vector<std::string> province_list = owned_provinces.province_list;
        result.resize(province_list.size());

        for (size_t i = 0; i < province_list.size(); ++i)
        {
            result.set(i, Conversions::std_string_to_godot(province_list[i]));
        }
        return result;
    }
};
