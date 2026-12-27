"""仅在新导入演示数据的独立测试库运行。会写入数据，改变社团负责人。"""
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from urllib.request import Request, urlopen
from urllib.error import HTTPError
import argparse
import json

args = argparse.ArgumentParser()
args.add_argument('--port', type=int, default=8080)
args.add_argument('--demo', action='store_true', required=True, help='确认服务接入独立演示库')
base = 'http://127.0.0.1:%d/api' % args.parse_args().port
tokens = {}

def call(path, uid=None, data=None, expect=0):
    headers = {'Content-Type':'application/json'}
    if uid:
        headers['Authorization'] = 'Bearer ' + tokens[uid]
    body = None if data is None else json.dumps(data).encode()
    try:
        response = urlopen(Request(base + path, data=body, headers=headers), timeout=20)
    except HTTPError as exc:
        response = exc
    result = json.load(response)
    assert result['code'] == expect, (path,uid,result.get('code'),result.get('message'))
    return result.get('data')

def login(uid, account, password):
    tokens[uid] = call('/auth/login',data=dict(account=account,password=password))['token']

for uid in range(2,9):
    login(uid, str(20260000+uid),'123456')
yes = dict(result=1, remark='同意')
no = dict(result=0, remark='请补充材料')
def mine(uid, aid):
    return next(r for r in call('/activities/mine-registrations',uid) if r['activityId']==aid)
def activity(uid, aid, op, body=None, code=0):
    return call('/activities/%d/%s'%(aid,op),uid,body or {},code)

assert call('/activities/1',5)['signupOpen']
assert not call('/activities?actType=0')['rows']
assert len(call('/activities?actType=0',5)['rows'])==1
call('/activities/6',6,expect=403)
activity(6,6,'signup',code=403)
assert mine(7,1)['position']==1 and not mine(7,1)['voucherCode']
assert activity(8,1,'signup')['position']==2
activity(7,1,'cancel-signup')
assert activity(7,1,'signup')['position']==2
activity(6,1,'cancel-signup')
assert mine(8,1)['status']==0 and mine(7,1)['position']==1
assert call('/activities/1',7)['activity']['remain']==0
assert any('候补成功' in m['title'] for m in call('/messages',8)['rows'])
activity(8,1,'signup',code=409)
activity(7,1,'cancel-signup')
activity(8,1,'cancel-signup')
assert call('/activities/1',8)['activity']['remain']==1
print('PASS 候补排序、退出重排、递补、满额与成员可见性')

mid=call('/messages',5)['rows'][0]['id']
call('/messages/%d/read'%mid,6,{},404)
call('/messages/%d/read'%mid,5,{})
call('/messages/read-all',5,{})
assert call('/messages/unread',5)['unread']==0
voucher=mine(5,2)['voucherCode']
activity(4,2,'checkin',dict(voucherCode=voucher))
activity(4,2,'checkin',dict(voucherCode=voucher),409)
review=dict(score=5,content='动手实践很有帮助')
activity(5,2,'reviews',review,403)
activity(6,5,'reviews',review,403)
activity(5,5,'reviews',dict(score=0,content='反馈'),400)
activity(5,5,'reviews',review)
activity(5,5,'reviews',review,409)
summary=call('/activities/5/reviews',6)
assert summary['average']==5 and summary['satisfaction']==100 and not summary['canReview']
assert 'userId' not in summary['rows'][0]
stats=call('/admin/stats',2)['activityStats']
assert stats['registered']==2 and stats['attendance']==0.5 and stats['avgSignupRate']==0.1 and stats['utilization']==0.05
print('PASS 消息归属与已读、重复签到、评价资格与统计')

audit='/club/memberships/4/audit'
call(audit,3,no)
assert next(r for r in call('/memberships/mine',6) if r['membershipId']==4)['reviewRemark']==no['remark']
call('/clubs/1/applications',6,dict(applyReason='补充材料'))
call(audit,3,yes)
assert len(call('/memberships/4/history',6))==2
activity(6,6,'signup')
call('/admin/clubs/3/audit',2,no)
assert call('/clubs/3',4)['status']==3
call('/clubs/3/resubmit',4,dict(clubName='羽毛球社',category='体育'))
call('/admin/clubs/3/audit',2,yes)
assert call('/clubs/3')['status']==1
print('PASS 入社驳回、重提、历史审批、建团驳回及修改')

day=(date.today()+timedelta(days=7)).isoformat()
app=dict(venueId=3,useDate=day,timeSlot='14:00-16:00',purpose='技术分享')
venue='/venues/applications'
call(venue,3,dict(app,timeSlot='14:30-16:00'),400)
for _ in range(2):
    aid=call(venue,3,app)['appId']
    call('/admin/venue-applications/%s/audit'%aid,2,no)
