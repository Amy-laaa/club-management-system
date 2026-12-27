package com.club.service;

import com.club.common.BizException;
import com.club.entity.*;
import com.club.mapper.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import java.time.*;

@Service
public class BookingService {
    private final JdbcTemplate db;
    private final VenueMapper venues;
    private final VenueApplicationMapper bookings;
    private final ActivityMapper activities;
    private final ClubMapper clubs;
    public BookingService(JdbcTemplate db,VenueMapper venues,VenueApplicationMapper bookings,ActivityMapper activities,ClubMapper clubs) {
        this.db=db; this.venues=venues; this.bookings=bookings; this.activities=activities; this.clubs=clubs;
    }
    private void match(Activity activity,Venue v,LocalDate date,String slot) {
        if(v==null || v.getStatus()!=1 || activity.getCapacity()>v.getCapacity())
            throw BizException.conflict("场地不可用或容量不足");
        LocalDateTime from=date.atTime(LocalTime.parse(slot.substring(0,5)));
        LocalDateTime to=date.atTime(LocalTime.parse(slot.substring(6)));
        if(activity.getStartTime().isBefore(from)||activity.getEndTime().isAfter(to))
            throw BizException.conflict("活动时间必须在所申请的时段内");
        if(activity.getStatus()==3 || activity.getStatus()==4 || !activity.getStartTime().isAfter(LocalDateTime.now()))
            throw BizException.conflict("只能为尚未开始的有效活动预约场地");
    }
    public void validateApproved(Activity a,Long uid) {
        VenueApplication b=bookings.lock(a.getVenueAppId());
        if(b==null || b.getStatus()!=1 || !b.getApplicantId().equals(uid) || b.getActivityId()!=null)
            throw BizException.conflict("请选择本人已通过且未绑定的预约");
        Venue v=venues.selectById(b.getVenueId());
        match(a,v,b.getUseDate(),b.getTimeSlot());
        a.setLocation(v.getVenueName());
    }
    public void validateActivity(Long id,Long uid,Venue v,LocalDate date,String slot) {
        Activity a=activities.lock(id);
        if(a==null || !clubs.selectById(a.getClubId()).getLeaderId().equals(uid))
            throw BizException.forbidden("请选择自己负责的活动");
        if(a.getVenueAppId()!=null) throw BizException.conflict("该活动已绑定场地");
        match(a,v,date,slot);
    }
    public void bind(Long appId,Long id) {
        if(db.update("UPDATE t_venue_application SET activity_id=? WHERE app_id=? AND status=1 AND activity_id IS NULL",id,appId)!=1)
            throw BizException.conflict("预约已被使用");
    }
    public void approve(VenueApplication b) {
        Venue venue=venues.selectById(b.getVenueId());
        if(venue==null || venue.getStatus()!=1 || !b.getUseDate().atTime(LocalTime.parse(b.getTimeSlot().substring(6))).isAfter(LocalDateTime.now()))
            throw BizException.conflict("场地已停用或时段已过");
        if(b.getActivityId()==null) return;
        validateActivity(b.getActivityId(),b.getApplicantId(),venue,b.getUseDate(),b.getTimeSlot());
        db.update("UPDATE t_activity SET venue_app_id=?,location=? WHERE activity_id=?",b.getAppId(),venue.getVenueName(),b.getActivityId());
    }
    public void release(Long id) {
        db.update("UPDATE t_venue_application SET status=3 WHERE activity_id=? AND status IN (0,1)",id);
    }

    public void lockActivity(Long id) {
        if(activities.lock(id)==null) throw BizException.notFound("活动不存在");
    }
}
