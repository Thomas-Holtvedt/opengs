// Node used to send/recive dates
// day, month year ticks, signals?
#pragma once

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/variant/dictionary.hpp>

#include "ecs/database.hpp"
#include "simulation/time_simulation.hpp"
#include "utilities/date_time.hpp"

class SimulationBridge : public Node
{
    GDCLASS(SimulationBridge, Node)


    private:
    Database& database = get_database();
    TimeSimulation time_sim;


    protected:
    static void _bind_methods()
    { 
        ClassDB::bind_method(D_METHOD("set_date"), &SimulationBridge::set_date);
        ClassDB::bind_method(D_METHOD("get_date"), &SimulationBridge::get_date);
        ClassDB::bind_method(D_METHOD("advance_hour"), &SimulationBridge::advance_hour);
        ClassDB::bind_method(D_METHOD("advance_day"), &SimulationBridge::advance_day);
    }

    public:  

    void set_date(int year, int month, int day, int hour)
    {
        DateTime dt{hour, day, month, year};
        time_sim.set_date(dt);
    }


    Dictionary get_date() const
    {
        const DateTime date = time_sim.get_date();

        Dictionary result;
        result["year"]  = date.year;
        result["month"] = date.month;
        result["day"]   = date.day;
        result["hour"]  = date.hour;
        return result;
    }

    void advance_hour()
    {
        time_sim.advance_hour();
    }

    void advance_day()
    {
        time_sim.advance_day();
    }
};
    
