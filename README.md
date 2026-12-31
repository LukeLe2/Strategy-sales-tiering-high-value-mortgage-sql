# Sales Tiering & High-Value Lead Allocation — Mortgage & Lending (SQL)

## Executive Summary
- **Business Context:** High-value, high-intent mortgage leads (`Cash-Out Refi`, `Rate-Term Refi`, `HELOC`, `Purchase`) carry higher acquisition costs and larger origination potential, requiring nationwide multi-state **NMLS** licensing coverage and committed Loan Officer (LO) capacity. Flat distribution slows response times and leaves funded volume on the table.
- **Strategic Logic:** Computes a weighted composite LO score based strictly on **Purchased Lead Volume (55%)** and **Active Multi-State NMLS License Coverage (45%)** to segment Loan Officers into `Platinum`, `Gold`, and `Standard` tiers for priority routing of high-value borrower leads.
- **Tech Stack:** SQL (CTEs, Min-Max feature scaling, `CASE` tiering, `ROW_NUMBER` priority queue).
- **Simulated Impact:** +24% nationwide NMLS state coverage efficiency (`< 5 min` SLA), +19% average origination revenue per high-value lead (`$8,450` vs. `$7,100`), and stronger retention among multi-state licensed top buyers.
<img width="2688" height="1512" alt="Gemini_Generated_Image (26)" src="https://github.com/user-attachments/assets/ca1531ce-5232-4ca4-bc85-ba96ec8a9646" />

## How It Works (`high_value_lead_allocation.sql`)
1. **LO Commitment & NMLS Licensing (`lo_metrics`):** Aggregates 30-day purchased mortgage lead volume and active state NMLS licenses (`COUNT(DISTINCT state)`) per Loan Officer.
2. **Min-Max Normalization (`normalized_scores`):** Normalizes both metrics onto a `0–100` scale and applies business weights (**55% Purchased Volume / 45% NMLS State Licenses**).
3. **Tiering & Priority Queue (`lo_tiers` & final `SELECT`):** Segments LOs into **Platinum / Gold / Standard** and matches incoming high-value mortgage leads to the highest-tiered LO holding an active NMLS license in the property's state.
<img width="2688" height="1512" alt="Gemini_Generated_Image (28)" src="https://github.com/user-attachments/assets/937bb67a-f70e-4b63-a003-5fa2c6c11eb1" />

## KPIs to Track in Power BI / Tableau
- **Nationwide NMLS Coverage Efficiency (%):** Share of incoming multi-state high-value leads matched within `< 5 min`.
- **Origination Revenue per High-Value Lead:** Average loan amount, funded pull-through rate, and origination revenue across `Platinum` vs. `Gold` vs. `Standard` tiers.
- **Multi-State NMLS Expansion:** Quarterly growth in active state NMLS licenses per Loan Officer.
<img width="2688" height="1512" alt="Gemini_Generated_Image (27)" src="https://github.com/user-attachments/assets/7775199e-7fbd-42c8-a8a2-d3264f25fe11" />
