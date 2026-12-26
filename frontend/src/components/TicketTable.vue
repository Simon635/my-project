<script setup>
import { reactive } from 'vue'

const props = defineProps({
  items: { type: Array, required: true },
  currentUser: { type: Object, default: null },
  technicians: { type: Array, default: () => [] },
})

const emit = defineEmits(['assign', 'change-status'])
const selectedTechnicians = reactive({})

const statusLabels = {
  New: 'Новая',
  InProgress: 'В работе',
  Closed: 'Закрыта',
  Cancelled: 'Отменена',
}

function canChangeStatus(item) {
  return props.currentUser?.role === 'Technician'
    && String(item.assigneeUserId) === String(props.currentUser.id)
}
</script>

<template>
  <div v-if="items.length" class="request-list">
    <article v-for="item in items" :key="item.id" class="request-card">
      <div class="request-main">
        <div class="request-icon">🔧</div>

        <div class="request-info">
          <div class="request-title-row">
            <h3 class="request-title">{{ item.title }}</h3>
            <span class="status" :class="`status-${item.status.toLowerCase()}`">
              {{ statusLabels[item.status] || item.status }}
            </span>
          </div>

          <p>{{ item.description }}</p>

          <div class="request-meta">
            <span>Площадка: {{ item.siteId }}</span>
            <span>№ {{ item.number }}</span>
            <span v-if="item.assigneeUserId">Исполнитель ID: {{ item.assigneeUserId }}</span>
            <span v-else>Исполнитель не назначен</span>
          </div>

          <div v-if="currentUser?.role === 'Dispatcher'" class="ticket-actions">
            <template v-if="!item.assigneeUserId">
              <select v-model="selectedTechnicians[item.id]" aria-label="Исполнитель">
                <option value="">Выберите техника</option>
                <option
                  v-for="technician in technicians"
                  :key="technician.id"
                  :value="technician.id"
                >
                  {{ technician.name }} ({{ technician.login }})
                </option>
              </select>
              <button
                type="button"
                class="secondary-button"
                :disabled="!selectedTechnicians[item.id]"
                @click="emit('assign', item.id, Number(selectedTechnicians[item.id]))"
              >
                Назначить
              </button>
            </template>
          </div>

          <div
            v-if="currentUser?.role === 'Dispatcher' && ['New', 'InProgress'].includes(item.status)"
            class="ticket-actions"
          >
            <button
              type="button"
              class="secondary-button"
              @click="emit('change-status', item.id, 'Cancelled')"
            >
              Отменить заявку
            </button>
          </div>

          <div v-if="canChangeStatus(item)" class="ticket-actions">
            <button
              v-if="item.status === 'New'"
              type="button"
              class="secondary-button"
              @click="emit('change-status', item.id, 'InProgress')"
            >
              Взять в работу
            </button>
            <button
              v-else-if="item.status === 'InProgress'"
              type="button"
              class="secondary-button"
              @click="emit('change-status', item.id, 'Closed')"
            >
              Закрыть заявку
            </button>
          </div>
        </div>
      </div>
    </article>
  </div>

  <div v-else class="empty-state">
    <h3>Заявок пока нет</h3>
    <p>Создайте первую заявку на ремонт оборудования.</p>
  </div>
</template>
