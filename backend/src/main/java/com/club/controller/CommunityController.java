package com.club.controller;

import com.club.common.Result;
import com.club.dto.AuditDTO;
import com.club.security.UserContext;
import com.club.service.*;
import org.springframework.web.bind.annotation.*;
import java.util.*;
import javax.validation.Valid;
import javax.validation.constraints.*;

@RestController
@RequestMapping("/api")
public class CommunityController {
    private final MessageService messages;
    private final HandoverService handovers;
    private final ReviewService reviews;
    public CommunityController(MessageService messages,HandoverService handovers, ReviewService reviews) {
        this.messages=messages; this.handovers=handovers; this.reviews=reviews;
    }
    private long uid() { return UserContext.require().getUserId(); }
    @GetMapping("/messages/unread")
    public Result<Object> unread() {
        Map<String,Object> data=new HashMap<>();
        data.put("unread",messages.unread(uid())); data.put("roleCode",UserContext.roleCode());
        return Result.ok(data);
    }
    @GetMapping("/messages")
    public Result<Object> list(@RequestParam(defaultValue="false") boolean unread,@RequestParam(defaultValue="1") int page) {
        return Result.ok(messages.list(uid(),unread,page));
    }
    @PostMapping("/messages/read-all")
    public Result<Void> readAll(){ messages.mark(uid(),null); return Result.ok(null); }
    @PostMapping("/messages/{id}/read")
    public Result<Void> read(@PathVariable long id){ messages.mark(uid(),id); return Result.ok(null); }
    @GetMapping("/handovers")
    public Result<Object> history(){ return Result.ok(handovers.history(uid())); }
    @GetMapping("/handovers/candidates")
    public Result<Object> candidates(@RequestParam long clubId){return Result.ok(handovers.candidates(clubId,uid()));}
    public static class Proposal {
        @NotNull public Long clubId;
        @NotNull public Long newId;
        @NotBlank @Size(max=200) public String reason;
    }
    @PostMapping("/handovers")
    public Result<Void> start(@RequestBody @Valid Proposal dto) {
        handovers.apply(dto.clubId,uid(),dto.newId,dto.reason.trim());
        return Result.ok(null);
    }
    @PostMapping("/handovers/{id}/{action}")
    public Result<Void> decide(@PathVariable long id,@PathVariable String action,@Valid @RequestBody AuditDTO dto) {
        handovers.decide(id,uid(),action,dto); return Result.ok(null);
    }
    public static class Review {
        @NotNull @Min(1) @Max(5) public Integer score;
        @NotBlank @Size(max=500) public String content;
    }
    @GetMapping("/activities/{id}/reviews")
    public Result<Object> reviews(@PathVariable long id) {return Result.ok(reviews.list(id,uid()));}
    @PostMapping("/activities/{id}/reviews")
    public Result<Void> rate(@PathVariable long id,@Valid @RequestBody Review dto) {
        reviews.add(id,uid(),dto.score,dto.content.trim()); return Result.ok(null);
    }
}
