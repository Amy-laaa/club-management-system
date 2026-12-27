-- =============================================================
-- 校园社团综合管理系统 数据库建表脚本 (MySQL 8)
-- 依据《需求分析与详细设计说明书》2.3 节
-- 执行方式: mysql -uroot -p < schema.sql
-- =============================================================
SET NAMES utf8mb4;
CREATE DATABASE IF NOT EXISTS club_db_v2 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE club_db_v2;

-- -------------------------------------------------------------
-- 1. 用户表 t_user
-- -------------------------------------------------------------
CREATE TABLE t_user (
  user_id        BIGINT       NOT NULL AUTO_INCREMENT COMMENT '用户编号',
  student_no     VARCHAR(12)  NOT NULL COMMENT '学号(登录名)',
  real_name      VARCHAR(20)  NOT NULL COMMENT '姓名',
  password_hash  VARCHAR(100) NOT NULL COMMENT '密码哈希(BCrypt)',
  mobile         CHAR(11)     NOT NULL COMMENT '手机号',
  role_code      VARCHAR(16)  NOT NULL COMMENT 'STUDENT/LEADER/UNION_ADMIN/SYS_ADMIN',
  status         TINYINT      NOT NULL DEFAULT 1 COMMENT '0停用 1正常 2锁定',
  created_at     DATETIME     NOT NULL,
  last_login_at  DATETIME     NULL,
  PRIMARY KEY (user_id),
  UNIQUE KEY uk_student_no (student_no),
  UNIQUE KEY uk_mobile (mobile)
) ENGINE=InnoDB COMMENT='用户登录与档案';

-- -------------------------------------------------------------
-- 2. 社团表 t_club
-- -------------------------------------------------------------
CREATE TABLE t_club (
  club_id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '社团编号',
  leader_id        BIGINT       NOT NULL COMMENT '负责人(FK t_user)',
  club_name        VARCHAR(40)  NOT NULL COMMENT '社团名称(全校唯一)',
  category         VARCHAR(20)  NOT NULL COMMENT '学术/文艺/体育等',
  intro            VARCHAR(500) NULL COMMENT '简介',
  charter          TEXT         NULL COMMENT '章程',
  advisor          VARCHAR(20)  NULL COMMENT '指导老师',
  status           TINYINT      NOT NULL DEFAULT 0 COMMENT '0待审核 1已成立 2已注销 3已驳回',
  recruit_deadline DATETIME     NULL COMMENT '纳新截止,空=长期纳新',
  created_at       DATETIME     NOT NULL,
  PRIMARY KEY (club_id),
  UNIQUE KEY uk_club_name (club_name),
  KEY ix_leader (leader_id),
  CONSTRAINT fk_club_leader FOREIGN KEY (leader_id) REFERENCES t_user (user_id)
) ENGINE=InnoDB COMMENT='社团主体与审核状态';

-- -------------------------------------------------------------
-- 3. 成员资格表 t_membership
-- -------------------------------------------------------------
CREATE TABLE t_membership (
  membership_id BIGINT       NOT NULL AUTO_INCREMENT COMMENT '记录号',
  user_id       BIGINT       NOT NULL COMMENT '学生',
  club_id       BIGINT       NOT NULL COMMENT '社团',
  member_role   VARCHAR(16)  NOT NULL DEFAULT 'MEMBER' COMMENT 'LEADER/ADMIN/MEMBER',
  apply_reason  VARCHAR(200) NULL COMMENT '申请理由',
  status        TINYINT      NOT NULL DEFAULT 0 COMMENT '0待审核 1正式成员 2已拒绝 3已退出',
  joined_at     DATETIME     NULL COMMENT '审批通过时写入',
  created_at    DATETIME     NOT NULL,
  PRIMARY KEY (membership_id),
  UNIQUE KEY uk_user_club (user_id, club_id),
  KEY ix_club (club_id),
  CONSTRAINT fk_ms_user FOREIGN KEY (user_id) REFERENCES t_user (user_id),
  CONSTRAINT fk_ms_club FOREIGN KEY (club_id) REFERENCES t_club (club_id)
) ENGINE=InnoDB COMMENT='成员资格与入社申请';

