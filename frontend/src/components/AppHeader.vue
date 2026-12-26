<script setup>
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { currentUser, logout } from '../api/auth'

const route = useRoute()
const router = useRouter()
const logoutError = ref('')

async function handleLogout() {
  logoutError.value = ''
  try {
    await logout()
    await router.push('/login')
  } catch (error) {
    logoutError.value = error.message || 'Не удалось выйти'
  }
}
</script>

<template>
  <header class="header">
    <div class="header-content">
      <RouterLink to="/" class="brand">
        <span class="brand-icon">М</span>
        <span>МедиаРемонт</span>
      </RouterLink>

      <nav class="navigation">
        <RouterLink to="/" class="nav-link" :class="{ active: route.path === '/' }">
          Заявки
        </RouterLink>

        <RouterLink to="/new" class="nav-link" :class="{ active: route.path === '/new' }">
          Создать заявку
        </RouterLink>

        <template v-if="currentUser">
          <span class="nav-link">
            {{ currentUser.name || currentUser.login }} · {{ currentUser.role }}
          </span>
          <button type="button" class="nav-link" @click="handleLogout">
            Выйти
          </button>
        </template>

        <RouterLink
          v-else
          to="/login"
          class="nav-link"
          :class="{ active: route.path === '/login' }"
        >
          Войти
        </RouterLink>
      </nav>
    </div>
    <p v-if="logoutError" role="alert">{{ logoutError }}</p>
  </header>
</template>
