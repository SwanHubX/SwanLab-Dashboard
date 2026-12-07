import { defineConfig } from 'vitest/config'
import json5Plugin from 'vite-plugin-json5'
import path from 'path'

export default defineConfig({
  plugins: [json5Plugin()],
  resolve: {
    alias: {
      '@swanlab-vue': path.resolve(import.meta.dirname, 'vue/src')
    }
  },
  test: {
    environment: 'happy-dom',
    globals: true
  }
})
