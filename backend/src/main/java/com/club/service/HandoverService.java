package com.club.service;

import com.club.common.BizException;
import com.club.dto.AuditDTO;
import com.club.entity.Club;
import com.club.mapper.ClubMapper;
import com.club.security.UserContext;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.*;

@Service
public class HandoverService {
    private final JdbcTemplate db;
    private final MessageService msg;
    private final ClubMapper clubs;
    public HandoverService(JdbcTemplate db,MessageService msg,ClubMapper clubs) {
        this.db=db; this.msg=msg; this.clubs=clubs;
    }
    private boolean admin() {
        return "UNION_ADMIN".equals(UserContext.roleCode()) || "SYS_ADMIN".equals(UserContext.roleCode());
    }
    public List<Map<String,Object>> history(long uid) {
        String sql="SELECT h.id,h.club_id clubId,c.club_name clubName,h.old_id oldId,o.real_name oldName,"+
            "h.new_id newId,n.real_name newName,h.reason,h.status,h.remark,h.created_at createdAt,h.confirmed_at confirmedAt,"+
            "h.reviewed_at reviewedAt,r.real_name reviewer FROM t_handover h JOIN t_club c ON c.club_id=h.club_id "+
            "JOIN t_user o ON h.old_id=o.user_id JOIN t_user n ON h.new_id=n.user_id LEFT JOIN t_user r ON h.reviewer_id=r.user_id ";
        String order=" ORDER BY h.id DESC";
        return admin()?db.queryForList(sql+"WHERE h.confirmed_at IS NOT NULL"+order)
                :db.queryForList(sql+"WHERE h.new_id=? OR h.old_id=?"+order,uid,uid);
    }
    private Club leader(long clubId,long uid) {
        Club club=clubs.lockClub(clubId);
        if(club==null || club.getStatus()!=1 || club.getLeaderId()!=uid)
            throw BizException.forbidden("仅在任社长可操作已成立社团");
        return club;
    }
    public List<Map<String,Object>> candidates(long club,long uid) {
        leader(club,uid);
        return db.queryForList("SELECT u.user_id userId,u.real_name realName,RIGHT(u.student_no,4) suffix "+
            "FROM t_membership m JOIN t_user u ON u.user_id=m.user_id "+
            "WHERE m.club_id=? AND m.status=1 AND u.status=1 AND u.user_id<>? "+
            "AND u.role_code IN ('STUDENT','LEADER') ORDER BY m.joined_at",club,uid);
    }
    private void eligible(long club,long old,long next) {
        if(old==next || db.queryForList("SELECT u.user_id FROM t_user u JOIN t_membership m ON u.user_id=m.user_id "+
                "WHERE m.club_id=? AND u.user_id=? AND u.status=1 AND m.status=1 "+
                "AND u.role_code IN ('STUDENT','LEADER') FOR UPDATE",club,next).isEmpty())
            throw BizException.conflict("接任人须为本社团其他在校正式成员");
        if(!db.queryForList("SELECT dissolve_id FROM t_club_dissolve WHERE club_id=? AND status IN (0,1) FOR UPDATE",club).isEmpty())
            throw BizException.conflict("解散流程尚未结束，不能换届");
    }
    @Transactional
    public void apply(long club,long uid,long next,String reason) {
        Club c=leader(club,uid);
        eligible(club,uid,next);
        if(!db.queryForList("SELECT id FROM t_handover WHERE club_id=? AND active=1 FOR UPDATE",club).isEmpty())
            throw BizException.conflict("已有未完成的换届申请");
        db.update("INSERT INTO t_handover(club_id,old_id,new_id,reason) VALUES(?,?,?,?)",club,uid,next,reason);
        msg.send(next,"CLUB","收到换届邀请",c.getClubName()+" 邀请你接任社长。"+reason,"/handover");
    }
    @Transactional
    public void decide(long id, long uid,String action,AuditDTO dto) {
        List<Map<String,Object>> rows=db.queryForList("SELECT * FROM t_handover WHERE id=? FOR UPDATE",id);
        if(rows.isEmpty()) throw BizException.notFound("换届记录不存在");
        Map<String,Object> r=rows.get(0);
        long old=((Number)r.get("old_id")).longValue(), next=((Number)r.get("new_id")).longValue();
        long club=((Number)r.get("club_id")).longValue();
        int status=((Number)r.get("status")).intValue();
        boolean accept=dto.getResult()==1;
        if(dto.isRejectWithoutReason()) throw BizException.badRequest("请填写拒绝原因");
        if(status>1) throw BizException.conflict("换届流程已经结束");
        String name=leader(club,old).getClubName();
        if("withdraw".equals(action) && old==uid) {
            db.update("UPDATE t_handover SET status=4 WHERE id=?",id);
            msg.send(next,"CLUB","换届申请已撤回",name,"/handover");
        } else if("confirm".equals(action) && next==uid && status==0) {
            if(accept) eligible(club,old,next);
            db.update("UPDATE t_handover SET status=?,confirmed_at=NOW(),remark=? WHERE id=?",accept?1:3,dto.getRemark(),id);
            msg.send(old,"CLUB",accept?"接任人已确认":"接任人已拒绝",name+(accept?"，等待社联审批":"，"+dto.getRemark()),"/handover");
            if(accept) msg.admins("换届申请待审批",name,"/handover");
        } else if("audit".equals(action) && admin() && status==1 && uid!=old && uid!=next) {
            if(accept) {
                eligible(club,old,next);
                db.update("UPDATE t_club SET leader_id=? WHERE club_id=?",next,club);
                db.update("UPDATE t_membership SET member_role='MEMBER' WHERE club_id=? AND user_id=?",club,old);
                db.update("UPDATE t_membership SET member_role='LEADER' WHERE club_id=? AND user_id=?",club,next);
                db.update("UPDATE t_user SET role_code='LEADER' WHERE user_id=?",next);
                db.update("UPDATE t_user SET role_code='STUDENT' WHERE user_id=? AND role_code='LEADER' "+
                        "AND NOT EXISTS(SELECT 1 FROM t_club WHERE leader_id=? AND status IN (0,1,3))",old,old);
                db.update("UPDATE t_venue_application v JOIN t_activity a ON a.activity_id=v.activity_id "+
                        "SET v.applicant_id=? WHERE a.club_id=? AND v.status IN (0,1) AND a.end_time>NOW()",next,club);
            }
            db.update("UPDATE t_handover SET status=?,reviewer_id=?,remark=?,reviewed_at=NOW() WHERE id=?",accept?2:3,uid,dto.getRemark(),id);
            for(long recipient:new long[]{old,next}) msg.result(recipient,"CLUB",name+"换届",accept,dto.getRemark(),"/handover");
        } else throw BizException.forbidden("无权操作或当前步骤已完成");
        db.update("INSERT INTO t_audit_log(biz_type,biz_id,auditor_id,result,remark,created_at) VALUES('HANDOVER',?,?,?,?,NOW())",
                id,uid,dto.getResult(),action.equals("withdraw")?"撤回":dto.getRemark());
    }
}
