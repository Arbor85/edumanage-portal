<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Calendar, Pencil, Trash2 } from '@lucide/vue'

const props = defineProps<{ readonly?: boolean }>()
import { usePageTitle } from '../composables/usePageTitle'
usePageTitle('Plans')
import type { PlanOut } from '../types'
import { usePlanStore } from '../stores/planStore'
import { useClientStore } from '../stores/clientStore'
import { useRoutineStore } from '../stores/routineStore'
import AppLayout from '../components/layout/AppLayout.vue'
import PageHeader from '../components/layout/PageHeader.vue'
import BaseButton from '../components/BaseButton.vue'
import BaseBadge from '../components/BaseBadge.vue'
import EntityToolbar from '../components/entity-list/EntityToolbar.vue'
import EntityGrid from '../components/entity-list/EntityGrid.vue'
import EntityGridCard from '../components/entity-list/EntityGridCard.vue'
import EntityTable from '../components/entity-list/EntityTable.vue'
import type { EntityColumn } from '../components/entity-list/EntityTable.vue'
import EmptyState from '../components/EmptyState.vue'
import PlanFormModal from './PlansPage/components/PlanFormModal.vue'
import ConfirmDialog from '../components/ConfirmDialog.vue'
import { coverFor } from '../utils/entityCover'
import { useToast } from '../composables/useToast'

const route = useRoute()
const router = useRouter()
const planStore = usePlanStore()
const clientStore = useClientStore()
const routineStore = useRoutineStore()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table'>('grid')
const isCreateOpen = ref(false)
const editTarget = ref<PlanOut | null>(null)
const deleteTarget = ref<PlanOut | null>(null)

onMounted(() => {
  planStore.fetch()
  clientStore.fetch()
  routineStore.fetch()
})

function openEdit(plan: PlanOut) {
  editTarget.value = plan
  router.push({ query: { edit: plan.id! } })
}

function openCreate() {
  isCreateOpen.value = true
  router.push({ query: { new: '1' } })
}

watch(() => route.query, async (query) => {
  if (query.edit) {
    if (editTarget.value?.id === query.edit) return
    try {
      editTarget.value = await planStore.get(query.edit as string)
      isCreateOpen.value = false
    } catch {
      toast.error('Plan not found')
      router.replace({ query: {} })
    }
  } else if (query.new) {
    if (isCreateOpen.value) return
    isCreateOpen.value = true
    editTarget.value = null
  } else {
    isCreateOpen.value = false
    editTarget.value = null
  }
}, { immediate: true })

const filtered = computed(() =>
  planStore.plans.filter((p) =>
    !search.value || p.name?.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => planStore.isLoading && planStore.plans.length === 0)

function clientName(id: string | null) {
  return clientStore.clients.find((c) => c.invitationCode === id)?.name ?? id ?? '—'
}

const statusVariant = (s: string | null) =>
  s === 'active' ? 'success' : s === 'inactive' ? 'danger' : 'default'

async function handleDelete() {
  if (!deleteTarget.value?.id) return
  try {
    await planStore.remove(deleteTarget.value.id)
    toast.success('Plan deleted')
    deleteTarget.value = null
  } catch {
    toast.error('Failed to delete plan')
  }
}

async function toggleStatus(plan: PlanOut) {
  try {
    await planStore.updateStatus(plan.id!, plan.status === 'active' ? 'inactive' : 'active')
    toast.success('Status updated')
  } catch {
    toast.error('Failed to update status')
  }
}

const columns: EntityColumn<PlanOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'client', label: 'Client', sortable: true, sortFn: (a, b) => clientName(a.clientId).localeCompare(clientName(b.clientId)) },
  { key: 'status', label: 'Status', sortable: true },
  { key: 'workouts', label: 'Workouts', align: 'right', sortable: true, sortFn: (a, b) => (a.workouts?.length ?? 0) - (b.workouts?.length ?? 0) },
]
</script>

