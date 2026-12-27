<script setup>
import { ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import request from '../api/request'
import { cancelActivity } from '../api/activity'
const rows = ref([])
const labels = ['待审核', '已发布', '进行中', '已结束', '已取消或驳回']
async function load() {
  rows.value = await request.get('/club/managed-activities')
}
async function cancel(a) {
  try {
    await ElMessageBox.confirm(
      '取消后将通知参加者并释放关联预约。确定取消“' + a.title + '”？',
      '取消活动',
      { type: 'warning' },
    )
  } catch {
    return
  }
  await cancelActivity(a.activityId)
  ElMessage.success('活动已取消')
  await load()
}
onMounted(load)
</script>
<template>
  <main class="hub">
    <div class="page-head">
      <h1>管理活动</h1>
      <div>
        <el-button @click="$router.push('/venueApply')">预约场地</el-button>
        <el-button type="primary" @click="$router.push('/activityCreate')">发布活动</el-button>
      </div>
    </div>
    <section class="sheet">
      <ul class="stream">
        <li v-for="a in rows" :key="a.activityId">
          <div class="action-line">
            <strong
              >{{ a.title }}　<el-tag>{{ labels[a.status] }}</el-tag></strong
            >
            <span class="stamp">{{ a.startTime.replace('T', ' ').slice(0, 16) }}　{{ a.location }}</span>
          </div>
          <div class="action-line">
            <span class="subtle"
              >名额 {{ a.capacity }} 人　{{ a.venueAppId ? '已关联场地申请' : '' }}</span
            >
            <div>
              <el-button v-if="[1, 2].includes(a.status)" type="danger" link @click="cancel(a)"
                >取消活动</el-button
              >
              <el-button
                v-if="[1, 2, 3].includes(a.status)"
                @click="$router.push('/checkIn?id=' + a.activityId)"
                >名单与签到</el-button
              >
              <el-button @click="$router.push('/activityDetail?id=' + a.activityId)">{{
                a.status === 3 ? '查看评价' : '详情'
              }}</el-button>
            </div>
          </div>
        </li>
      </ul>
      <el-empty v-if="!rows.length" description="尚未发布活动" />
    </section>
  </main>
</template>
