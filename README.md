# Cyclistic bike-share analysis

**Chicago, Illinois · December 2025 to November 2026 · SQL Server · Power BI**

[Read the case study](05_Documentation/Case_Study.md)  ·  [Two-page brief (PDF)](05_Documentation/Cyclistic_Case_Study.pdf)  ·  [Power BI dashboard (PDF)](03_PowerBI/Cyclistic_Dashboard.pdf)

## When should Cyclistic offer annual membership?

I recommend testing an introductory e-bike credit on summer weekend afternoons. I analyzed **6,221,946 rides**. Compared with weekdays, weekend days averaged **50.78% more casual trips** and **22.17% fewer member trips**. This makes weekends a promising time to reach casual riders.

![Power BI overview of trip volume, monthly trends and duration by customer type](04_Images/01_Overview.png)

## Three decisions for the marketing team

| Decision | Evidence | Proposed action |
| --- | --- | --- |
| When | From noon to 4 PM, the system recorded 120,748 casual starts on summer weekends, or 32.29% of that segment’s summer weekend trips. | Schedule a pilot in the early afternoon. The next four-hour window was nearly as busy. |
| Where | Navy Pier led recorded casual departures (49,683) and arrivals (50,544) over the full year. | Check traffic during the pilot hours before placing station-specific QR codes. |
| What | E-bikes accounted for 75.89% of casual trips and 69.73% of member trips. | Compare a membership offer with an e-bike credit against the same offer without the credit. |

**What would count as success?** A higher share of eligible casual riders purchasing annual memberships in the credit group at an acceptable cost per additional member. The available records identify trips. Measuring conversion requires a separate experiment with rider-level sign-ups.

## How I built the analysis

I imported twelve monthly files into SQL Server, checked duplicate IDs, standardized timestamps and calculated trip duration. I used SQL window functions to compare medians, rank stations and find busy four-hour periods. In Power BI, I connected a daily calendar to the trips table and built four report pages.

| Explore | Files |
| --- | --- |
| Method and sources | [Methodology](05_Documentation/Methodology.md) · [Data dictionary](01_Data/Data_Dictionary.md) · [Divvy system data](https://divvybikes.com/system-data) |
| SQL Server | [Run order and eight scripts](02_SQL/README.md) |
| Power BI | [Model diagram](04_Images/05_Data_Model.png) · [DAX measures](03_PowerBI/DAX_Measures.md) |
| Dashboard pages | [Overview](04_Images/01_Overview.png) · [Riding behavior](04_Images/02_Riding_Behavior.png) · [Stations and bikes](04_Images/03_Station_Bike_Analysis.png) · [Recommendations](04_Images/04_Marketing_Recommendations.png) |

This independent portfolio project uses Divvy trip records for the Cyclistic case study. The campaign is a proposal. All figures describe the project’s 12-month data snapshot.
