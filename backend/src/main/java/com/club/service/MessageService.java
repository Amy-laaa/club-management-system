package com.club.service;

import com.club.common.BizException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import java.util.*;

@Service
public class MessageService {
    private final JdbcTemplate db;
    public MessageService(JdbcTemplate db) { this.db=db; }

    public void send(long user, String category, String title, String content, String link) {
        db.update("INSERT INTO t_message(user_id,category,title,content,link) VALUES(?,?,?,?,?)",
                user,category,title,content,link);
    }
    public void admins(String title, String content, String link) {
        db.update("INSERT INTO t_message(user_id,category,title,content,link) "+
                "SELECT user_id,'CLUB',?,?,? FROM t_user WHERE role_code IN ('SYS_ADMIN','UNION_ADMIN') AND status=1",
                title,content,link);
    }
    public void result(long user,String type,String subject, boolean pass,String remark,String link) {
        send(user,type,subject+(pass?"已通过":"已驳回"),
                remark==null||remark.trim().isEmpty()?"可打开详情查看最新状态。":remark,link);
    }
    public void notifyParticipants(long id,String title) {
        db.update("INSERT INTO t_message(user_id,category,title,content,link) "+
                "SELECT user_id,'ACTIVITY','活动已取消',?,'/myRegistrations' FROM t_registration "+
                "WHERE activity_id=? AND status IN (0,1,3)",title,id);
    }
    @Scheduled(fixedDelay=60000, initialDelay=5000)
    public void remind() {
        db.update("INSERT INTO t_message(user_id,category,title,content,link,reminder_key) "+
            "SELECT r.user_id,'ACTIVITY','活动即将开始',CONCAT(a.title,' · ',DATE_FORMAT(a.start_time,'%m月%d日 %H:%i'),' · ',a.location),"+
            "CONCAT('/activityDetail?id=',a.activity_id),CONCAT('start-',r.reg_id,'-',r.voucher_code) "+
            "FROM t_activity a JOIN t_registration r ON a.activity_id=r.activity_id "+
            "WHERE a.status=1 AND r.status=0 AND a.start_time>NOW() AND a.start_time<=NOW()+INTERVAL 1 HOUR "+
            "AND NOT EXISTS(SELECT 1 FROM t_message m WHERE m.user_id=r.user_id AND m.reminder_key=CONCAT('start-',r.reg_id,'-',r.voucher_code)) "+
            "ON DUPLICATE KEY UPDATE reminder_key=t_message.reminder_key");
    }
    public int unread(long id) {
        return db.queryForObject("SELECT COUNT(*) FROM t_message WHERE user_id=? AND read_at IS NULL",Integer.class,id);
    }
    public Map<String,Object> list(long id,boolean unread,int page) {
        String where=" FROM t_message WHERE user_id=?"+(unread?" AND read_at IS NULL":"");
        Map<String,Object> m=new HashMap<>();
        m.put("total",db.queryForObject("SELECT COUNT(*)"+where,Integer.class,id));
        m.put("rows",db.queryForList("SELECT id,category,title,content,link,read_at AS readAt,created_at AS createdAt"+
                where+" ORDER BY id DESC LIMIT 15 OFFSET ?",id,15L*Math.max(0L,page-1L)));
        return m;
    }
    public void mark(long user,Long id) {
        if(id==null) db.update("UPDATE t_message SET read_at=NOW() WHERE user_id=? AND read_at IS NULL",user);
        else if(db.update("UPDATE t_message SET read_at=COALESCE(read_at,NOW()) WHERE id=? AND user_id=?",id,user)==0
                && db.queryForObject("SELECT COUNT(*) FROM t_message WHERE id=? AND user_id=?",Integer.class,id,user)==0)
            throw BizException.notFound("消息不存在");
    }
}