<template>
  <AppLayout>
    <PageHeader
      title="Training Plans"
      :subtitle="props.readonly ? 'Your training plans from your coach.' : 'Design and manage client training plans.'"
    >
      <BaseButton v-if="!props.readonly" variant="primary" @click="openCreate">+ New Plan</BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
      storage-key="plans-view"
      search-placeholder="Search plans…"
      show-refresh
      :loading="planStore.isLoading"
      @refresh="planStore.fetch()"
    />

    <EmptyState v-if="!initialLoading && !filtered.length" :icon="Calendar" title="No plans yet" description="Create your first training plan." />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(p: PlanOut) => p.id ?? ''"
        :loading="initialLoading"
        skeleton-height="208px"
      >
        <template #default="{ item }">
          <EntityGridCard :cover-seed="item.name" card-height="h-52" @click="!props.readonly && openEdit(item)">
            <template #cover-icon>
              <Calendar class="w-10 h-10 text-white/90" />
            </template>
            <template #cover-badge>
              <BaseBadge :label="item.status ?? 'draft'" :variant="statusVariant(item.status)" />
            </template>
            <template v-if="!props.readonly" #cover-actions>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-black/40
                       flex items-center justify-center"
                aria-label="Edit plan"
                @click="openEdit(item)"
              >
                <Pencil class="w-3.5 h-3.5" />
              </button>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-red-500/70
                       flex items-center justify-center"
                aria-label="Delete plan"
                @click="deleteTarget = item"
              >
                <Trash2 class="w-3.5 h-3.5" />
              </button>
            </template>
            <template #title>
              <p class="font-bold text-white truncate">{{ item.name }}</p>
            </template>
            <template #meta>
              <p class="text-xs text-text-muted mt-1 truncate">
                {{ clientName(item.clientId) }} · {{ item.workouts?.length ?? 0 }} workout{{ (item.workouts?.length ?? 0) !== 1 ? 's' : '' }}
              </p>
              <p v-if="item.note" class="text-xs text-text-secondary mt-1 line-clamp-2">{{ item.note }}</p>
            </template>
            <template v-if="!props.readonly" #footer>
              <button
                class="text-xs font-semibold text-primary hover:underline"
                @click="toggleStatus(item)"
              >
                {{ item.status === 'active' ? 'Deactivate' : 'Activate' }}
              </button>
            </template>
          </EntityGridCard>
        </template>
      </EntityGrid>
      <EntityTable
        v-else
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(p: PlanOut) => p.id ?? ''"
        :loading="initialLoading"
        @row-click="!props.readonly && openEdit($event)"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(item.name) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ item.name }}</span>
          </div>
        </template>
        <template #cell-client="{ item }">
          <span class="text-text-secondary">{{ clientName(item.clientId) }}</span>
        </template>
        <template #cell-status="{ item }">
          <BaseBadge :label="item.status ?? 'draft'" :variant="statusVariant(item.status)" />
        </template>
        <template #cell-workouts="{ item }">
          <span class="text-text-muted tabular-nums">{{ item.workouts?.length ?? 0 }}</span>
        </template>
        <template v-if="!props.readonly" #actions="{ item }">
          <div class="flex items-center justify-end gap-1">
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              aria-label="Edit plan"
              @click="openEdit(item)"
            >
              <Pencil class="w-3.5 h-3.5" />
            </button>
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-red-400 hover:bg-white/10 flex items-center justify-center"
              aria-label="Delete plan"
              @click="deleteTarget = item"
            >
              <Trash2 class="w-3.5 h-3.5" />
            </button>
          </div>
        </template>
      </EntityTable>
    </Transition>

    <PlanFormModal
      v-if="!props.readonly"
      :open="isCreateOpen || editTarget !== null"
      :plan="editTarget"
      @close="router.replace({ query: {} })"
    />

    <ConfirmDialog
      :open="deleteTarget !== null"
      title="Delete Plan"
      message="Delete this plan?"
      confirm-label="Delete"
      variant="danger"
      @confirm="handleDelete"
      @cancel="deleteTarget = null"
    />
  </AppLayout>
</template>

<style scoped>
.view-swap-enter-active,
.view-swap-leave-active {
  transition: opacity 200ms ease, transform 200ms ease;
}
.view-swap-enter-from { opacity: 0; transform: translateY(6px); }
.view-swap-leave-to { opacity: 0; transform: translateY(-6px); }

@media (prefers-reduced-motion: reduce) {
  .view-swap-enter-active, .view-swap-leave-active { transition: none; }
}
</style>
