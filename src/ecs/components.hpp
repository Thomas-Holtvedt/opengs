#pragma once

#include <string>
#include <cstdint>
#include <vector>

//enum class ProvinceType : std::uint8_t { LAND, LAKE, OCEAN };
//enum class Ideologies : std::uint8_t {DEMOCRACY, COMMUNISM};
//enum class ProvinceTerrain : std::uint8_t { }

namespace Component
// Would be preferable with dynamic components
// Make Components fuller and better descriptive properties
{
    struct Color
    {
        std::uint8_t r {0};
        std::uint8_t g {0};
        std::uint8_t b {0};
        std::uint8_t a {255};
    };

    struct BaseName
    {
        std::string base_name {"Default Name"};
    };

    struct Position
    {
        int x {0};
        int y {0};
    };

    struct Type
    {
        std::string type {"LAND"};
        //ProvinceType type = ProvinceType::LAND;
    };

    struct Terrain
    {
        std::string terrain {"Default Terrain"};
    };

    struct OwnedProvinces
    {
        std::vector<std::string> province_list;
    };

    struct ControlledProvinces
    {
        std::vector<std::string> province_list;
    };

    struct Capital
    {
        std::string capital {"Default Capital"};
    };

    struct Ideology
    {
        std::string ideology {"DEMOCRACY"};
    };

    struct Owner
    {
        std::string owner {};
    };
    
    struct Controller
    {
        std::string controller {};
    };

    struct Territory
    {
        std::string id {};
    };

    struct BoundingBox
    {
        int x {};
        int y {};
        int width {};
        int height {};
    };
};
