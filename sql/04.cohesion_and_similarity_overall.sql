--- During which topics do countries disagree more?
WITH desicions AS (
SELECT
	decision_topic,
    COUNT(*) FILTER (WHERE original_vote = 'in favor') AS count_in_favor,
    COUNT(*) FILTER (WHERE original_vote = 'against') AS count_against,
    COUNT(*) FILTER (WHERE original_vote = 'abstaining') AS count_abstaining,
    COUNT(*) FILTER (WHERE original_vote = 'not voting') AS count_not_voting,
    COUNT(*) AS total_country_votes
FROM public.all_votes_rs077
GROUP BY decision_topic
ORDER BY total_country_votes DESC)

SELECT
	decision_topic,
	count_in_favor,
	count_against,
	count_abstaining,
	count_not_voting,
	total_country_votes,
	ROUND((count_against * 100.0) / NULLIF(total_country_votes, 0), 2) AS perc_disagreement
FROM desicions

--- Is the similarity on "important" votes different from the rest?
WITH unique_votes AS (
    SELECT DISTINCT
        decision_id,
        COALESCE(NULLIF(TRIM(important), ''), 'not important') AS vote_importance,
        count_member_states,
        count_in_favor,
        count_against,
        count_abstaining,
        count_not_voting
    FROM public.all_votes_rs077
    WHERE count_member_states > 0
)
SELECT 
    vote_importance,
    COUNT(*) AS total_decisions,
    ROUND(AVG(count_in_favor::numeric / count_member_states * 100), 2) AS avg_perc_in_favor,
    ROUND(AVG(count_against::numeric / count_member_states * 100), 2) AS avg_perc_against,
    ROUND(AVG(count_abstaining::numeric / count_member_states * 100), 2) AS avg_perc_abstaining,
    ROUND(AVG(GREATEST(count_in_favor, count_against, count_abstaining)::numeric / NULLIF(count_in_favor + count_against + count_abstaining, 0) * 100), 2) AS avg_consensus_perc
FROM unique_votes
GROUP BY vote_importance
ORDER BY total_decisions DESC;