package com.club.service;

import com.club.common.BizException;
import com.club.entity.Activity;
import com.club.mapper.ActivityMapper;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.LocalDateTime;
import java.util.*;

@Service
public class ReviewService {
    private final ActivityService activities;
    private final ActivityMapper mapper;
    private final JdbcTemplate db;
    public ReviewService(ActivityService activities,ActivityMapper mapper,JdbcTemplate db) {
        this.activities=activities; this.mapper=mapper; this.db=db;
    }
    private boolean eligible(Activity a,long uid) {
        return a.getStatus()!=4 && a.getStatus()!=0 && !LocalDateTime.now().isBefore(a.getEndTime())
            && db.queryForObject("SELECT COUNT(*) FROM t_registration WHERE activity_id=? AND user_id=? AND status=1",
                Integer.class,a.getActivityId(),uid)>0;
    }
    public Map<String,Object> list(long id,long uid) {
        Activity a=mapper.selectById(id);
        activities.requireVisible(a,uid);
        Map<String,Object> m=db.queryForMap("SELECT COUNT(*) total,ROUND(AVG(score),1) average,"+
            "ROUND(100*AVG(score>=4),1) satisfaction,COUNT(IF(user_id=?,1,NULL)) mine FROM t_review WHERE activity_id=?",uid,id);
        m.put("canReview",eligible(a,uid) && ((Number)m.get("mine")).intValue()==0);
        m.put("rows",db.queryForList("SELECT id,score,content,created_at createdAt,user_id=? mine FROM t_review "+
                "WHERE activity_id=? ORDER BY id DESC",uid,id));
        return m;
    }
    @Transactional
    public void add(long id,long uid,int score,String content) {
        Activity a=mapper.lock(id);
        activities.requireVisible(a,uid);
        if(!eligible(a,uid)) throw BizException.forbidden("仅已签到的参加者可在活动结束后评价");
        if(db.update("INSERT INTO t_review(activity_id,user_id,score,content) SELECT ?,?,?,? "+
            "WHERE NOT EXISTS(SELECT 1 FROM t_review WHERE activity_id=? AND user_id=?)",id,uid,score,content,id,uid)==0)
            throw BizException.conflict("已提交评价");
    }
}
