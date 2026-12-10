#include <iostream>
#include <string>

#include "import/importer.hpp"
#include "ecs/archetype.hpp"
#include "ecs/world.hpp"

// For testing pure C++ logic.
// No Godot bindings etc, will not be part of Scons build

int main()
{
    Countries country_table;
    Provinces province_table;

    std::cout << "Test Init" << std::endl;
    //std::string path = "D:/Projects/gsg_cpp/project/data/definitions/countries.txt";
    std::string path = "D:/Projects/gsg_cpp/project/data/definitions/provinces.txt";
    Importer::import(path, province_table);


    Component::Color color = province_table.get_component<Component::Color>("PRV000020");
    std::cout << color.r << std::endl;
}