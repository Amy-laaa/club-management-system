-- 先 USE 要检查的旧库。下列查询结果非空时请核实后再升级。
SELECT venue_id,use_date,time_slot,COUNT(*) FROM t_venue_application WHERE status IN(0,1)
 GROUP BY venue_id,use_date,time_slot HAVING COUNT(*)>1;
SELECT activity_id,COUNT(*) FROM t_venue_application WHERE status IN(0,1) AND activity_id IS NOT NULL
 GROUP BY activity_id HAVING COUNT(*)>1;
SELECT app_id,time_slot FROM t_venue_application WHERE status IN (0,1) AND use_date>=CURDATE()
 AND time_slot NOT IN ('08:00-10:00','10:00-12:00','14:00-16:00','16:00-18:00','18:00-20:00','20:00-22:00');
SELECT a.activity_id,a.venue_app_id,v.activity_id AS linked_id FROM t_activity a JOIN t_venue_application v ON v.app_id=a.venue_app_id
 WHERE v.activity_id<>a.activity_id OR (SELECT COUNT(*) FROM t_activity b WHERE b.venue_app_id=v.app_id)>1;
SELECT a.activity_id,capacity,remain,COUNT(r.reg_id) AS reserved FROM t_activity a
 LEFT JOIN t_registration r ON r.activity_id=a.activity_id AND r.status IN(0,1)
 GROUP BY a.activity_id HAVING capacity<>remain+reserved;