aid=call(venue,3,app)['appId']
call(venue,4,app,409)
call('/admin/venue-applications/%s/audit'%aid,2,yes)
payload=dict(clubId=1,title='技术交流会',actType=1,startTime=day+'T14:00:00',
             endTime=day+'T15:00:00',signupDeadline=day+'T12:00:00',
             location='教学楼',capacity=2,venueAppId=aid)
call('/activities',3,dict(payload,capacity=200),409)
new=call('/activities',3,payload)['activityId']
call('/admin/activities/%d/audit'%new,2,yes)
activity(6,new,'signup')
activity(3,new,'cancel')
assert mine(6,new)['status']==2
other=call(venue,4,app)['appId']
call(venue+'/%d/release'%other,4,{})
print('PASS 标准时段、连续驳回、申请冲突、容量、取消活动和释放场地')

race=call('/activities',3,dict(payload,title='并发验证',venueAppId=None))['activityId']
call('/admin/activities/%d/audit'%race,2,yes)
def setup(i):
    account=str(70900000+i)
    pwd='DemoTest2026'
    call('/auth/register',data=dict(studentNo=account,mobile=str(13990000000+i),realName='测试'+str(i),password=pwd))
    login(i,account,pwd)
with ThreadPoolExecutor(max_workers=20) as pool:
    users=list(range(101,121))
    list(pool.map(setup,users))
    results=list(pool.map(lambda u:activity(u,race,'signup'),users))
    enrolled=[u for u,r in zip(users,results) if not r['waiting']]
    assert len(enrolled)==2
    def cancel(i):
        try:
            activity(enrolled[0],race,'cancel-signup')
            return 0
        except AssertionError as err:
            assert err.args[0][2]==409, err
            return 409
    assert sorted(pool.map(cancel,range(2)))==[0,409]
d=call('/activities/%d'%race,6)
assert d['registeredCount']==2 and d['waitingCount']==17 and d['activity']['remain']==0
print('PASS 20 人并发抢 2 个名额、同一报名并发取消只递补 1 人')

proposal=dict(clubId=1,newId=5,reason='学年换届')
call('/handovers',3,dict(proposal,newId=8),409)
for action in ['withdraw','refuse','reject','approve']:
    call('/handovers',3,proposal)
    row=call('/handovers',5)[0]
    path='/handovers/%d/'%row['id']
    call('/handovers',3,proposal,409)
    if action=='withdraw':
        call(path+'withdraw',3,yes)
        continue
    call('/clubs/1/dissolve/apply',3,dict(reason='换届中'),409)
    call(path+'confirm',6,yes,403)
    call(path+'confirm',5,no if action=='refuse' else yes)
    if action=='refuse': continue
    call(path+'audit',3,yes,403)
    call(path+'audit',2,no if action=='reject' else yes)
    call(path+'audit',2,yes,409)
assert call('/clubs/1')['leaderId']==5
assert call('/messages/unread',3)['roleCode']=='STUDENT'
assert call('/messages/unread',5)['roleCode']=='LEADER'
call('/clubs/1/members',3,expect=403)
members=call('/clubs/1/members',5)['rows']
assert [m['userId'] for m in members if m['memberRole']=='LEADER']==[5]
print('PASS 换届撤回、拒绝、驳回、通过、原会话权限切换')

# 换届以后旧负责人不再拥有该社团的管理权。
call('/notices',3,dict(clubId=1,title='旧负责人',content='权限验证'),403)
call('/notices',5,dict(clubId=1,title='交接完成',content='本学期社长已换届'))
call('/notices',4,dict(clubId=3,title='羽毛球招新',content='新学期见'))
assert call('/notices?scope=0&clubId=3',4)['total']==1
call('/clubs/1/dissolve/apply',5,dict(reason='验证活动阻止提前注销'))
req=call('/clubs/1/dissolve',5)
call('/admin/dissolves/%s/review'%req['dissolveId'],2,yes)
call('/clubs/1/dissolve/execute',5,{},409)
call('/clubs/3/dissolve/apply',4,dict(reason='测试注销'))
req=call('/clubs/3/dissolve',4)
call('/admin/dissolves/%s/review'%req['dissolveId'],2,yes)
call('/clubs/3/dissolve/execute',4,{})
assert not any(c['clubId']==3 for c in call('/clubs')['rows'])
print('PASS 换届后管理权限、多社团公告、注销保护与执行')

def occupy(uid):
    try:
        return call(venue,uid,app)['appId']
    except AssertionError as err:
        assert err.args[0][2]==409,err
        return None
with ThreadPoolExecutor(max_workers=2) as pool:
    occupied=list(pool.map(occupy,[4,5]))
    assert sum(v is not None for v in occupied)==1
print('PASS 两名负责人同时预约同一场地仅一单成功')
