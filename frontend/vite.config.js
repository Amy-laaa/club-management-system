import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

// https://vite.dev/config/
export default defineConfig({
  plugins: [vue()],
  preview: {
    proxy: { '/api': { target: process.env.CLUB_API || 'http://127.0.0.1:8080', changeOrigin: true } },
  },
  server: {
    port: 5173,
    proxy: {
      // 前端所有 /api 请求代理到本地 Spring Boot 后端
      '/api': {
        target: process.env.CLUB_API || 'http://127.0.0.1:8080',
        changeOrigin: true,
      },
    },
  },
})
