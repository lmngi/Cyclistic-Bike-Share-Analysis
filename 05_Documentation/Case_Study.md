# Cyclistic | When should a bike-share service offer annual membership?

**Chicago, Illinois · December 1, 2025 to November 30, 2026**

[Project home](../README.md) · [Two-page summary](Cyclistic_Case_Study.pdf) · [Dashboard](../03_PowerBI/Cyclistic_Dashboard.pdf) · [Methodology](Methodology.md)

## Executive summary

I recommend a summer weekend experiment that offers casual riders an introductory e-bike credit with annual membership. Two observations led me to this proposal. Casual rides per day increased **50.78% on weekends**, while member rides per day fell **22.17%**. E-bikes also accounted for **75.89% of casual trips**.

The analysis identifies when a campaign could reach a large volume of casual trips. To learn whether a credit persuades people to join, Cyclistic would need to run a controlled test and track new memberships.

## 1. Ask | What decision does marketing need to make?

Cyclistic wants to encourage casual riders to purchase annual memberships. I compared trips by customer type to answer three questions.

- When does casual activity differ most from member activity?
- Which stations are candidates for a local promotion?
- Which benefit is worth testing, and how should the team measure its effect?

## 2. Prepare | Define the population

I used twelve monthly [Divvy trip files](https://divvybikes.com/system-data) for the Cyclistic case study. Each row describes a ride, including its start and end times, customer type, bicycle type and available station information. A rider can take many trips, so trip share measures activity rather than the share of people who are members.

## 3. Process | Build a consistent trip table

I loaded **6,386,317 rows** into SQL Server. I checked repeated IDs for conflicts, removed extra copies, assigned dates from trip start times and retained rides lasting at least one minute and less than 24 hours. The final table contained **6,221,946 unique trips** across 365 days.

I kept trips with missing station names for time, bike and duration analysis. For each station ranking, I required only the relevant endpoint. This preserved trips with a known origin even when the destination was missing. The [cleaning log](Methodology.md#cleaning-log) accounts for all 164,371 excluded records.

## 4. Analyze | How did trip patterns differ?

| Measure | Casual | Member |
| --- | ---: | ---: |
| Rides | 2,191,377 | 4,030,569 |
| Share of all rides | 35.22% | 64.78% |
| Mean trip duration | 17.87 min | 12.05 min |
| Median trip duration | 11.01 min | 8.65 min |
| Rides per weekday | 5,244.95 | 11,787.33 |
| Rides per weekend day | 7,908.13 | 9,173.80 |
| Weekend change from the weekday average | +50.78% | −22.17% |
| E-bike share within each group | 75.89% | 69.73% |

**Duration.** Casual trips lasted 5.82 minutes longer on average. The difference narrowed to 2.36 minutes at the median. Using both measures shows that the typical casual trip was also longer, although the mean gives a larger impression of the gap.

### When | Weekend afternoons stand out

The year contained 261 weekdays and 104 weekend days. Comparing rides per day put these periods on equal terms. Saturday had the highest daily casual average at 8,935.92 rides. Members showed weekday peaks near 8 AM and 5 PM. On weekends, both groups peaked around 3 PM. The records do not identify the purpose of a trip.

![Daily and hourly ride patterns by customer type in Power BI](../04_Images/02_Riding_Behavior.png)

June through August accounted for **978,282 casual rides**, or 44.64% of annual casual trips. I compared all 21 four-hour windows that fit within a day on summer weekends. Of 374,003 casual starts across the system, 120,748 fell between noon and 4 PM (32.29%). The 1–5 PM window had 120,362 (32.18%).

Only **386 trips** separated the two overlapping windows. That result supports an afternoon campaign and gives the team flexibility over the exact start time.

### Where | Two stations led both rankings

| Station | Casual departures | Casual arrivals |
| --- | ---: | ---: |
| Navy Pier | 49,683 | 50,544 |
| DuSable Lake Shore Dr & Monroe St | 28,045 | 25,416 |

These rankings cover the full year. Among casual rides, 79.78% had a recorded origin and 76.97% had a recorded destination. I would confirm traffic at each station during the selected summer weekend hours before buying promotional space.

### What | Test an e-bike benefit

E-bikes accounted for 75.89% of casual rides and 69.73% of member rides, a **6.16 percentage point** difference. Availability and pricing may influence which bikes people use. The observed mix makes an e-bike credit worth testing, but it cannot establish willingness to buy an annual membership.

![Power BI comparison of station traffic, bike mix and trip duration](../04_Images/03_Station_Bike_Analysis.png)

## 5. Share | A dashboard for the marketing team

I built a [four-page Power BI report](../03_PowerBI/Cyclistic_Dashboard.pdf). The [overview](../04_Images/01_Overview.png) puts volume and duration side by side. The next two pages compare timing, station traffic and bike use. The [final page](../04_Images/04_Marketing_Recommendations.png) connects those findings to campaigns and measurement. I reconciled trip counts, shares and duration statistics against SQL results.

## 6. Act | Proposed membership experiment

**Hypothesis.** Including an introductory e-bike credit in a standard annual membership offer increases sign-ups among eligible casual riders.

1. **Recruit.** For a proposed four-week pilot, invite eligible casual riders during summer weekend afternoons. Use a separate QR code at each participating station to track the source of visits.
2. **Randomize.** After identifying eligible participants, assign each person once to the standard offer or the same offer with a credit. Keep timing and messaging consistent across groups. Record assignment even if a participant never redeems the offer.
3. **Measure.** For each group, divide unique new annual members within 30 days of assignment by all eligible people assigned to that group. Subtract the control rate from the credit rate and report the difference in percentage points with a confidence interval.
4. **Decide.** Before launch, agree on the minimum worthwhile improvement, required sample size and maximum cost per additional member. Expand only if the results support a meaningful improvement at an acceptable cost. Extend enrollment if four weeks cannot deliver the required sample.

This comparison estimates the effect of the credit among enrolled participants. A separate comparison would be needed to estimate the effect of the QR campaign itself. Rider-level assignment, membership purchases and campaign costs are unavailable in the trip history. **No campaign results are claimed.**

[View the SQL workflow](../02_SQL/README.md) · [Explore the Power BI model](../04_Images/05_Data_Model.png) · [Review the DAX measures](../03_PowerBI/DAX_Measures.md)
