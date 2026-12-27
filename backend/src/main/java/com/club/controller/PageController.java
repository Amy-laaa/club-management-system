package com.club.controller;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/** 可执行包中的 Vue History 前端路由，保留独立 API 命名空间。 */
@Controller
public class PageController {
    @GetMapping({"/messages",
            "/handover",
            "/managedActivities",
            "/login",
            "/register",
            "/clubList",
            "/clubDetail",
            "/activityList",
            "/activityDetail",
            "/myRegistrations",
            "/myClubs",
            "/members",
            "/memberAudit",
            "/leaderApply",
            "/clubDissolve",
            "/clubCreate",
            "/activityCreate",
            "/venueApply",
            "/applyList",
            "/checkIn",
            "/notice",
            "/stats"})
    public String page(){ return "forward:/index.html"; }
}
