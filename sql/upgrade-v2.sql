SET NAMES utf8mb4;
-- 2.0 增量变更。对旧库执行前先备份，用 sql/preflight.sql 核对冲突。
ALTER TABLE t_club MODIFY status TINYINT NOT NULL DEFAULT 0 COMMENT '0待审 1已成立 2已注销 3已驳回';
ALTER TABLE t_membership ADD review_remark VARCHAR(255);
ALTER TABLE t_registration MODIFY created_at DATETIME(6) NOT NULL,
  ADD queue_no BIGINT NULL, ADD INDEX ix_queue(activity_id,status,queue_no);
UPDATE t_registration r JOIN (
  SELECT reg_id, ROW_NUMBER() OVER(PARTITION BY activity_id ORDER BY created_at,reg_id) AS pos
  FROM t_registration WHERE status=3
) q ON q.reg_id=r.reg_id SET r.queue_no=q.pos;
ALTER TABLE t_activity ADD queue_seq BIGINT NOT NULL DEFAULT 0;
UPDATE t_activity a SET queue_seq=(SELECT COALESCE(MAX(queue_no),0) FROM t_registration WHERE activity_id=a.activity_id);
-- 待审和已批准共用一个占用标记，已驳回、已释放可保留多条历史。
ALTER TABLE t_venue_application DROP INDEX uk_venue_slot_status,
  ADD occupied TINYINT GENERATED ALWAYS AS (IF(status IN (0,1),1,NULL)) STORED,
  ADD UNIQUE KEY uk_slot_live (venue_id,use_date,time_slot,occupied),
  ADD UNIQUE KEY uk_activity_live (activity_id,occupied);
CREATE TABLE t_message (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  user_id BIGINT NOT NULL, category VARCHAR(24) NOT NULL, title VARCHAR(80) NOT NULL,
  content VARCHAR(600) NOT NULL, link VARCHAR(160) NOT NULL,
  reminder_key VARCHAR(80) NULL, read_at DATETIME NULL, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY(user_id) REFERENCES t_user(user_id),
  KEY ix_inbox(user_id,read_at,id), UNIQUE KEY uk_reminder(user_id,reminder_key)
) ENGINE=InnoDB COMMENT='站内消息，提醒按报名去重';
CREATE TABLE t_handover (
  id BIGINT PRIMARY KEY AUTO_INCREMENT, club_id BIGINT NOT NULL, old_id BIGINT NOT NULL, new_id BIGINT NOT NULL,
  reason VARCHAR(200) NOT NULL, status TINYINT NOT NULL DEFAULT 0 COMMENT '0待接任 1待社联审批 2已完成 3已拒绝 4已撤回',
  active TINYINT GENERATED ALWAYS AS (IF(status IN (0,1),1,NULL)) STORED,
  confirmed_at DATETIME, reviewer_id BIGINT, remark VARCHAR(255), reviewed_at DATETIME,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_handover_live(club_id,active),
  FOREIGN KEY(club_id) REFERENCES t_club(club_id), FOREIGN KEY(old_id) REFERENCES t_user(user_id),
  FOREIGN KEY(new_id) REFERENCES t_user(user_id), FOREIGN KEY(reviewer_id) REFERENCES t_user(user_id)
) ENGINE=InnoDB COMMENT='社团换届';
CREATE TABLE t_review (
  id BIGINT PRIMARY KEY AUTO_INCREMENT, activity_id BIGINT NOT NULL, user_id BIGINT NOT NULL,
  score TINYINT NOT NULL CHECK(score BETWEEN 1 AND 5), content VARCHAR(500) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_review(activity_id,user_id),
  FOREIGN KEY(activity_id,user_id) REFERENCES t_registration(activity_id,user_id)
) ENGINE=InnoDB COMMENT='活动评价';

UPDATE t_venue_application v JOIN t_activity a ON a.venue_app_id=v.app_id
 SET v.activity_id=a.activity_id WHERE v.activity_id IS NULL;
UPDATE t_activity a JOIN t_venue_application v ON v.activity_id=a.activity_id AND v.status=1
 SET a.venue_app_id=v.app_id WHERE a.venue_app_id IS NULL;
UPDATE t_venue_application v JOIN t_activity a ON a.activity_id=v.activity_id
 SET v.status=3 WHERE a.status=4 AND v.status IN(0,1);
-- 旧版已取消/注销记录不应占用资源。只在旧社团从未获批时更正状态。
-- 历史社团，最后一次审批为驳回且从未通过的识别为建团驳回
UPDATE t_club c SET status=3 WHERE status=2 AND EXISTS
 (SELECT 1 FROM t_audit_log l WHERE l.biz_type='CLUB' AND l.biz_id=c.club_id AND l.result=0)
 AND NOT EXISTS (SELECT 1 FROM t_audit_log l WHERE l.biz_type='CLUB' AND l.biz_id=c.club_id AND l.result=1);
UPDATE t_membership m JOIN t_club c ON c.club_id=m.club_id SET m.status=3
 WHERE c.status=3 AND m.user_id=c.leader_id AND m.status=1;

-- 旧版在提交建团时即把社长列为正式成员。2.0 审批通过后生效。
UPDATE t_membership m JOIN t_club c ON c.club_id=m.club_id SET m.status=0,m.joined_at=NULL
 WHERE c.status=0 AND m.member_role='LEADER' AND c.leader_id=m.user_id;
