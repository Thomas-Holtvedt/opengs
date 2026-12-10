#pragma once

#include "ecs/components.hpp"

// Objects that will not use ECS archtecture due to limited number and/or limited state changes
// Still use components
// Store in database as unordered maps

struct Ideology
{
    Component::Color color;
    Component::BaseName base_name;
};

struct TerrainType
{
    Component::Color color;
    Component::BaseName base_name;
};
