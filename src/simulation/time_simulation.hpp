#pragma once

#include "utilities/date_time.hpp"


class TimeSimulation
{
    private:
    DateTime m_dt;
    int m_days_month[12] = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };

    public:

    void advance_hour()
    {
        m_dt.hour += 1;
        if (m_dt.hour >= 24)
        {
            m_dt.hour = 0;
            advance_day();
        }
    }

    void advance_day()
    {
        m_dt.day += 1;
        if (m_dt.day > m_days_month[m_dt.month -1])
        {
            m_dt.day = 1;
            advance_month();
        }
    }

    void advance_month()
    {
        m_dt.month += 1;
        if (m_dt.month > 12)
        {
            m_dt.month = 1;
            advance_year();
        }

    }

    void advance_year()
    {
        m_dt.year += 1;
    }

    DateTime get_date() const
    {
        return m_dt;
    }

    void set_date(const DateTime& dt)
    {
        m_dt = dt;
    }
};