-- -------------------------------------------------------------
-- 4. 活动表 t_activity
-- -------------------------------------------------------------
CREATE TABLE t_activity (
  activity_id    BIGINT       NOT NULL AUTO_INCREMENT COMMENT '活动编号',
  club_id        BIGINT       NOT NULL COMMENT '所属社团',
  venue_app_id   BIGINT       NULL COMMENT '场地申请单(0..1)',
  title          VARCHAR(40)  NOT NULL COMMENT '活动名称',
  act_type       TINYINT      NOT NULL DEFAULT 0 COMMENT '0内部 1公开',
  start_time     DATETIME     NOT NULL COMMENT '开始时间',
  end_time       DATETIME     NOT NULL COMMENT '结束时间',
  location       VARCHAR(80)  NOT NULL COMMENT '地点',
  capacity       INT          NOT NULL COMMENT '名额(1-500)',
  remain         INT          NOT NULL COMMENT '剩余名额(条件更新防超卖)',
  signup_deadline DATETIME    NOT NULL COMMENT '报名截止(早于开始时间)',
  intro          VARCHAR(500) NULL COMMENT '简介',
  status         TINYINT      NOT NULL DEFAULT 0 COMMENT '0待审核 1已发布 2进行中 3已结束 4已取消',
  created_at     DATETIME     NOT NULL,
  PRIMARY KEY (activity_id),
  KEY ix_club_status_time (club_id, status, start_time),
  KEY ix_status_time (status, start_time),
  CONSTRAINT fk_act_club FOREIGN KEY (club_id) REFERENCES t_club (club_id),
  CONSTRAINT chk_capacity CHECK (capacity BETWEEN 1 AND 500)
) ENGINE=InnoDB COMMENT='活动主体与状态';

-- -------------------------------------------------------------
-- 5. 报名记录表 t_registration
-- -------------------------------------------------------------
CREATE TABLE t_registration (
  reg_id          BIGINT      NOT NULL AUTO_INCREMENT COMMENT '报名编号',
  activity_id     BIGINT      NOT NULL COMMENT '活动',
  user_id         BIGINT      NOT NULL COMMENT '学生',
  activity_title  VARCHAR(40) NOT NULL COMMENT '活动名称快照',
  start_time      DATETIME    NOT NULL COMMENT '活动开始时间快照',
  voucher_code    VARCHAR(16) NOT NULL COMMENT '凭证码(随机唯一)',
  status          TINYINT     NOT NULL DEFAULT 0 COMMENT '0已报名 1已签到 2已取消 3候补',
  checkin_time    DATETIME    NULL COMMENT '签到时间',
  created_at      DATETIME    NOT NULL,
  PRIMARY KEY (reg_id),
  UNIQUE KEY uk_act_user (activity_id, user_id),
  UNIQUE KEY uk_voucher (voucher_code),
  KEY ix_user_status (user_id, status),
  CONSTRAINT fk_reg_activity FOREIGN KEY (activity_id) REFERENCES t_activity (activity_id),
  CONSTRAINT fk_reg_user FOREIGN KEY (user_id) REFERENCES t_user (user_id)
) ENGINE=InnoDB COMMENT='活动报名与签到记录';

-- -------------------------------------------------------------
-- 6. 场地表 t_venue
-- -------------------------------------------------------------
CREATE TABLE t_venue (
  venue_id    BIGINT      NOT NULL AUTO_INCREMENT COMMENT '场地编号',
  venue_name  VARCHAR(40) NOT NULL COMMENT '场地名称',
  capacity    INT         NOT NULL COMMENT '可容纳人数',
  status      TINYINT     NOT NULL DEFAULT 1 COMMENT '0停用 1可用',
  created_at  DATETIME    NOT NULL,
  PRIMARY KEY (venue_id),
  UNIQUE KEY uk_venue_name (venue_name)
) ENGINE=InnoDB COMMENT='场地';

