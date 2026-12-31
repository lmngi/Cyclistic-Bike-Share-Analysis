# Power BI model and measures

The report uses the Trips table and a daily calendar named DimDate. A single-direction relationship links DimDate[Date] to Trips[ride_date] with one date per day on the calendar side. The formulas below document the core calculations. Enter each definition separately if rebuilding the model.

```dax
Rides = COUNTROWS(Trips)

Casual Rides = CALCULATE([Rides], Trips[segment] = "casual")

Member Rides = CALCULATE([Rides], Trips[segment] = "member")

Casual Share = DIVIDE([Casual Rides], [Rides])

Ride Share =
DIVIDE(
    [Rides],
    CALCULATE(
        [Rides],
        REMOVEFILTERS(Trips[segment]),
        REMOVEFILTERS(Trips[Customer Type])
    ),
    0
)

Avg Daily Rides = DIVIDE([Rides], COUNTROWS(DimDate))

Mean Minutes = AVERAGE(Trips[minutes])

Median Minutes = MEDIAN(Trips[minutes])

Casual Start Rides =
CALCULATE([Casual Rides], KEEPFILTERS(LEN(TRIM(Trips[origin])) > 0))

Casual End Rides =
CALCULATE([Casual Rides], KEEPFILTERS(LEN(TRIM(Trips[destination])) > 0))
```

The Customer Type display column maps casual and member to Casual and Member. Ride Share clears both the original and display category filters while preserving the selected dates. Use Casual Share on the overall KPI card. Format both shares as percentages with two decimal places.
