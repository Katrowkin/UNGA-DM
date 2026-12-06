--- The proportion of coincidences of votes between two countries among decisions where both voted (Example: Ukraine - Germany)
SELECT 
    COUNT(*) FILTER (WHERE a.amended_vote = 'in favor' AND u.amended_vote = 'in favor') AS in_favor_together,
    COUNT(*) FILTER (WHERE a.amended_vote = 'against' AND u.amended_vote = 'against') AS against_together,
    COUNT(*) FILTER (WHERE a.amended_vote = 'abstaining' AND u.amended_vote = 'abstaining') AS abstaining_together,
    COUNT(*) FILTER (WHERE a.amended_vote = u.amended_vote) AS total_same_votes,
    COUNT(*) AS total_joint_votes,
    ROUND(COUNT(*) FILTER (WHERE a.amended_vote = u.amended_vote) * 100.0 / COUNT(*), 2) AS match_percentage
FROM public.all_votes_rs077 a
JOIN public.all_votes_rs077 u 
  ON a.resolution_id = u.resolution_id
WHERE a.current_seat_name = 'Germany' 
  AND u.current_seat_name = 'Ukraine'
  AND a.amended_vote NOT IN ('absent', 'not voting')
  AND u.amended_vote NOT IN ('absent', 'not voting');

--- The proportion of coincidences of votes between the EU and other country among decisions where both voted (Example: EU - Ukraine)
WITH EU_Consensus_Votes AS (
    SELECT 
        resolution_id,
        MAX(amended_vote) AS eu_vote
    FROM public.all_votes_rs077
    WHERE current_seat_name IN (
        'Austria', 'Belgium', 'Bulgaria', 'Croatia', 'Cyprus', 'Czechia', 
        'Denmark', 'Estonia', 'Finland', 'France', 'Germany', 'Greece', 
        'Hungary', 'Ireland', 'Italy', 'Latvia', 'Lithuania', 'Luxembourg', 
        'Malta', 'Netherlands', 'Poland', 'Portugal', 'Romania', 'Slovakia', 
        'Slovenia', 'Spain', 'Sweden'
    )
    AND amended_vote NOT IN ('absent', 'not voting')
    GROUP BY resolution_id
    HAVING COUNT(DISTINCT amended_vote) = 1
)
SELECT 
    COUNT(*) FILTER (WHERE eu.eu_vote = 'in favor' AND us.amended_vote = 'in favor') AS in_favor_together,
    COUNT(*) FILTER (WHERE eu.eu_vote = 'against' AND us.amended_vote = 'against') AS against_together,
    COUNT(*) FILTER (WHERE eu.eu_vote = 'abstaining' AND us.amended_vote = 'abstaining') AS abstaining_together,
    COUNT(*) FILTER (WHERE eu.eu_vote = us.amended_vote) AS total_same_votes,
    COUNT(*) AS total_joint_votes,
    ROUND(COUNT(*) FILTER (WHERE eu.eu_vote = us.amended_vote) * 100.0 / COUNT(*), 2) AS match_percentage
FROM EU_Consensus_Votes eu
JOIN public.all_votes_rs077 us 
  ON eu.resolution_id = us.resolution_id
WHERE us.current_seat_name = 'Ukraine'
  AND us.amended_vote NOT IN ('absent', 'not voting');

--- Which contry's similarity to Ukraine fluctuates the most over the years?
WITH clean_votes AS (
    SELECT
        decision_id,
        meeting_year,
        decision_topic,
        current_seat_name,
        amended_vote
    FROM public.all_votes_rs077
    WHERE amended_vote IN ('in favor', 'against', 'abstaining')
      AND decision_topic IS NOT NULL
),
ukraine_votes AS (
    SELECT
        decision_id,
        amended_vote AS ua_vote
    FROM clean_votes
    WHERE current_seat_name = 'Ukraine'
),
yearly_similarity AS (
    SELECT
        v.current_seat_name AS country,
        v.decision_topic,
        v.meeting_year,
        COUNT(*) AS shared_decisions,
        AVG(CASE WHEN v.amended_vote = u.ua_vote THEN 1.0 ELSE 0.0 END) AS similarity_rate
    FROM clean_votes v
    JOIN ukraine_votes u
        ON v.decision_id = u.decision_id
    WHERE v.current_seat_name <> 'Ukraine'
    GROUP BY
        v.current_seat_name,
        v.decision_topic,
        v.meeting_year
    HAVING COUNT(*) >= 3
),
volatility_stats AS (
    SELECT
        country,
        decision_topic,
        COUNT(*) AS active_years,
        ROUND(AVG(similarity_rate)::numeric, 2) AS avg_similarity,
        ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY similarity_rate)::numeric, 2) AS median_similarity,
        ROUND(STDDEV_SAMP(similarity_rate)::numeric, 2) AS volatility_stddev,
        ROUND((MAX(similarity_rate) - MIN(similarity_rate))::numeric, 2) AS min_max_spread
    FROM yearly_similarity
    GROUP BY
        country,
        decision_topic
    HAVING COUNT(*) >= 5
)
SELECT
    decision_topic,
    country,
    active_years,
    avg_similarity,
    median_similarity,
    volatility_stddev,
    min_max_spread,
    RANK() OVER (
        PARTITION BY decision_topic
        ORDER BY volatility_stddev DESC
    ) AS volatility_rank,
    NTILE(4) OVER (
        PARTITION BY decision_topic
        ORDER BY volatility_stddev DESC
    ) AS volatility_quartile
FROM volatility_stats
ORDER BY
    decision_topic,
    volatility_rank;

