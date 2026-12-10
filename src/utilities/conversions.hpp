#pragma once

#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/classes/project_settings.hpp>
#include <string>

namespace Conversions
{
    std::string godot_string_to_std(const String& godot_string)
    {
        std::string std_string = godot_string.utf8().get_data();
        return std_string;
    }

    std::string godot_path_to_global(const String& godot_path)
    {
        String real_path = ProjectSettings::get_singleton()->globalize_path(godot_path);
        std::string s = godot_string_to_std(real_path);
        return s;
    }


    String std_string_to_godot(const std::string& std_string)
    {
        return String::utf8(std_string.c_str());
    }


    int64_t sizet_to_godot_int(const size_t value)
    {
        return static_cast<int64_t>(value);
    }
    
    uint32_t color_to_int(const Component::Color& c)
    {
        return (c.r << 16) | (c.g << 8) | c.b;
    }
}
