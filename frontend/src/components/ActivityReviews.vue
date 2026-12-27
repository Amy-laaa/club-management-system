<script setup>
import { onMounted, ref } from 'vue'
import { ElMessage } from 'element-plus'
import request from '../api/request'
const props = defineProps({ id: Number })
const summary = ref(null),
  score = ref(0),
  content = ref(''),
  saving = ref(false)
async function load() {
  summary.value = await request.get('/activities/' + props.id + '/reviews')
}
async function submit() {
  saving.value = true
  try {
    await request.post('/activities/' + props.id + '/reviews', {
      score: score.value,
      content: content.value.trim(),
    })
    await load()
    ElMessage.success('感谢你的反馈')
  } finally {
    saving.value = false
  }
}
onMounted(load)
</script>
<template>
  <section class="sheet" style="margin-top: 20px" v-if="summary">
    <div class="action-line">
      <h2>活动评价</h2>
      <span class="subtle">共 {{ summary.total }} 条评价</span>
    </div>
    <div v-if="summary.total" class="action-line">
      <strong class="average">{{ summary.average }} / 5</strong>
      <span>满意度 {{ summary.satisfaction }}%　<small>4 星及以上占比</small></span>
    </div>
    <div v-if="summary.canReview" class="review-form">
      <strong>这次活动体验如何？</strong>
      <el-rate
        v-model="score"
        show-text
        :texts="['很不满意', '不满意', '一般', '满意', '非常满意']"
        size="large"
      />
      <el-input
        type="textarea"
        :rows="3"
        v-model="content"
        maxlength="500"
        show-word-limit
        placeholder="写下收获或改进建议，评价不展示姓名"
      />
      <el-button
        type="primary"
        style="margin-top: 14px"
        @click="submit"
        :loading="saving"
        :disabled="!score || !content.trim()"
        >提交评价</el-button
      >
    </div>
    <p class="subtle" v-else>
      {{ summary.mine ? '你已提交本场评价。' : '已签到的参加者可在活动结束后评价一次。' }}
    </p>
    <ul class="stream">
      <li v-for="item in summary.rows" :key="item.id">
        <div class="action-line">
          <strong>{{ item.mine ? '我的评价' : '活动参与者' }}</strong
          ><span class="stamp">{{ item.createdAt.slice(0, 10) }}</span>
        </div>
        <el-rate :model-value="item.score" disabled />
        <p>{{ item.content }}</p>
      </li>
    </ul>
  </section>
</template>
<style scoped>
.average {
  font-size: 22px;
  color: #116a69;
}
.review-form {
  margin-top: 16px;
  padding: 18px;
  background: #f0f7f6;
  border-radius: 10px;
}
.review-form strong {
  display: block;
}
</style>
