#pragma once

#include "ecs/datatable.hpp"
#include "ecs/components.hpp"
#include "definitions/definitions.hpp"

// GLOBAL That both bridges can reach
// Will hold all the data-tables aka archetypes in typical ECS
// Database is known as world in typical ECS


// Define the components the table should have, entityID is implicit
using TerrainTypes = std::unordered_map<std::string, TerrainType>;
using Ideologies =  std::unordered_map<std::string, Ideology>;

using Countries = Datatable
    <Component::Color
    ,Component::OwnedProvinces
    ,Component::ControlledProvinces
    ,Component::BaseName
    ,Component::Capital
    ,Component::Ideology
    >;

using Provinces = Datatable
    <Component::Type
    ,Component::Color
    ,Component::Position
    ,Component::Terrain
    ,Component::Owner
    ,Component::Controller
    ,Component::Territory
    ,Component::BoundingBox
    >;

using Territories = Datatable
    <Component::Type
    ,Component::Color
    ,Component::Position
    ,Component::OwnedProvinces
    >;

struct Database
{
    TerrainTypes terrain_types;
    Ideologies ideologies;
    Countries  countries;
    Provinces  provinces;
    Territories territories;


    // Cross table methods, used both from bridge and importer
    // Consider having a database manager if this gets out of control
    void set_province_owner(std::string province_id, std::string owner_tag)
    {
        Component::Owner old_owner_tag = provinces.get_component<Component::Owner>(province_id);

        // Erase from old owner
        Component::OwnedProvinces& owned_provinces_old = countries.get_component<Component::OwnedProvinces>(old_owner_tag.owner);
        std::vector<std::string>& province_list_old = owned_provinces_old.province_list;
        std::erase(province_list_old, province_id);

        // Add to new Owner
        Component::OwnedProvinces& owned_provinces = countries.get_component<Component::OwnedProvinces>(owner_tag);
        std::vector<std::string>& province_list = owned_provinces.province_list;
        province_list.push_back(province_id);

        // Overwrite owner in Province
        provinces.set_component(province_id, Component::Owner {owner_tag});
    }

    void set_province_controller(std::string province_id, std::string controller_tag)
    {
        Component::Controller old_controller_tag = provinces.get_component<Component::Controller>(province_id);

        // Erase from old controller
        Component::ControlledProvinces& controlled_provinces_old = countries.get_component<Component::ControlledProvinces>(old_controller_tag.controller);
        std::vector<std::string>& province_list_old = controlled_provinces_old.province_list;
        std::erase(province_list_old, province_id);

        // Add to new controller
        Component::ControlledProvinces& controlled_provinces = countries.get_component<Component::ControlledProvinces>(controller_tag);
        std::vector<std::string>& province_list = controlled_provinces.province_list;
        province_list.push_back(province_id);

        // Overwrite controller in Province
        provinces.set_component(province_id, Component::Controller {controller_tag});
    }

    void set_province_territory(std::string province_id, std::string territory_id)
    {
        Component::Territory old_territory = provinces.get_component<Component::Territory>(province_id);


        // Erase from old territory
        Component::OwnedProvinces& owned_provinces_old = territories.get_component<Component::OwnedProvinces>(old_territory.id);
        std::vector<std::string>& province_list_old = owned_provinces_old.province_list;
        std::erase(province_list_old, province_id);

        // Add to new territory 
        Component::OwnedProvinces& owned_provinces = territories.get_component<Component::OwnedProvinces>(territory_id);
        std::vector<std::string>& province_list = owned_provinces.province_list;
        province_list.push_back(province_id);

        // Overwrite owner in Province
        provinces.set_component(province_id, Component::Territory {territory_id});
    }
};


Database& get_database()
{
    static Database database;
    return database;
};
