-- =============================================================
-- 校园社团综合管理系统 演示数据 (在 schema.sql 之后执行)
-- 所有演示账户密码统一为: 123456
-- 演示数据覆盖三条关键路径(设计说明书 2.3.3 要求):
--   1) 报名满额后进入候补(并发失败路径)
--   2) 活动取消后释放名额
--   3) 场地同时段冲突
-- =============================================================
SET NAMES utf8mb4;
USE club_db_v2;
SET @today=CURDATE();
SET @start=DATE_ADD(NOW(), INTERVAL 30 MINUTE);
SET @cutoff=DATE_ADD(NOW(), INTERVAL 15 MINUTE);

-- ---------- 用户 (role: STUDENT/LEADER/UNION_ADMIN/SYS_ADMIN) ----------
-- BCrypt('123456') = $2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO
INSERT INTO t_user (user_id, student_no, real_name, password_hash, mobile, role_code, status, created_at) VALUES
(1, '20260001', '系统管理员', '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000001', 'SYS_ADMIN',  1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:00:00' HOUR_SECOND),
(2, '20260002', '社联管理员', '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000002', 'UNION_ADMIN', 1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:00:00' HOUR_SECOND),
(3, '20260003', '张斯元',     '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000003', 'LEADER',     1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:05:00' HOUR_SECOND),
(4, '20260004', '王蓉',       '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000004', 'LEADER',     1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:06:00' HOUR_SECOND),
(5, '20260005', '赵梦涵',     '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000005', 'STUDENT',    1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:07:00' HOUR_SECOND),
(6, '20260006', '李同学',     '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000006', 'STUDENT',    1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:08:00' HOUR_SECOND),
(7, '20260007', '周同学',     '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000007', 'STUDENT',    1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:09:00' HOUR_SECOND),
(8, '20260008', '吴同学',     '$2a$10$jxNS/qJf4PFD48G2.gqNbu2x01k13t1qvMlxzU.wQGC0rtD1vq7iO', '13800000008', 'STUDENT',    1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:10:00' HOUR_SECOND);

-- ---------- 社团 ----------
INSERT INTO t_club (club_id, leader_id, club_name, category, intro, charter, advisor, status, recruit_deadline, created_at) VALUES
(1, 3, '计算机协会',   '学术', '编程、算法与技术交流社团。', '第一章 总则……', '刘老师', 1, DATE_ADD(@today, INTERVAL 20 DAY) + INTERVAL '23:59:59' HOUR_SECOND, DATE_ADD(@today, INTERVAL -36 DAY) + INTERVAL '10:00:00' HOUR_SECOND),
(2, 4, '街舞社',       '文艺', '热爱街舞，舞台绽放。',       '第一章 总则……', '陈老师', 1, DATE_ADD(@today, INTERVAL 9 DAY) + INTERVAL '23:59:59' HOUR_SECOND, DATE_ADD(@today, INTERVAL -36 DAY) + INTERVAL '10:30:00' HOUR_SECOND),
(3, 4, '羽毛球社', '体育', '以球会友，锻炼身体，欢迎各水平同学加入。', '第一章 总则……', '赵老师', 0, NULL, DATE_ADD(@today, INTERVAL -13 DAY) + INTERVAL '11:00:00' HOUR_SECOND);

-- ---------- 成员资格 ----------
INSERT INTO t_membership (membership_id, user_id, club_id, member_role, apply_reason, status, joined_at, created_at) VALUES
(1, 3, 1, 'LEADER', '创建者', 1, DATE_ADD(@today, INTERVAL -36 DAY) + INTERVAL '10:00:00' HOUR_SECOND, DATE_ADD(@today, INTERVAL -36 DAY) + INTERVAL '10:00:00' HOUR_SECOND),
(2, 4, 2, 'LEADER', '创建者', 1, DATE_ADD(@today, INTERVAL -36 DAY) + INTERVAL '10:30:00' HOUR_SECOND, DATE_ADD(@today, INTERVAL -36 DAY) + INTERVAL '10:30:00' HOUR_SECOND),
(3, 5, 1, 'MEMBER', '喜欢编程，希望加入协会学习。', 1, DATE_ADD(@today, INTERVAL -31 DAY) + INTERVAL '12:00:00' HOUR_SECOND, DATE_ADD(@today, INTERVAL -32 DAY) + INTERVAL '12:00:00' HOUR_SECOND),
(4, 6, 1, 'MEMBER', '对算法竞赛感兴趣。',             0, NULL, DATE_ADD(@today, INTERVAL -12 DAY) + INTERVAL '09:00:00' HOUR_SECOND),  -- 待审核入社申请
(5, 7, 2, 'MEMBER', '想学 Breaking。',               0, NULL, DATE_ADD(@today, INTERVAL -12 DAY) + INTERVAL '10:00:00' HOUR_SECOND),  -- 待审核入社申请
(6, 4, 3, 'LEADER', '创建者', 0, NULL, DATE_ADD(@today, INTERVAL -13 DAY) + INTERVAL '11:00:00' HOUR_SECOND);

-- ---------- 场地 ----------
INSERT INTO t_venue (venue_id, venue_name, capacity, status, created_at) VALUES
(1, '大学生活动中心一楼报告厅', 300, 1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:00:00' HOUR_SECOND),
(2, '体育馆羽毛球馆 2 号场',     40, 1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:00:00' HOUR_SECOND),
(3, '教学楼 A 栋 201 多媒体教室', 120, 1, DATE_ADD(@today, INTERVAL -40 DAY) + INTERVAL '09:00:00' HOUR_SECOND);

-- ---------- 场地申请 ----------
INSERT INTO t_venue_application (app_id, venue_id, activity_id, applicant_id, use_date, time_slot, purpose, status, audit_remark, created_at) VALUES
(1, 1, NULL, 3, DATE_ADD(@today, INTERVAL 4 DAY), '18:00-20:00', '计算机协会程序设计之夜', 1, '同意，注意用电安全。', DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '15:00:00' HOUR_SECOND),  -- 已通过=时段锁定
(2, 2, NULL, 4, DATE_ADD(@today, INTERVAL 5 DAY), '18:00-20:00', '街舞社训练',             0, NULL, DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '16:00:00' HOUR_SECOND);  -- 待审核
-- 路径3演示: 对场地1同一日同时段再提交申请，提交时会因占用被拒绝

-- ---------- 活动 ----------
INSERT INTO t_activity (activity_id, club_id, venue_app_id, title, act_type, start_time, end_time, location, capacity, remain, signup_deadline, intro, status, created_at) VALUES
-- 满额演示: 容量2, 剩余0, 新报名只能候补
(1, 1, 1, '程序设计之夜-新生专场', 1, DATE_ADD(@today, INTERVAL 4 DAY) + INTERVAL '18:00:00' HOUR_SECOND, DATE_ADD(@today, INTERVAL 4 DAY) + INTERVAL '20:00:00' HOUR_SECOND, '大学生活动中心一楼报告厅', 2, 0, DATE_ADD(@today, INTERVAL 2 DAY) + INTERVAL '23:59:59' HOUR_SECOND, '面向新生的编程入门活动。', 1, DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '15:10:00' HOUR_SECOND),
-- 正常可报名
(2, 2, NULL, '街舞公开课', 1, @start, DATE_ADD(@start, INTERVAL 60 MINUTE), '体育馆舞蹈房', 50, 47, @cutoff, '零基础街舞体验课。', 1, DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '16:10:00' HOUR_SECOND),
-- 已取消: 名额已释放回补 (路径2演示)
(3, 1, NULL, '算法沙龙(已取消)', 0, DATE_ADD(@today, INTERVAL -1 DAY) + INTERVAL '14:00:00' HOUR_SECOND, DATE_ADD(@today, INTERVAL -1 DAY) + INTERVAL '16:00:00' HOUR_SECOND, '教学楼A栋201', 30, 30, DATE_ADD(@today, INTERVAL -3 DAY) + INTERVAL '23:59:59' HOUR_SECOND, '原定算法分享, 已取消。', 4, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '09:00:00' HOUR_SECOND),
-- 待社联审核的公开活动
(4, 2, NULL, '迎新晚会彩排(公开)', 1, DATE_ADD(@today, INTERVAL 9 DAY) + INTERVAL '18:30:00' HOUR_SECOND, DATE_ADD(@today, INTERVAL 9 DAY) + INTERVAL '21:30:00' HOUR_SECOND, '大学生活动中心', 100, 100, DATE_ADD(@today, INTERVAL 7 DAY) + INTERVAL '18:00:00' HOUR_SECOND, '迎新晚会首次公开彩排。', 0, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '10:00:00' HOUR_SECOND);

-- ---------- 报名记录 ----------
INSERT INTO t_registration (reg_id, activity_id, user_id, activity_title, start_time, voucher_code, status, checkin_time, created_at) VALUES
(1, 1, 5, '程序设计之夜-新生专场', DATE_ADD(@today, INTERVAL 4 DAY) + INTERVAL '18:00:00' HOUR_SECOND, 'A1B2C3D4E5F60701', 0, NULL, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '08:00:00' HOUR_SECOND),  -- 已报名
(2, 1, 6, '程序设计之夜-新生专场', DATE_ADD(@today, INTERVAL 4 DAY) + INTERVAL '18:00:00' HOUR_SECOND, 'A1B2C3D4E5F60702', 0, NULL, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '08:05:00' HOUR_SECOND),  -- 已报名
(3, 1, 7, '程序设计之夜-新生专场', DATE_ADD(@today, INTERVAL 4 DAY) + INTERVAL '18:00:00' HOUR_SECOND, 'A1B2C3D4E5F60703', 3, NULL, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '08:10:00' HOUR_SECOND),  -- 候补(路径1: 满额后进入候补)
(4, 2, 5, '街舞公开课',           @start, 'A1B2C3D4E5F60704', 0, NULL, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '09:00:00' HOUR_SECOND),
(5, 2, 6, '街舞公开课',           @start, 'A1B2C3D4E5F60705', 0, NULL, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '09:10:00' HOUR_SECOND),
(6, 2, 7, '街舞公开课',           @start, 'A1B2C3D4E5F60706', 0, NULL, DATE_ADD(@today, INTERVAL -9 DAY) + INTERVAL '09:20:00' HOUR_SECOND),
(7, 3, 5, '算法沙龙(已取消)',     DATE_ADD(@today, INTERVAL -1 DAY) + INTERVAL '14:00:00' HOUR_SECOND, 'A1B2C3D4E5F60707', 2, NULL, DATE_ADD(@today, INTERVAL -8 DAY) + INTERVAL '09:00:00' HOUR_SECOND);  -- 已取消(活动取消后名额回补, remain回到30)

-- ---------- 公告 ----------
INSERT INTO t_notice (notice_id, club_id, publisher_id, title, content, scope, is_pinned, status, created_at) VALUES
(1, NULL, 2, '校园社团纳新正式开始', '全校社团纳新系统已开放，请同学们浏览社团列表提交入社申请。', 1, 1, 1, DATE_ADD(@today, INTERVAL -13 DAY) + INTERVAL '09:00:00' HOUR_SECOND),
(2, 1,    3, '计算机协会纳新说明',         '纳新截止时间见社团详情，面试安排将在群内通知。', 0, 0, 1, DATE_ADD(@today, INTERVAL -13 DAY) + INTERVAL '10:00:00' HOUR_SECOND),
(3, 2,    4, '街舞社公开课报名开启',       '零基础可参加，名额有限先到先得。', 1, 0, 1, DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '17:00:00' HOUR_SECOND);

-- ---------- 审批记录 ----------
INSERT INTO t_audit_log (log_id, biz_type, biz_id, auditor_id, result, remark, created_at) VALUES
(1, 'CLUB',     1, 2, 1, '计算机协会审核通过。', DATE_ADD(@today, INTERVAL -35 DAY) + INTERVAL '10:00:00' HOUR_SECOND),
(2, 'CLUB',     2, 2, 1, '街舞社审核通过。',     DATE_ADD(@today, INTERVAL -35 DAY) + INTERVAL '10:30:00' HOUR_SECOND),
(3, 'ACTIVITY', 1, 2, 1, '公开活动审核通过。',   DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '16:00:00' HOUR_SECOND),
(4, 'ACTIVITY', 2, 2, 1, '公开活动审核通过。',   DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '17:00:00' HOUR_SECOND),
(5, 'VENUE_APP',1, 2, 1, '场地申请通过，时段锁定。', DATE_ADD(@today, INTERVAL -10 DAY) + INTERVAL '18:00:00' HOUR_SECOND);

UPDATE t_venue_application SET activity_id=1 WHERE app_id=1;
UPDATE t_registration SET queue_no=1 WHERE reg_id=3;
UPDATE t_activity SET queue_seq=1 WHERE activity_id=1;
INSERT INTO t_activity (activity_id,club_id,title,act_type,start_time,end_time,location,capacity,remain,signup_deadline,intro,status,created_at)
 VALUES(5,1,'开源工作坊',1,@today-INTERVAL 2 DAY+INTERVAL 14 HOUR,@today-INTERVAL 2 DAY+INTERVAL 16 HOUR,
 '教学楼 A201',20,18,@today-INTERVAL 3 DAY,'已结束，可在我的报名中评价。',3,@today-INTERVAL 7 DAY),
 (6,1,'社内读书会',0,@today+INTERVAL 2 DAY+INTERVAL 16 HOUR,@today+INTERVAL 2 DAY+INTERVAL 17 HOUR,
 '图书馆研讨间',12,12,@today+INTERVAL 2 DAY,'面向计算机协会正式成员。',1,@today);
INSERT INTO t_registration(activity_id,user_id,activity_title,start_time,voucher_code,status,checkin_time,created_at)
 VALUES (5,5,'开源工作坊',@today-INTERVAL 2 DAY+INTERVAL 14 HOUR,'WORKSHOPABCDE005',1,@today-INTERVAL 2 DAY+INTERVAL 14 HOUR,@today-INTERVAL 4 DAY),
 (5,6,'开源工作坊',@today-INTERVAL 2 DAY+INTERVAL 14 HOUR,'WORKSHOPABCDE006',0,NULL,@today-INTERVAL 4 DAY);
INSERT INTO t_message(user_id,category,title,content,link) VALUES
 (5,'ACTIVITY','欢迎评价开源工作坊','你已签到，欢迎分享活动体验。','/activityDetail?id=5'),
 (3,'CLUB','收到入社申请','计算机协会有待处理的入社申请。','/memberAudit');
