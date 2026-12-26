import { createRouter, createWebHistory } from 'vue-router'
import TicketList from './pages/TicketList.vue'
import TicketNew from './pages/TicketNew.vue'
import Login from './pages/Login.vue'
import { currentUser } from './api/auth'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', component: TicketList },
    {
      path: '/new',
      component: TicketNew,
      meta: { roles: ['Teacher', 'Dispatcher'] },
    },
    { path: '/login', component: Login },
  ],
})

router.beforeEach((to) => {
  const user = currentUser.value

  if (to.meta.roles && !user) return { path: '/login' }
  if (to.meta.roles && !to.meta.roles.includes(user.role)) return { path: '/' }
})

export default router
