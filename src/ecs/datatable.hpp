#pragma once

#include <vector>
#include <unordered_map>

#include "ecs/entity.hpp"
#include "ecs/components.hpp"


// Generic Datatable/ "Archetype"
// Used to create specific datatables inside the database, Entity ID + any combination of components

template<typename... Components>
class Datatable
{
private:
    std::vector<Entity> entities;
    std::tuple<std::vector<Components>...> columns;

    // Helper Dictionary
    std::unordered_map<Entity, size_t> id_to_index;

    std::unordered_map<std::uint32_t, Entity> color_to_id;//test



public:


    //  Add a record. Will set default component values if not provided.
    template <typename... Provided>
    void add_record(Entity id, Provided&&... provided)
    {
        id_to_index[id] = entities.size();
        entities.push_back(id);

        (get_column<Components>().emplace_back(), ...);                     
        ((get_column<std::decay_t<Provided>>().back() = std::forward<Provided>(provided)), ...);
    }

    // Get the column of a specific component
    // Returns a reference to the whole vector/column
    template<typename Component>
    std::vector<Component>& get_column()
    {
        return std::get<std::vector<Component>>(columns);
    }


    const std::vector<Entity>& get_entity_list() const
    {
        return entities;
    }

    // Returns a single component value by first getting the right array and then do the index of id
    template<typename Component>
    Component& get_component(Entity id)
    {
        return get_column<Component>()[id_to_index[id]];
    }

    // Sets a single component value
    template<typename Component>
    void set_component(const Entity& id, const Component& component)
    {
        get_column<Component>()[id_to_index[id]] = component;
    }

    // Get the index number of an Entity
    size_t get_index(const Entity& id)
    {
        return id_to_index[id];
    }
    
    Entity get_id(std::uint32_t color)
    {
        return color_to_id[color];
    }

    void add_color_map_record(const std::uint32_t color, const std::string& id)
    {
        color_to_id[color] = id;
    }
};
