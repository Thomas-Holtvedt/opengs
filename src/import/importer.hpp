#pragma once

#include <fstream>
#include <string>
#include <sstream>
#include <cstdint>
#include <charconv>

#include "external/json.hpp"
#include "definitions/definitions.hpp"

using nlohmann::json;

//https://medium.com/@ryan_forrester_/c-file-handling-with-fstream-a-complete-guide-a4ebcc294bd0
namespace Importer
{
    // Definition Imports

    std::string terrain_definitions(const std::string& path, Database& db)
    {
        std::ifstream file(path);
        json data = json::parse(file);


        for (auto it = data.begin(); it != data.end(); ++it)
        {
            std::string id {it.key()};
            TerrainType tt;

            if (it.value().contains("map_color"))
            {
                std::vector<std::uint8_t> rgb = it.value()["map_color"];
                tt.color = Component::Color {rgb[0],rgb[1],rgb[2],1};
            }

            if (it.value().contains("base_name"))
            {
                tt.base_name = Component::BaseName {it.value()["base_name"]};
            }
            db.terrain_types[id] = tt;
        }
        return "terrain Definitions Imported";
    }

    std::string ideology_definitions(const std::string& path, Database& db)
    {
        std::ifstream file(path);
        json data = json::parse(file);


        for (auto it = data.begin(); it != data.end(); ++it)
        {
            std::string id {it.key()};
            Ideology ideology;

            if (it.value().contains("map_color"))
            {
                std::vector<std::uint8_t> rgb = it.value()["map_color"];
                ideology.color = Component::Color {rgb[0],rgb[1],rgb[2],1};
            }

            if (it.value().contains("base_name"))
            {
                ideology.base_name = Component::BaseName {it.value()["base_name"]};
            }
            db.ideologies[id] = ideology;
        }
        return "Ideology Definitions Imported";
    }

    std::string country_definitions(const std::string& path, Countries& country_table)
    {
        std::fstream file(path);
        std::string line;

        if (file.is_open())
        {
            while (std::getline(file, line)) 
            {
                country_table.add_record(line);
            }
            file.close();
        } else 
        {
            return "Error opening file for reading!";
        }
        return "Country Definitions Imported";
    }

    std::string province_definitions(const std::string& path, Provinces& province_table)
    {
        std::fstream file(path);
        std::string line;

        if (file.is_open())
        {
            while (std::getline(file, line)) 
            {
                std::vector<std::string> row;
                std::stringstream ss(line);
                std::string cell;
            
                while (std::getline(ss, cell, ';'))
                {
                    // Remove leading and trailing whitespace
                    cell.erase(0, cell.find_first_not_of(" \t"));
                    cell.erase(cell.find_last_not_of(" \t") + 1);
                    row.push_back(cell);
                }
                province_table.add_record
                    (Entity {row[0]}
                    ,Component::Type {row[1]}
                    ,Component::Color 
                        {static_cast<uint8_t>(std::stoi(row[2]))
                        ,static_cast<uint8_t>(std::stoi(row[3]))
                        ,static_cast<uint8_t>(std::stoi(row[4]))
                        ,255}
                    ,Component::Position
                        {static_cast<int>(std::stoi(row[5]))
                        ,static_cast<int>(std::stoi(row[6]))}
                    ,Component::Terrain {row[7]}
                    );
                province_table.add_color_map_record
                    (Conversions::color_to_int(Component::Color 
                        {static_cast<uint8_t>(std::stoi(row[2]))
                        ,static_cast<uint8_t>(std::stoi(row[3]))
                        ,static_cast<uint8_t>(std::stoi(row[4]))
                        ,255})
                    ,row[0]);
            }
            file.close();
        } else 
        {
            return "Error opening file for reading!";
        }
        return "Province Definitions Imported";
    }

    std::string territory_definitions(const std::string& path, Territories& territory_table)
    {
        std::fstream file(path);
        std::string line;

        if (file.is_open())
        {
            while (std::getline(file, line)) 
            {
                std::vector<std::string> row;
                std::stringstream ss(line);
                std::string cell;
            
                while (std::getline(ss, cell, ';'))
                {
                    // Remove leading and trailing whitespace
                    cell.erase(0, cell.find_first_not_of(" \t"));
                    cell.erase(cell.find_last_not_of(" \t") + 1);
                    row.push_back(cell);
                }
                territory_table.add_record
                    (Entity {row[0]}
                    ,Component::Type {row[1]}
                    ,Component::Color 
                        {static_cast<uint8_t>(std::stoi(row[2]))
                        ,static_cast<uint8_t>(std::stoi(row[3]))
                        ,static_cast<uint8_t>(std::stoi(row[4]))
                        ,255}
                    ,Component::Position
                        {static_cast<int>(std::stoi(row[5]))
                        ,static_cast<int>(std::stoi(row[6]))}
                    );
            }
            file.close();
        } else 
        {
            return "Error opening file for reading!";
        }
        return "territory Definitions Imported";
    }

    // History Imports
    std::string country_history(const std::string& folder_path, Countries& country_table)
    {
        for (std::string tag : country_table.get_entity_list())
        {
            std::string file_path = folder_path + tag + ".json";
            std::ifstream file(file_path);
            json data = json::parse(file);

            if (data.contains("map_color"))
            {
                std::vector<std::uint8_t> rgb = data["map_color"];
                country_table.set_component(tag, Component::Color {rgb[0],rgb[1],rgb[2],1});
            }

            if (data.contains("base_name"))
            {
                country_table.set_component(tag, Component::BaseName {data["base_name"]});
            }

            if (data.contains("capital"))
            {
                country_table.set_component(tag, Component::Capital {data["capital"]});
            }

            if (data.contains("ideology"))
            {
                country_table.set_component(tag, Component::Ideology {data["ideology"]});
            }
        }
        return "Country History Imported";
    }

    std::string province_history(const std::string& path, Database& database)
    {

        Provinces& province_table = database.provinces;
        std::ifstream file(path);
        json data = json::parse(file);


        for (auto it = data.begin(); it != data.end(); ++it)
        {
            std::string id {it.key()};

            if (it.value().contains("province_owner"))
            {
                database.set_province_owner(id, it.value()["province_owner"]);
            }

            if (it.value().contains("province_controller"))
            {
                database.set_province_controller(id, it.value()["province_controller"]);
            }
        }
        return "Province History Imported";
    }

    std::string territory_history(const std::string& path, Database& database)
    {

        std::ifstream file(path);
        json data = json::parse(file);


        for (auto it = data.begin(); it != data.end(); ++it)
        {
            std::string territory_id {it.key()};

            if (it.value().contains("provinces"))
            {
                std::vector<std::string> province_id_list = it.value()["provinces"];
                for (std::string province_id : province_id_list)
                {
                    database.set_province_territory(province_id, territory_id);
                }
            }
        }
        return "Territory History Imported";
    }
}
