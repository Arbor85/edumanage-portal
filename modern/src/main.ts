import { createApp } from 'vue'
import { createAuth0 } from '@auth0/auth0-vue'
import { createPinia } from 'pinia'
import './style.css'
import '@vuepic/vue-datepicker/dist/main.css'
import App from './App.vue'
import router from './router'
import { useWorkoutStore } from './stores/workoutStore'
import { initApiAuth } from './services/apiClient'
import { getPasswordAuthToken, passwordLogout } from './composables/usePasswordAuth'

const app = createApp(App)

app.use(createPinia())
app.use(
  createAuth0({
    domain: import.meta.env.VITE_AUTH0_DOMAIN,
    clientId: import.meta.env.VITE_AUTH0_CLIENT_ID,
    cacheLocation: 'localstorage',
    useRefreshTokens: true,
    authorizationParams: {
      redirect_uri: window.location.origin + '/auth/callback',
      scope: 'openid profile email',
      ...(import.meta.env.VITE_AUTH0_AUDIENCE ? { audience: import.meta.env.VITE_AUTH0_AUDIENCE } : {}),
    },
  })
)
app.use(router)

initApiAuth(
  async () => {
    try {
      return await (app.config.globalProperties.$auth0 as ReturnType<typeof createAuth0>).getAccessTokenSilently()
    } catch {
      return getPasswordAuthToken()
    }
  },
  () => {
    passwordLogout()
    const auth0 = app.config.globalProperties.$auth0 as ReturnType<typeof createAuth0>
    if (auth0.isAuthenticated.value) {
      auth0.logout({ logoutParams: { returnTo: window.location.origin + '/login' } })
    } else if (window.location.pathname !== '/login') {
      window.location.href = '/login'
    }
  },
)

const workoutStore = useWorkoutStore()
workoutStore.restoreFromLocalStorage()

app.mount('#app')
