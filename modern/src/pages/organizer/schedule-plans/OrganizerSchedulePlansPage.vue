<script setup lang="ts">
import { onMounted, ref, computed } from 'vue'
import { useRouter } from 'vue-router'
import { useSchedulePlanStore } from '../../../stores/schedulePlanStore'
import { useToast } from '../../../composables/useToast'
import PageHeader from '../../../components/layout/PageHeader.vue'
import EmptyState from '../../../components/EmptyState.vue'
import ConfirmDialog from '../../../components/ConfirmDialog.vue'
import BaseButton from '../../../components/BaseButton.vue'
import BaseBadge from '../../../components/BaseBadge.vue'
import EntityToolbar from '../../../components/entity-list/EntityToolbar.vue'
import EntityGrid from '../../../components/entity-list/EntityGrid.vue'
import EntityGridCard from '../../../components/entity-list/EntityGridCard.vue'
import EntityTable from '../../../components/entity-list/EntityTable.vue'
import type { EntityColumn } from '../../../components/entity-list/EntityTable.vue'
import SchedulePlanFormModal from './components/SchedulePlanFormModal.vue'
import { coverFor } from '../../../utils/entityCover'
import { CalendarDays, Plus, Trash2 } from '@lucide/vue'
import type { SchedulePlanOut } from '../../../types'

const store = useSchedulePlanStore()
const router = useRouter()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table'>('grid')
const isCreateOpen = ref(false)
const deleteTarget = ref<SchedulePlanOut | null>(null)

onMounted(() => store.fetchPlans())

const filtered = computed(() =>
  store.plans.filter(p =>
    !search.value || p.name.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => store.isLoading && store.plans.length === 0)

function formatDate(iso: string) {
  try { return new Date(iso).toLocaleDateString() } catch { return iso }
}

function statusVariant(s: SchedulePlanOut['status']) {
  return s === 'Published' ? 'success' : 'default'
}

async function handleDelete() {
  if (!deleteTarget.value) return
  try {
    await store.removePlan(deleteTarget.value.id)
    toast.success('Plan deleted')
  } catch {
    toast.error('Failed to delete plan')
  } finally {
    deleteTarget.value = null
  }
}

function openDetail(plan: SchedulePlanOut) {
  router.push(`/organizer/schedule-plans/${plan.id}`)
}

const columns: EntityColumn<SchedulePlanOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'status', label: 'Status', sortable: true },
  { key: 'createdAt', label: 'Created', sortable: true },
]
</script>

<template>
  <div>
    <PageHeader title="Schedule Plans" subtitle="Build and publish training schedules.">
      <BaseButton variant="primary" @click="isCreateOpen = true">
        <Plus class="w-4 h-4" /> New Plan
      </BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
      storage-key="organizer-schedule-plans-view"
      search-placeholder="Search plans…"
      show-refresh
      :loading="store.isLoading"
      @refresh="store.fetchPlans()"
    />

    <EmptyState
      v-if="!initialLoading && !filtered.length"
      :icon="CalendarDays"
      :title="search ? 'No plans match' : 'No schedule plans yet'"
      :description="search ? 'Try a different search term.' : 'Create a plan to start building a training schedule.'"
      :action-label="search ? undefined : 'New Plan'"
      @action="isCreateOpen = true"
    />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(p: SchedulePlanOut) => p.id"
        :loading="initialLoading"
      >
        <template #default="{ item }">
          <EntityGridCard :cover-seed="item.name" @click="openDetail(item)">
            <template #cover-icon>
              <CalendarDays class="w-10 h-10 text-white/90" />
            </template>
            <template #cover-badge>
              <BaseBadge :label="item.status" :variant="statusVariant(item.status)" />
            </template>
            <template #cover-actions>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-red-500/70 flex items-center justify-center"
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
              <p class="text-xs text-text-muted mt-1">Created {{ formatDate(item.createdAt) }}</p>
            </template>
          </EntityGridCard>
        </template>
      </EntityGrid>
      <EntityTable
        v-else
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(p: SchedulePlanOut) => p.id"
        :loading="initialLoading"
        @row-click="openDetail"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(item.name) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ item.name }}</span>
          </div>
        </template>
        <template #cell-status="{ item }">
          <BaseBadge :label="item.status" :variant="statusVariant(item.status)" />
        </template>
        <template #cell-createdAt="{ item }">
          <span class="text-text-secondary">{{ formatDate(item.createdAt) }}</span>
        </template>
        <template #actions="{ item }">
          <button
            class="w-8 h-8 rounded-lg text-text-muted hover:text-red-400 hover:bg-white/10 flex items-center justify-center ml-auto"
            aria-label="Delete plan"
            @click="deleteTarget = item"
          >
            <Trash2 class="w-3.5 h-3.5" />
          </button>
        </template>
      </EntityTable>
    </Transition>

    <SchedulePlanFormModal :open="isCreateOpen" @close="isCreateOpen = false" />

    <ConfirmDialog
      :open="!!deleteTarget"
      title="Delete Plan"
      :message="`Delete &quot;${deleteTarget?.name}&quot;? This cannot be undone.`"
      confirm-label="Delete"
      variant="danger"
      @confirm="handleDelete"
      @cancel="deleteTarget = null"
    />
  </div>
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
