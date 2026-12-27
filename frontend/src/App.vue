<script setup>
import { ref, computed, watch, onBeforeUnmount } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Bell, School, ArrowDown } from '@element-plus/icons-vue'
import { useUserStore } from './stores/user'
import request from './api/request'

const route = useRoute()
const router = useRouter()
const user = useUserStore()
const unread = ref(0)
const roleVersion = ref(0)
const admin = computed(() => ['SYS_ADMIN', 'UNION_ADMIN'].includes(user.role))
const visible = computed(() => !['/login', '/register'].includes(route.path))
const roles = {
  SYS_ADMIN: '系统管理员',
  UNION_ADMIN: '社联管理员',
  STUDENT: '学生',
  LEADER: '社团负责人',
}
async function sync() {
  const token = user.token
  if (!token) {
    unread.value = 0
    return
  }
  try {
    const res = await request.get('/messages/unread')
    if (token !== user.token) return
    unread.value = res.unread
    if (res.roleCode !== user.role) {
      user.roleCode = res.roleCode
      roleVersion.value++
      localStorage.setItem('roleCode', res.roleCode)
    }
  } catch {
    /* 请求层统一提示 */
  }
}
watch([() => user.token, () => route.fullPath], sync, { immediate: true })
const timer = setInterval(() => {
  if (!document.hidden) sync()
}, 30000)
window.addEventListener('inbox-changed', sync)
onBeforeUnmount(() => {
  clearInterval(timer)
  window.removeEventListener('inbox-changed', sync)
})
function choose(path) {
  if (path === 'logout') {
    user.clear()
    router.replace('/login')
  } else router.push(path)
}
</script>

<template>
  <header v-if="visible" class="campus-nav">
    <div class="campus-inner">
      <router-link to="/clubList" class="brand"
        ><el-icon><School /></el-icon>校园社团</router-link
      >
      <nav>
        <router-link to="/clubList">社团广场</router-link>
        <router-link to="/activityList">活动</router-link>
        <router-link v-if="user.isLogin" to="/notice">公告</router-link>
        <template v-if="user.isLogin">
          <router-link v-if="!admin" to="/myClubs">我的社团</router-link>
          <router-link v-if="!admin" to="/myRegistrations">我的报名</router-link>
          <router-link v-if="admin" to="/applyList">审批工作台</router-link>
          <router-link v-if="admin" to="/stats">统计</router-link>
          <router-link to="/handover">换届</router-link>
        </template>
      </nav>
      <div v-if="user.isLogin" class="account">
        <router-link to="/messages" class="inbox-link">
          <el-badge :value="unread" :hidden="!unread" :max="99"
            ><el-icon :size="19"><Bell /></el-icon
          ></el-badge>
          消息
        </router-link>
        <el-dropdown trigger="click" @command="choose">
          <button class="profile">
            {{ user.realName }} <el-icon><ArrowDown /></el-icon>
          </button>
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item disabled>{{ roles[user.role] }}</el-dropdown-item>
              <el-dropdown-item command="/myClubs">我的社团</el-dropdown-item>
              <el-dropdown-item command="/myRegistrations">我的报名</el-dropdown-item>
              <el-dropdown-item v-if="user.role !== 'LEADER'" command="/leaderApply">{{
                admin ? '负责人审批' : '申请负责人'
              }}</el-dropdown-item>
              <template v-if="user.role === 'LEADER'">
                <el-dropdown-item divided command="/clubCreate">创建社团</el-dropdown-item>
                <el-dropdown-item command="/memberAudit">入社审批</el-dropdown-item>
                <el-dropdown-item command="/members">成员管理</el-dropdown-item>
                <el-dropdown-item command="/managedActivities">管理活动</el-dropdown-item>
                <el-dropdown-item command="/activityCreate">发布活动</el-dropdown-item>
                <el-dropdown-item command="/checkIn">活动签到</el-dropdown-item>
              </template>
              <el-dropdown-item command="/venueApply">场地预约</el-dropdown-item>
              <el-dropdown-item v-if="admin || user.role === 'LEADER'" command="/clubDissolve"
                >社团解散</el-dropdown-item
              >
              <el-dropdown-item divided command="logout">退出登录</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
      </div>
      <div v-else class="account">
        <el-button link @click="choose('/login')">登录</el-button
        ><el-button type="primary" @click="choose('/register')">注册</el-button>
      </div>
    </div>
  </header>
  <router-view :key="route.fullPath + '-' + roleVersion" />
</template>
