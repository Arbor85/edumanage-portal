<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { usePageTitle } from '../composables/usePageTitle'
usePageTitle('Meetings')
import type { MeetingOut } from '../types'
import { useMeetingStore } from '../stores/meetingStore'
import { useClientStore } from '../stores/clientStore'
import { useToast } from '../composables/useToast'
import AppLayout from '../components/layout/AppLayout.vue'
import PageHeader from '../components/layout/PageHeader.vue'
import BaseButton from '../components/BaseButton.vue'
import EntityToolbar from '../components/entity-list/EntityToolbar.vue'
import EntityGrid from '../components/entity-list/EntityGrid.vue'
import EntityGridCard from '../components/entity-list/EntityGridCard.vue'
import EntityTable from '../components/entity-list/EntityTable.vue'
import type { EntityColumn } from '../components/entity-list/EntityTable.vue'
import EmptyState from '../components/EmptyState.vue'
import MeetingCalendar from './MeetingsPage/components/MeetingCalendar.vue'
import MeetingFormModal from './MeetingsPage/components/MeetingFormModal.vue'
import { coverFor } from '../utils/entityCover'
import { CalendarClock, Pencil } from '@lucide/vue'

const route = useRoute()
const router = useRouter()
const meetingStore = useMeetingStore()
const clientStore = useClientStore()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table' | 'calendar'>('grid')
const isCreateOpen = ref(false)
const editTarget = ref<MeetingOut | null>(null)
const prefilledDate = ref('')

onMounted(() => {
  meetingStore.fetch()
  clientStore.fetch()
})

function openEdit(meeting: MeetingOut) {
  editTarget.value = meeting
  router.push({ query: { edit: meeting.id! } })
}

function openCreate() {
  isCreateOpen.value = true
  router.push({ query: { new: '1' } })
}

watch(() => route.query, async (query) => {
  if (query.edit) {
    if (editTarget.value?.id === query.edit) return
    try {
      editTarget.value = await meetingStore.get(query.edit as string)
      isCreateOpen.value = false
      prefilledDate.value = ''
    } catch {
      toast.error('Meeting not found')
      router.replace({ query: {} })
    }
  } else if (query.new) {
    if (isCreateOpen.value) return
    isCreateOpen.value = true
    editTarget.value = null
  } else {
    isCreateOpen.value = false
    editTarget.value = null
    prefilledDate.value = ''
  }
}, { immediate: true })

const filtered = computed(() =>
  meetingStore.meetings.filter((m) =>
    !search.value || m.title?.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => meetingStore.isLoading && meetingStore.meetings.length === 0)

function clientName(id: string | null) {
  return clientStore.clients.find((c) => c.invitationCode === id)?.name ?? '—'
}

function formatDate(iso: string | null) {
  if (!iso) return '—'
  try { return new Date(iso).toLocaleString() } catch { return iso }
}

function onCalendarCreate(date: string) {
  prefilledDate.value = date
  openCreate()
}

const columns: EntityColumn<MeetingOut>[] = [
  { key: 'title', label: 'Title', sortable: true },
  { key: 'client', label: 'Client', sortable: true, sortFn: (a, b) => clientName(a.clientId).localeCompare(clientName(b.clientId)) },
  { key: 'date', label: 'Date', sortable: true, sortFn: (a, b) => (a.date ?? '').localeCompare(b.date ?? '') },
  { key: 'price', label: 'Price', align: 'right', sortable: true },
]
</script>

<template>
  <AppLayout>
    <PageHeader title="Meetings" subtitle="Schedule and track client sessions.">
      <BaseButton variant="primary" @click="openCreate">+ Schedule</BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }, { value: 'calendar', label: 'Calendar' }]"
      storage-key="meetings-view"
      search-placeholder="Search meetings…"
      show-refresh
      :loading="meetingStore.isLoading"
      @refresh="meetingStore.fetch()"
    />

    <EmptyState v-if="view !== 'calendar' && !initialLoading && !filtered.length" :icon="CalendarClock" title="No meetings yet" description="Schedule your first session." />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(m: MeetingOut) => m.id ?? ''"
        :loading="initialLoading"
      >
        <template #default="{ item }">
          <EntityGridCard :cover-seed="item.title" @click="openEdit(item)">
            <template #cover-icon>
              <CalendarClock class="w-10 h-10 text-white/90" />
            </template>
            <template #cover-actions>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-black/40 flex items-center justify-center"
                aria-label="Edit meeting"
                @click="openEdit(item)"
              >
                <Pencil class="w-3.5 h-3.5" />
              </button>
            </template>
            <template #title>
              <p class="font-bold text-white truncate">{{ item.title }}</p>
            </template>
            <template #meta>
              <p class="text-xs text-text-muted mt-1 truncate">{{ clientName(item.clientId) }}</p>
              <p class="text-xs text-text-secondary mt-1 truncate">{{ formatDate(item.date) }}</p>
            </template>
          </EntityGridCard>
        </template>
      </EntityGrid>
      <EntityTable
        v-else-if="view === 'table'"
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(m: MeetingOut) => m.id ?? ''"
        :loading="initialLoading"
        @row-click="openEdit"
      >
        <template #cell-title="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(item.title) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ item.title }}</span>
          </div>
        </template>
        <template #cell-client="{ item }">
          <span class="text-text-secondary">{{ clientName(item.clientId) }}</span>
        </template>
        <template #cell-date="{ item }">
          <span class="text-text-secondary">{{ formatDate(item.date) }}</span>
        </template>
        <template #cell-price="{ item }">
          <span class="text-text-muted tabular-nums">{{ item.price ?? '—' }}</span>
        </template>
        <template #actions="{ item }">
          <button
            class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center ml-auto"
            aria-label="Edit meeting"
            @click="openEdit(item)"
          >
            <Pencil class="w-3.5 h-3.5" />
          </button>
        </template>
      </EntityTable>
      <MeetingCalendar v-else key="calendar" :meetings="filtered" @edit="openEdit" @create="onCalendarCreate" />
    </Transition>

    <MeetingFormModal
      :open="isCreateOpen || editTarget !== null"
      :meeting="editTarget"
      :prefilled-date="prefilledDate"
      @close="router.replace({ query: {} })"
    />
  </AppLayout>
</template>

<style scoped>
.view-swap-enter-active,
.view-swap-leave-active { transition: opacity 200ms ease, transform 200ms ease; }
.view-swap-enter-from { opacity: 0; transform: translateY(6px); }
.view-swap-leave-to { opacity: 0; transform: translateY(-6px); }

@media (prefers-reduced-motion: reduce) {
  .view-swap-enter-active, .view-swap-leave-active { transition: none; }
}
</style>