-- -------------------------------------------------------------
-- 7. 场地申请表 t_venue_application
--    下文通过 occupied 生成列限制同一时段至多一个有效预约
-- -------------------------------------------------------------
CREATE TABLE t_venue_application (
  app_id       BIGINT       NOT NULL AUTO_INCREMENT COMMENT '申请编号',
  venue_id     BIGINT       NOT NULL COMMENT '场地',
  activity_id  BIGINT       NULL COMMENT '关联活动(可先占场地再建活动)',
  applicant_id BIGINT       NOT NULL COMMENT '申请人',
  use_date     DATE         NOT NULL COMMENT '使用日期',
  time_slot    VARCHAR(20)  NOT NULL COMMENT '时段,如 14:00-16:00',
  purpose      VARCHAR(200) NOT NULL COMMENT '用途',
  status       TINYINT      NOT NULL DEFAULT 0 COMMENT '0待审核 1已通过 2已驳回 3已释放',
  audit_remark VARCHAR(255) NULL COMMENT '审批意见',
  created_at   DATETIME     NOT NULL,
  PRIMARY KEY (app_id),
  UNIQUE KEY uk_venue_slot_status (venue_id, use_date, time_slot, status),
  KEY ix_venue_date (venue_id, use_date),
  CONSTRAINT fk_va_venue FOREIGN KEY (venue_id) REFERENCES t_venue (venue_id),
  CONSTRAINT fk_va_activity FOREIGN KEY (activity_id) REFERENCES t_activity (activity_id),
  CONSTRAINT fk_va_applicant FOREIGN KEY (applicant_id) REFERENCES t_user (user_id)
) ENGINE=InnoDB COMMENT='场地申请单与时段占用';

-- -------------------------------------------------------------
-- 8. 公告表 t_notice
-- -------------------------------------------------------------
CREATE TABLE t_notice (
  notice_id    BIGINT       NOT NULL AUTO_INCREMENT COMMENT '公告编号',
  club_id      BIGINT       NULL COMMENT '所属社团,空=校级公告',
  publisher_id BIGINT       NOT NULL COMMENT '发布人',
  title        VARCHAR(40)  NOT NULL COMMENT '标题',
  content      TEXT         NOT NULL COMMENT '正文',
  scope        TINYINT      NOT NULL DEFAULT 1 COMMENT '0本社团 1全校',
  is_pinned    TINYINT      NOT NULL DEFAULT 0 COMMENT '置顶,校级最多3条',
  status       TINYINT      NOT NULL DEFAULT 1 COMMENT '0已撤回 1已发布',
  created_at   DATETIME     NOT NULL,
  PRIMARY KEY (notice_id),
  KEY ix_scope_pin_time (scope, is_pinned, created_at),
  CONSTRAINT fk_notice_club FOREIGN KEY (club_id) REFERENCES t_club (club_id),
  CONSTRAINT fk_notice_publisher FOREIGN KEY (publisher_id) REFERENCES t_user (user_id)
) ENGINE=InnoDB COMMENT='公告';

-- -------------------------------------------------------------
-- 9. 审批记录表 t_audit_log
-- -------------------------------------------------------------
CREATE TABLE t_audit_log (
  log_id     BIGINT       NOT NULL AUTO_INCREMENT COMMENT '记录编号',
  biz_type   VARCHAR(16)  NOT NULL COMMENT 'CLUB/ACTIVITY/VENUE_APP',
  biz_id     BIGINT       NOT NULL COMMENT '多态关联业务编号',
  auditor_id BIGINT       NOT NULL COMMENT '审核人',
  result     TINYINT      NOT NULL COMMENT '0驳回 1通过',
  remark     VARCHAR(255) NULL COMMENT '意见',
  created_at DATETIME     NOT NULL,
  PRIMARY KEY (log_id),
  KEY ix_biz (biz_type, biz_id),
  CONSTRAINT fk_audit_auditor FOREIGN KEY (auditor_id) REFERENCES t_user (user_id)
) ENGINE=InnoDB COMMENT='审批与关键操作日志';

