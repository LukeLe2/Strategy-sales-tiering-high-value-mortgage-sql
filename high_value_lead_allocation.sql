-- ============================================================================
-- SALES TIERING & HIGH-VALUE LEAD ALLOCATION ENGINE — US MORTGAGE (SQL)
-- Objective: Score Loan Officers strictly on Purchased Lead Volume (55%) and
--            Active Multi-State NMLS Licenses (45%) to prioritize High-Value
--            mortgage lead distribution nationwide.
-- ============================================================================

WITH lo_metrics AS (
    -- Aggregate 30-day purchased mortgage lead volume and active state NMLS footprint
    SELECT
        lo.lo_id,
        lo.lo_name,
        lo.nmls_id,
        COUNT(DISTINCT lic.state) AS active_nmls_states,
        COALESCE(SUM(p.leads_purchased_30d), 0) AS leads_purchased_30d
    FROM loan_officers lo
    LEFT JOIN lo_nmls_licenses lic
        ON lic.lo_id = lo.lo_id
       AND lic.nmls_status = 'ACTIVE'
    LEFT JOIN lo_lead_purchases_30d p
        ON p.lo_id = lo.lo_id
    WHERE lo.is_active = 1
    GROUP BY lo.lo_id, lo.lo_name, lo.nmls_id
),

bounds AS (
    -- Min/Max bounds for 0-100 feature scaling
    SELECT
        MIN(leads_purchased_30d) AS min_vol,
        MAX(leads_purchased_30d) AS max_vol,
        MIN(active_nmls_states) AS min_lic,
        MAX(active_nmls_states) AS max_lic
    FROM lo_metrics
),

normalized_scores AS (
    -- Normalize metrics (0 to 100) and compute weighted score (55% Volume / 45% NMLS Licenses)
    SELECT
        m.lo_id,
        m.lo_name,
        m.nmls_id,
        m.leads_purchased_30d,
        m.active_nmls_states,
        ROUND(
            55.0 * (m.leads_purchased_30d - b.min_vol) / NULLIF(b.max_vol - b.min_vol, 0) +
            45.0 * (m.active_nmls_states - b.min_lic) / NULLIF(b.max_lic - b.min_lic, 0),
            2
        ) AS composite_score
    FROM lo_metrics m
    CROSS JOIN bounds b
),

lo_tiers AS (
    -- Segment Loan Officers into Platinum, Gold, and Standard tiers
    SELECT
        lo_id,
        lo_name,
        nmls_id,
        leads_purchased_30d,
        active_nmls_states,
        composite_score,
        CASE
            WHEN composite_score >= 75 AND active_nmls_states >= 8 THEN 'Platinum'
            WHEN composite_score >= 50 AND active_nmls_states >= 4 THEN 'Gold'
            ELSE 'Standard'
        END AS lo_tier
    FROM normalized_scores
),

high_value_mortgage_queue AS (
    -- Match incoming High-Value Mortgage Leads with NMLS-licensed Platinum/Gold LOs first
    SELECT
        h.lead_id,
        h.state,
        h.loan_type, -- e.g. 'Cash-Out Refi', 'Rate-Term Refi', 'HELOC', 'Purchase (Conv)'
        h.loan_amount,
        h.est_origination_rev,
        t.lo_id AS assigned_lo_id,
        t.lo_name,
        t.nmls_id,
        t.lo_tier,
        t.leads_purchased_30d,
        t.active_nmls_states,
        t.composite_score,
        ROW_NUMBER() OVER (
            PARTITION BY h.lead_id
            ORDER BY
                CASE t.lo_tier
                    WHEN 'Platinum' THEN 1
                    WHEN 'Gold' THEN 2
                    ELSE 3
                END ASC,
                t.composite_score DESC
        ) AS priority_rank
    FROM incoming_high_value_leads h
    JOIN lo_nmls_licenses lic
        ON lic.state = h.state
       AND lic.nmls_status = 'ACTIVE'
    JOIN lo_tiers t
        ON t.lo_id = lic.lo_id
)

SELECT
    lead_id,
    state,
    loan_type,
    loan_amount,
    est_origination_rev,
    assigned_lo_id,
    lo_name,
    nmls_id,
    lo_tier,
    leads_purchased_30d,
    active_nmls_states,
    composite_score
FROM high_value_mortgage_queue
WHERE priority_rank = 1
ORDER BY est_origination_rev DESC;
