#pragma once

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/classes/project_settings.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include "ecs/database.hpp"
#include "import/importer.hpp"
#include "utilities/conversions.hpp"

class DataImportBridge : public Node
{
    GDCLASS(DataImportBridge, Node)
    
    private:
    Database& database = get_database();


    protected:
    static void _bind_methods()
    {
        // Definition Imports
        ClassDB::bind_method(D_METHOD("import_terrain_definitions"), &DataImportBridge::import_terrain_definitions);
        ClassDB::bind_method(D_METHOD("import_ideology_definitions"), &DataImportBridge::import_ideology_definitions);
        ClassDB::bind_method(D_METHOD("import_country_definitions"), &DataImportBridge::import_country_definitions);
        ClassDB::bind_method(D_METHOD("import_province_definitions"), &DataImportBridge::import_province_definitions);
        ClassDB::bind_method(D_METHOD("import_territory_definitions"), &DataImportBridge::import_territory_definitions);

        // History Imports
        ClassDB::bind_method(D_METHOD("import_country_history"), &DataImportBridge::import_country_history);
        ClassDB::bind_method(D_METHOD("import_province_history"), &DataImportBridge::import_province_history);
        ClassDB::bind_method(D_METHOD("import_territory_history"), &DataImportBridge::import_territory_history);
    }

    public:
    // Definition Imports
    void import_terrain_definitions(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::terrain_definitions(path, database);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));
    }

    void import_ideology_definitions(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::ideology_definitions(path, database);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));
    }
    
    void import_country_definitions(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::country_definitions(path, database.countries);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));
    }

    void import_province_definitions(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::province_definitions(path, database.provinces);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));
    }

    void import_territory_definitions(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::territory_definitions(path, database.territories);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));
    }
    
    // History Imports
    void import_country_history(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::country_history(path, database.countries);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));

    }

    void import_province_history(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::province_history(path, database);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));
    }

    void import_territory_history(const String& godot_path)
    {
        std::string path = Conversions::godot_path_to_global(godot_path);
        std::string status = Importer::territory_history(path, database);
        UtilityFunctions::print(Conversions::std_string_to_godot(status));
    }
};
