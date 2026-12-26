import { createApp } from 'vue'
import App from './App.vue'
import router from './router'
import { initializeAuth } from './api/auth'
import './style.css'

async function startApp() {
    await initializeAuth()
    createApp(App)
        .use(router)
        .mount('#app')
}

startApp()
