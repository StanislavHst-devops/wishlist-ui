import { createApp } from 'vue'
import { createPinia } from 'pinia'
import App from './App.vue'
import router from './router'
import './main.css'

const port = import.meta.env.VITE_PORT || 3000
const app = createApp(App)
app.use(createPinia())
app.use(router)
app.mount('#app')

