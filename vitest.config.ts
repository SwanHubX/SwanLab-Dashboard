import { defineConfig } from 'vitest/config'
import json5Plugin from 'vite-plugin-json5'
import path from 'path'

export default defineConfig({
  plugins: [json5Plugin()],
  test: {
    environment: 'happy-dom',
    globals: true,
    alias: {
      '@swanlab-vue': path.resolve(__dirname, 'vue/src')
    }
  }
})
