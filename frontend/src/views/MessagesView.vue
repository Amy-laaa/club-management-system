<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import request from '../api/request'
const router = useRouter()
const page = ref(1),
  unread = ref(false),
  total = ref(0),
  rows = ref([]),
  busy = ref(false)
const labels = { ACTIVITY: '活动', CLUB: '社团', VENUE: '场地' }
const sync = () => window.dispatchEvent(new Event('inbox-changed'))
function resetPage() {
  page.value = 1
  load()
}
async function load() {
  busy.value = true
  sync()
  try {
    const data = await request.get('/messages', { params: { unread: unread.value, page: page.value } })
    rows.value = data.rows
    total.value = data.total
    if (!rows.value.length && page.value > 1) {
      page.value--
      await load()
    }
  } catch {
    rows.value = []
    total.value = 0
  } finally {
    busy.value = false
  }
}
async function mark(m, open = false) {
  if (!m || !m.readAt) {
    await request.post(m ? '/messages/' + m.id + '/read' : '/messages/read-all')
  }
  if (open && /^\/(?!\/)/.test(m.link)) await router.push(m.link)
  else await load()
}
onMounted(load)
</script>
<template>
  <main class="hub">
    <div class="page-head">
      <div>
        <h1>个人消息中心</h1>
        <p class="subtle">查看审批进度、活动提醒和换届邀请。</p>
      </div>
      <el-button @click="mark(null)" :disabled="!total">全部标为已读</el-button>
    </div>
    <section class="sheet" v-loading="busy">
      <div class="action-line">
        <el-radio-group
          v-model="unread"
          @change="resetPage"
          ><el-radio-button :value="false">全部消息</el-radio-button
          ><el-radio-button :value="true">仅未读</el-radio-button></el-radio-group
        >
        <el-button link @click="load">刷新</el-button>
      </div>
      <ul class="stream">
        <li v-for="m in rows" :key="m.id">
          <div class="action-line">
            <strong
              ><el-tag size="small" :type="m.readAt ? 'info' : 'primary'">{{
                labels[m.category]
              }}</el-tag>
              {{ m.title }}</strong
            >
            <span class="stamp">{{ m.createdAt.replace('T', ' ').slice(0, 16) }}</span>
          </div>
          <p>{{ m.content }}</p>
          <div class="action-line">
            <span class="subtle">{{ m.readAt ? '已读' : '● 未读' }}</span>
            <div>
              <el-button v-if="!m.readAt" link @click="mark(m)">标为已读</el-button
              ><el-button link type="primary" @click="mark(m, true)">查看详情 →</el-button>
            </div>
          </div>
        </li>
      </ul>
      <el-empty v-if="!busy && !total" :description="unread ? '未读消息已处理完毕' : '暂时没有新消息'" />
      <el-pagination
        v-if="total > 15"
        v-model:current-page="page"
        :page-size="15"
        :total="total"
        layout="prev, pager, next"
        @current-change="load"
      />
    </section>
  </main>
</template>
