<script setup>
import { computed, ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import request from '../api/request'
import { useUserStore } from '../stores/user'
const me = useUserStore()
const admin = computed(() => ['SYS_ADMIN', 'UNION_ADMIN'].includes(me.role))
const clubs = ref([]),
  members = ref([]),
  rows = ref([]),
  saving = ref(false)
const clubId = ref(null),
  newId = ref(null),
  reason = ref('')
const openRequest = computed(() => rows.value.some((r) => r.clubId === clubId.value && r.status < 2))
const status = ['等待接任确认', '等待社联审批', '已完成', '已拒绝', '已撤回']
async function candidates() {
  newId.value = null
  members.value = []
  if (clubId.value)
    members.value = await request.get('/handovers/candidates', { params: { clubId: clubId.value } })
}
async function load() {
  rows.value = await request.get('/handovers')
  if (me.role !== 'LEADER') return
  clubs.value = (await request.get('/memberships/mine')).filter(
    (m) => m.memberRole === 'LEADER' && m.status === 1 && m.clubStatus === 1,
  )
  clubId.value = clubs.value[0]?.clubId
  await candidates()
}
async function submit() {
  saving.value = true
  try {
    await request.post('/handovers', {
      clubId: clubId.value,
      newId: newId.value,
      reason: reason.value.trim(),
    })
    reason.value = ''
    ElMessage.success('已发送接任邀请')
    await load()
  } finally {
    saving.value = false
  }
}
async function decide(row, action, result) {
  let remark = ''
  const title = { confirm: '接任确认', audit: '换届审批', withdraw: '撤回申请' }[action]
  try {
    if (!result) {
      remark = (
        await ElMessageBox.prompt('请填写原因', title, {
          inputPattern: /\S/,
          inputErrorMessage: '原因不能为空',
        })
      ).value.trim()
    } else {
      await ElMessageBox.confirm(
        row.clubName +
          ' · ' +
          (action === 'withdraw'
            ? '确认撤回换届申请？'
            : action === 'audit'
              ? '通过后立即转移社长权限，确认继续？'
              : '确认接任并提交社联审批？'),
        title,
      )
    }
  } catch {
    return
  }
  saving.value = true
  try {
    await request.post('/handovers/' + row.id + '/' + action, { result, remark })
    ElMessage.success('操作成功')
    window.dispatchEvent(new Event('inbox-changed'))
    await load()
  } finally {
    saving.value = false
  }
}
onMounted(load)
</script>
<template>
  <main class="hub" v-loading="saving">
    <div class="page-head">
      <div>
        <h1>社团负责人换届</h1>
        <p class="subtle">现任社长提名本社成员，接任人确认后交社联审批。通过后原社长保留成员身份。</p>
      </div>
      <el-button @click="load">刷新进度</el-button>
    </div>
    <section class="sheet" v-if="clubs.length">
      <h2>发起换届</h2>
      <el-form label-position="top" @submit.prevent>
        <el-form-item label="所属社团"
          ><el-select v-model="clubId" @change="candidates">
            <el-option
              v-for="c in clubs"
              :key="c.clubId"
              :label="c.clubName"
              :value="c.clubId" /></el-select
        ></el-form-item>
        <el-form-item label="拟任社长"
          ><el-select
            v-model="newId"
            filterable
            placeholder="选择一位正式成员"
            no-data-text="暂时没有合适的正式成员"
          >
            <el-option
              v-for="m in members"
              :key="m.userId"
              :label="m.realName + ' · 学号尾号 ' + m.suffix"
              :value="m.userId" /></el-select
        ></el-form-item>
        <el-form-item label="换届说明"
          ><el-input
            type="textarea"
            v-model="reason"
            maxlength="200"
            show-word-limit
            placeholder="简述负责人更换原因和交接安排"
        /></el-form-item>
        <el-alert
          v-if="openRequest"
          :closable="false"
          title="此社团已有换届申请，可在下方查看进度或撤回。"
          type="info"
        />
        <el-button v-else type="primary" :disabled="!newId || !reason.trim()" @click="submit"
          >发送接任邀请</el-button
        >
      </el-form>
    </section>
    <section class="sheet">
      <h2>{{ admin ? '社联换届审批' : '我的换届记录' }}</h2>
      <ul class="stream">
        <li v-for="r in rows" :key="r.id">
          <div class="action-line">
            <strong>{{ r.clubName }}　{{ r.oldName }} → {{ r.newName }}</strong>
            <el-tag :type="['warning', 'warning', 'success', 'danger', 'info'][r.status]">{{
              status[r.status]
            }}</el-tag>
          </div>
          <p>{{ r.reason }}</p>
          <p class="subtle" v-if="r.confirmedAt">
            接任人处理于 {{ r.confirmedAt.replace('T', ' ') }}
            <template v-if="r.reviewedAt">　审批于 {{ r.reviewedAt.replace('T', ' ') }}</template>
          </p>
          <p class="subtle" v-if="r.remark">处理意见　{{ r.remark }}</p>
          <div class="action-line">
            <span class="stamp"
              >发起于 {{ r.createdAt.replace('T', ' ') }}
              <template v-if="r.reviewer">　审批人 {{ r.reviewer }}</template></span
            >
            <span v-if="r.status === 0 && r.newId === me.userId"
              ><el-button @click="decide(r, 'confirm', 0)">拒绝</el-button
              ><el-button type="primary" @click="decide(r, 'confirm', 1)">确认接任</el-button></span
            >
            <span v-if="r.status === 1 && admin"
              ><el-button @click="decide(r, 'audit', 0)">驳回</el-button
              ><el-button type="primary" @click="decide(r, 'audit', 1)">审批通过</el-button></span
            >
            <el-button v-if="r.status < 2 && r.oldId === me.userId" @click="decide(r, 'withdraw', 1)"
              >撤回申请</el-button
            >
          </div>
        </li>
      </ul>
      <el-empty v-if="!rows.length" description="暂无换届记录" />
    </section>
  </main>
</template>
