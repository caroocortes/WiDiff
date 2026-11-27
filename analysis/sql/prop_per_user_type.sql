create table prop_usage as
select property_id, count(*)
from value_change
group by property_id
order by count(*) desc;

create index idx_prop_usage_property_id on prop_usage(property_id);
analyze prop_usage;

CREATE TABLE prop_usage_per_user as
SELECT vc.property_id, r.user_type, action, COUNT(*)
FROM
value_change vc JOIN revision r ON vc.revision_id = r.revision_id
join prop_usage pu on pu.property_id = vc.property_id
GROUP BY vc.property_id, r.user_type, action;


WITH prop_totals AS (
  SELECT
    property_id,
    SUM(count) AS total_edits,
    COALESCE(SUM(count) FILTER (WHERE user_type = 'bot'), 0) AS bot_edits,
    COALESCE(SUM(count) FILTER (WHERE user_type = 'human'), 0) AS human_edits,
	COALESCE(SUM(count) FILTER (WHERE user_type = 'anonymous'), 0) as anon_edits
  FROM prop_usage_per_user
  GROUP BY property_id
),
prop_pct AS (
  SELECT
    property_id,
    total_edits,
    bot_edits,
    human_edits,
    bot_edits::float / total_edits AS pct_bot,
    human_edits::float / total_edits AS pct_human,
	anon_edits::float / total_edits as pct_anon
  FROM prop_totals
  WHERE total_edits >= 1000  -- minimum-sample floor 
)
SELECT p.*, ptc.property_label FROM prop_pct p left join properties_to_classify ptc on p.property_id = ptc.property_id ORDER BY pct_bot desc;   -- most bot-edited
-- SELECT p.*, ptc.property_label FROM prop_pct p left join properties_to_classify ptc on p.property_id = ptc.property_id ORDER BY pct_human desc;   -- most registered-edited