-- -------------------------------------------------------------
-- 10. 社团负责人资格申请表 t_leader_apply
--     【文档外扩展】设计说明书 12 个核心用例未含"申请成为负责人",
--     本表用于落地表 1-1「系统管理员: 账号/角色/权限分配」能力:
--     学生提交申请 -> 平台管理员审批 -> 通过后 t_user.role_code 升级为 LEADER。
-- -------------------------------------------------------------
CREATE TABLE t_leader_apply (
  apply_id      BIGINT       NOT NULL AUTO_INCREMENT COMMENT '申请编号',
  user_id       BIGINT       NOT NULL COMMENT '申请人',
  reason        VARCHAR(200) NULL COMMENT '申请理由',
  status        TINYINT      NOT NULL DEFAULT 0 COMMENT '0待审核 1已通过 2已拒绝',
  reviewer_id   BIGINT       NULL COMMENT '审批人',
  review_remark VARCHAR(255) NULL COMMENT '审批意见',
  reviewed_at   DATETIME     NULL COMMENT '审批时间',
  created_at    DATETIME     NOT NULL,
  PRIMARY KEY (apply_id),
  KEY ix_user_status (user_id, status),
  KEY ix_status_time (status, created_at),
  CONSTRAINT fk_la_user FOREIGN KEY (user_id) REFERENCES t_user (user_id),
  CONSTRAINT fk_la_reviewer FOREIGN KEY (reviewer_id) REFERENCES t_user (user_id)
) ENGINE=InnoDB COMMENT='社团负责人资格申请(扩展)';

-- -------------------------------------------------------------
-- 11. 社团解散申请表 t_club_dissolve
--     依据表 1-1: 社团负责人"解散社团", 社团联合会管理员"审批社团成立/注销"。
--     流程: 负责人申请 -> 管理员审批 -> 负责人执行注销(t_club.status = 2)。
--     状态: 0待审批 1已批准(待执行) 2已驳回 3已注销
-- -------------------------------------------------------------
CREATE TABLE t_club_dissolve (
  dissolve_id   BIGINT       NOT NULL AUTO_INCREMENT COMMENT '解散申请编号',
  club_id       BIGINT       NOT NULL COMMENT '社团',
  applicant_id  BIGINT       NOT NULL COMMENT '申请人(负责人)',
  reason        VARCHAR(200) NULL COMMENT '解散理由',
  status        TINYINT      NOT NULL DEFAULT 0 COMMENT '0待审批 1已批准 2已驳回 3已注销',
  reviewer_id   BIGINT       NULL COMMENT '审批人',
  review_remark VARCHAR(255) NULL COMMENT '审批意见',
  reviewed_at   DATETIME     NULL COMMENT '审批时间',
  executed_at   DATETIME     NULL COMMENT '执行注销时间',
  created_at    DATETIME     NOT NULL,
  PRIMARY KEY (dissolve_id),
  KEY ix_club_status (club_id, status),
  KEY ix_status_time (status, created_at),
  CONSTRAINT fk_cd_club FOREIGN KEY (club_id) REFERENCES t_club (club_id),
  CONSTRAINT fk_cd_applicant FOREIGN KEY (applicant_id) REFERENCES t_user (user_id),
  CONSTRAINT fk_cd_reviewer FOREIGN KEY (reviewer_id) REFERENCES t_user (user_id)
) ENGINE=InnoDB COMMENT='社团解散申请与审批';

-- -------------------------------------------------------------
-- 12. 循环外键: t_activity <-> t_venue_application
--     两表互相引用, 建表后统一补挂
-- -------------------------------------------------------------
ALTER TABLE t_activity
  ADD CONSTRAINT fk_act_venue_app FOREIGN KEY (venue_app_id) REFERENCES t_venue_application (app_id);

-- 2.0 新增结构。旧版升级请仅使用 sql/upgrade-v2.sql。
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
