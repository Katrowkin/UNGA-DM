# UNGA-DM-sql
United Nations General Assembly Decision-Making dataset (PostgreSQL)

A personal data analytics project exploring United Nations General Assembly voting records (`All_Votes_RS-077`) using Microsoft Excel, PostgreSQL and Power BI.

# Repository Structure
The project is divided into 5 parts:
- 01.voting_activity_analysis — analysis of yearly voting volume, vote breakdowns by country (`in favor`, `against`, `abstaining`, `not voting`), recorded vote requests, yearly meeting/vote dynamics, and post-2014/2022 voting activity shifts.
- 02.votes_amendment — focus on amended votes and their share across countries, years, decision topics, and mapped world regions.
- 03.meetings_analysis — analysis of all meetings and sessions, covering yearly and average meeting counts, peak months/years, session durations, locations, and vote/meeting counts per meeting and session.
- 04.cohesion_and_similarity_overall — overall breakdown of disagreements by `decision_topic` and comparison of voting distribution and consensus levels between `"important"` and other decisions.
- 05.cohesion_and_similarity_detailed — detailed pairwise and bloc comparisons, including vote agreement between two countries (e.g., Ukraine and Germany), alignment with EU consensus (e.g., EU and Ukraine), year-over-year volatility of similarity to Ukraine by topic, and chronological cohesion metrics (`majority_share` and `rice_index`) for blocs like EU, NATO, and BRICS.

# Key Insights
The analysis revealed that activity peaks at the end of the year (November–December), with overall diplomatic intensity and session volume hitting historical highs around the late 1970s and early 1980s. A key insight is that consensus drops significantly on "important" resolutions (to 72%), as countries tend to avoid direct confrontation by abstaining (17.3%) rather than voting against. Geopolitically, the project confirmed Ukraine's near-total voting alignment with the EU (95.93%), while showing that the internal cohesion of Western blocs (NATO and the EU) surged to near-maximum levels after 2014 and 2022 (Rice index of 0.96–1.00), surpassing BRICS. Finally, the data highlighted high volatility among several African and Oceanian nations (such as Angola, Mozambique, and Samoa), which not only amend their submitted votes most frequently, but also show the widest year-to-year swings in alignment with Ukraine.

# Tech Stack

Microsoft Excel.
Techniques: Date extraction functions (YEAR, MONTH), Text-to-Columns / Delimiter parsing, Conditional formulas (COUNTIFS, SUMIFS), Lookup functions (XLOOKUP, INDEX/MATCH), PivotTables, Data validation & balance checks.

PostgreSQL.
Techniques: Aggregate functions, Window functions (OVER, RANK, NTILE, LAG), CTEs (Common Table Expressions), Conditional Filtering (FILTER (WHERE ...), CASE WHEN), Date/Type casting (TO_DATE, MAKE_DATE, COALESCE, NULLIF), Self-Joins.

Power BI.
Techniques: Data modeling & SQL query integration, KPI cards, Time-series line & column charts, Clustered bar charts, Pie charts, Matrix / Pivot tables, Interactive slicers, Multi-page report navigation.