--- Bloc cohesion (Example: EU - NATO - BRICS)
WITH bloc_members AS (
    SELECT 'EU' AS bloc, unnest(ARRAY[
        'Austria', 'Belgium', 'Bulgaria', 'Croatia', 'Cyprus', 'Czechia',
        'Denmark', 'Estonia', 'Finland', 'France', 'Germany', 'Greece',
        'Hungary', 'Ireland', 'Italy', 'Latvia', 'Lithuania', 'Luxembourg',
        'Malta', 'Netherlands', 'Poland', 'Portugal', 'Romania', 'Slovakia',
        'Slovenia', 'Spain', 'Sweden'
    ]) AS country
    UNION ALL
    SELECT 'NATO', unnest(ARRAY[
        'Albania', 'Belgium', 'Bulgaria', 'Canada', 'Croatia', 'Czechia',
        'Denmark', 'Estonia', 'Finland', 'France', 'Germany', 'Greece',
        'Hungary', 'Iceland', 'Italy', 'Latvia', 'Lithuania', 'Luxembourg',
        'Montenegro', 'Netherlands', 'North Macedonia', 'Norway', 'Poland',
        'Portugal', 'Romania', 'Slovakia', 'Slovenia', 'Spain', 'Sweden',
        'Türkiye', 'United Kingdom', 'United States'
    ])
    UNION ALL
    SELECT 'BRICS', unnest(ARRAY[
        'Brazil', 'Russia', 'India', 'China', 'South Africa',
        'Egypt', 'Ethiopia', 'Iran', 'United Arab Emirates', 'Indonesia'
    ])
),
decision_bloc_votes AS (
    SELECT
        v.decision_id,
        COALESCE( TO_DATE(NULLIF(v.meeting_date, ''), 'DD.MM.YYYY'), MAKE_DATE(v.meeting_year, COALESCE(v.meeting_month, 1), 1)) AS vote_date,
        v.meeting_date,
        v.meeting_year,
        b.bloc,
        COUNT(*) FILTER (WHERE v.amended_vote = 'in favor') AS n_favor,
        COUNT(*) FILTER (WHERE v.amended_vote = 'against') AS n_against,
        COUNT(*) FILTER (WHERE v.amended_vote = 'abstaining') AS n_abstaining,
        COUNT(*) FILTER (WHERE v.amended_vote IN ('in favor', 'against', 'abstaining')) AS n_active_voters
    FROM public.all_votes_rs077 AS v
    JOIN bloc_members AS b
        ON v.current_seat_name = b.country
    WHERE v.amended_vote IN ('in favor', 'against', 'abstaining')
    GROUP BY
        v.decision_id,
        COALESCE(TO_DATE(NULLIF(v.meeting_date, ''), 'DD.MM.YYYY'), MAKE_DATE(v.meeting_year, COALESCE(v.meeting_month, 1), 1)),
        v.meeting_date,
        v.meeting_year,
        b.bloc
    HAVING COUNT(*) FILTER (WHERE v.amended_vote IN ('in favor', 'against', 'abstaining')) > 0
),
per_vote_metrics AS (
    SELECT
        bloc,
        vote_date,
        meeting_date,
        meeting_year,
        decision_id,
        n_favor,
        n_against,
        n_abstaining,
        n_active_voters,
        CASE
            WHEN GREATEST(n_favor, n_against, n_abstaining) = 0 THEN NULL
            WHEN (CASE WHEN n_favor = GREATEST(n_favor, n_against, n_abstaining) THEN 1 ELSE 0 END
                + CASE WHEN n_against = GREATEST(n_favor, n_against, n_abstaining) THEN 1 ELSE 0 END
                + CASE WHEN n_abstaining = GREATEST(n_favor, n_against, n_abstaining) THEN 1 ELSE 0 END) > 1
                THEN 'split'
            WHEN n_favor = GREATEST(n_favor, n_against, n_abstaining) THEN 'in favor'
            WHEN n_against = GREATEST(n_favor, n_against, n_abstaining) THEN 'against'
            ELSE 'abstaining'
        END AS bloc_vote,
        GREATEST(n_favor, n_against, n_abstaining)::numeric / n_active_voters AS majority_share,
        CASE
            WHEN (n_favor + n_against) > 0
            THEN ABS(n_favor - n_against)::numeric / (n_favor + n_against)
        END AS rice_index
    FROM decision_bloc_votes
),
chronological_cohesion AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY bloc
            ORDER BY vote_date, decision_id
        ) AS vote_seq,

        AVG(majority_share) OVER (
            PARTITION BY bloc
            ORDER BY vote_date, decision_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_majority,
		
        AVG(rice_index) OVER (
            PARTITION BY bloc
            ORDER BY vote_date, decision_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_rice,

        LAG(majority_share) OVER (
            PARTITION BY bloc
            ORDER BY vote_date, decision_id
        ) AS prev_majority_share,
		
        LAG(rice_index) OVER (
            PARTITION BY bloc
            ORDER BY vote_date, decision_id
        ) AS prev_rice_index
    FROM per_vote_metrics
)
SELECT
    bloc,
    vote_seq,
    meeting_date,
    meeting_year,
    decision_id,
    bloc_vote,
    n_favor,
    n_against,
    n_abstaining,
    ROUND(majority_share, 2) AS majority_share,
    ROUND(majority_share - prev_majority_share, 2) AS majority_diff,
    ROUND(running_majority, 2) AS running_majority_after_vote,
    ROUND(rice_index, 2) AS rice_index,
    ROUND(rice_index - prev_rice_index, 2) AS rice_diff,
    ROUND(running_rice, 2) AS running_rice_after_vote
FROM chronological_cohesion
ORDER BY bloc, vote_date, decision_id;