import { ref } from 'vue'

const API_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:5000'

export const currentUser = ref(null)
export const authReady = ref(false)

async function fetchWithNetworkMessage(url, options = {}) {
    try {
        return await fetch(`${API_URL}${url}`, {
            credentials: 'include',
            ...options,
        })
    } catch {
        throw new Error('Нет связи с сервером')
    }
}

export async function login(loginValue, password) {
    const response = await fetchWithNetworkMessage('/api/auth/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ login: loginValue, password }),
    })

    const data = await response.json().catch(() => ({}))

    if (!response.ok) {
        throw new Error(data.message || 'Ошибка авторизации')
    }

    currentUser.value = data
    return data
}

export async function getCurrentUser() {
    const response = await fetchWithNetworkMessage('/api/auth/me')
    if (!response.ok) return null
    return response.json()
}

export async function initializeAuth() {
    try {
        currentUser.value = await getCurrentUser()
    } catch {
        currentUser.value = null
    } finally {
        authReady.value = true
    }
}

export async function logout() {
    try {
        const response = await fetchWithNetworkMessage('/api/auth/logout', {
            method: 'POST',
        })

        if (!response.ok) {
            throw new Error('Ошибка при выходе')
        }
    } finally {
        currentUser.value = null
    }
}

export async function getTechnicians() {
    const response = await fetchWithNetworkMessage('/api/auth/technicians')

    if (response.status === 401) {
        window.location.assign('/login')
        throw new Error('Необходима авторизация')
    }

    if (!response.ok) {
        throw new Error('Не удалось загрузить список исполнителей')
    }

    return response.json()
}
