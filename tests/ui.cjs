// 仅在独立的新演示库上运行，会更改报名、评价及负责人。
if (!process.argv.includes('--demo')) throw new Error('请确认当前后端使用独立测试库后传入 --demo')
const { chromium } = require('playwright')
const path = require('node:path')
const origin = 'http://127.0.0.1:' + (process.env.TEST_PORT || 8080)

let browser
let errors = []
async function run() {
  browser = await chromium.launch({
    channel: process.env.TEST_BROWSER || 'msedge',
    headless: true,
    args: ['--disable-gpu', '--disable-background-networking', '--no-first-run'],
  })
  async function login(uid) {
    const page = await browser.newPage({ viewport: { width: 1250, height: 800 } })
    page.setDefaultTimeout(7000)
    page.on('pageerror', (e) => errors.push([page.url(), e.message]))
    page.on('console', (m) => {
      if (m.type() === 'error') errors.push([page.url(), m.text().slice(0, 110)])
    })
    page.on('response', async (r) => {
      if (r.status() >= 400) errors.push([r.status(), r.url()])
      if (r.url().includes('/api/')) {
        try {
          let j = await r.json()
          if (j.code !== 0) errors.push([r.url(), j.message])
        } catch {}
      }
    })
    await page.goto(origin + '/login')
    await page
      .locator('input')
      .nth(0)
      .fill('2026000' + uid)
    await page.locator('input').nth(1).fill('123456')
    await page.locator('.login-btn').click()
    await page.waitForURL('**/clubList')
    return page
  }
  async function open(p, route, shot = '') {
    await p.goto(origin + '/' + route)
    await p.waitForLoadState('networkidle')
    if (shot && process.env.TEST_SCREENSHOTS)
      await p.screenshot({ path: path.join(__dirname, shot + '.png') })
    console.log(route, (await p.locator('body').innerText()).slice(0, 80).replaceAll('\n', ' '))
  }
  const home = await browser.newPage()
  await home.goto(origin + '/')
  await home.locator('.brand').waitFor()
  await home.close()
  const student = await login(5)
  await student.setViewportSize({ width: 390, height: 844 })
  await open(student, 'messages', 'messages')
  if (await student.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1))
    throw Error('消息页超出手机宽度')
  await student.setViewportSize({ width: 1250, height: 800 })
  await student.getByText('全部标为已读').click()
  await open(student, 'myRegistrations', 'mine')
  await student.getByText('去评价').first().click()
  await student.locator('.review-form textarea').fill('感谢组织，实践环节很有收获。')
  await student.locator('.review-form .el-rate__item').nth(4).click()
  await student.getByText('提交评价').click()
  await student.getByText('你已提交本场评价。').waitFor()
  await open(student, 'activityDetail?id=5', 'review')
  const a = await login(8)
  await open(a, 'activityDetail?id=1')
  await a.getByText('满员，加入候补').click()
  await a.getByText('知道了').click()
  await a.getByText('当前排位第 2 位', { exact: true }).waitFor()
  const leader = await login(3)
  for (const route of [
    'clubList',
    'activityList',
    'managedActivities',
    'venueApply',
    'memberAudit',
    'checkIn',
    'members',
    'activityCreate',
    'myClubs',
    'clubCreate',
    'clubDissolve',
    'notice',
    'clubDetail?id=1',
  ])
    await open(leader, route, route === 'clubList' ? 'list' : '')
  await open(leader, 'handover', 'hand')
  await leader.locator('.el-select').nth(1).click()
  await leader.locator('.el-select-dropdown__item:visible').first().click()
  await leader.locator('textarea').fill('毕业交接')
  await leader.getByText('发送接任邀请').click()
  await leader.getByText('等待接任确认').waitFor()
  await open(student, 'handover')
  await student.getByText('确认接任', { exact: true }).click()
  await student.locator('.el-message-box__btns button').last().click()
  await student.getByText('等待社联审批', { exact: true }).waitFor()
  const admin = await login(2)
  for (const route of ['stats', 'applyList', 'leaderApply', 'handover'])
    await open(admin, route, route === 'stats' ? 'stats' : '')
  await admin.getByText('审批通过', { exact: true }).click()
  await admin.locator('.el-message-box__btns button').last().click()
  await admin.getByText('已完成', { exact: true }).waitFor()
  await open(student, 'myClubs')
  await student.getByText('负责人换届', { exact: true }).waitFor()
  await student.locator('.profile').click()
  await student.getByText('退出登录', { exact: true }).click()
  await student.waitForURL('**/login')
  if (await student.evaluate(() => localStorage.getItem('token'))) throw Error('退出后会话未清除')
  if (errors.length) throw new Error('browser reported errors')
  console.log('PASS UI')
}
run()
  .catch((e) => {
    console.error(e)
    process.exitCode = 1
  })
  .finally(async () => {
    console.log(errors)
    await browser?.close()
  })
