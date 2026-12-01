<script setup lang="ts">
import { ref, computed, watch, onMounted } from 'vue'
import { usePageTitle } from '../composables/usePageTitle'
usePageTitle('Exercises')
import { useExerciseStore } from '../stores/exerciseStore'
import { useAuthStore } from '../stores/authStore'
import type { ExcerciseOut } from '../types'
import BaseSelect from '../components/BaseSelect.vue'
import BaseBadge from '../components/BaseBadge.vue'
import PageHeader from '../components/layout/PageHeader.vue'
import AppLayout from '../components/layout/AppLayout.vue'
import BaseButton from '../components/BaseButton.vue'
import EntityToolbar from '../components/entity-list/EntityToolbar.vue'
import EntityTable from '../components/entity-list/EntityTable.vue'
import type { EntityColumn } from '../components/entity-list/EntityTable.vue'
import EmptyState from '../components/EmptyState.vue'
import ExerciseGrid from './ExercisesPage/components/ExerciseGrid.vue'
import ExerciseFormModal from './ExercisesPage/components/ExerciseFormModal.vue'
import ExerciseDetailModal from './ExercisesPage/components/ExerciseDetailModal.vue'
import ConfirmDialog from '../components/ConfirmDialog.vue'
import MuscleDistributionDialog from '../components/MuscleDistributionDialog.vue'
import { useToast } from '../composables/useToast'
import { coverFor } from '../utils/entityCover'
import { Pencil, Trash2, Eye, EyeOff, Dumbbell } from '@lucide/vue'

const exerciseStore = useExerciseStore()
const authStore = useAuthStore()
const toast = useToast()

const canManage = computed(() => authStore.hasPermission('manage:exercise'))

const search = ref('')
const muscleFilter = ref('')
const tagFilter = ref('')
const view = ref<'grid' | 'table'>('grid')
const displayCount = ref(8)
const isCreateOpen = ref(false)
const editTarget = ref<ExcerciseOut | null>(null)
const detailTarget = ref<ExcerciseOut | null>(null)
const confirmDeleteTarget = ref<ExcerciseOut | null>(null)
const muscleDialogTarget = ref<ExcerciseOut | null>(null)

onMounted(() => exerciseStore.fetch())

const filteredExercises = computed(() =>
  exerciseStore.filtered(search.value, muscleFilter.value, tagFilter.value)
)

const visibleExercises = computed(() => filteredExercises.value.slice(0, displayCount.value))
const hasMore = computed(() => displayCount.value < filteredExercises.value.length)
const initialLoading = computed(() => exerciseStore.isLoading && exerciseStore.exercises.length === 0)

watch([search, muscleFilter, tagFilter], () => { displayCount.value = 8 })

const muscleOptions = computed(() => {
  const muscles = new Set(exerciseStore.exercises.flatMap((e) => e.primaryMuscle ? [e.primaryMuscle] : []))
  return [{ value: '', label: 'All Muscle Groups' }, ...[...muscles].map((m) => ({ value: m, label: m }))]
})

async function handleDelete(ex: ExcerciseOut) {
  try {
    await exerciseStore.remove(ex.id)
    toast.success('Exercise deleted')
    confirmDeleteTarget.value = null
  } catch {
    toast.error('Failed to delete exercise')
  }
}

async function handleToggleActive(ex: ExcerciseOut) {
  try {
    await exerciseStore.setActive(ex.id, !ex.isActive)
    toast.success(ex.isActive ? 'Exercise deactivated' : 'Exercise activated')
  } catch {
    toast.error('Failed to update exercise')
  }
}

function handleCardClick(ex: ExcerciseOut) {
  if (canManage.value) {
    editTarget.value = ex
    detailTarget.value = null
  } else {
    detailTarget.value = ex
  }
}

function openEdit(ex: ExcerciseOut) {
  editTarget.value = ex
  detailTarget.value = null
}

const columns: EntityColumn<ExcerciseOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'primaryMuscle', label: 'Primary Muscle', sortable: true },
  { key: 'activityType', label: 'Type', sortable: true },
  { key: 'isActive', label: 'Status', align: 'center', sortable: true, sortFn: (a, b) => (b.isActive ? 1 : 0) - (a.isActive ? 1 : 0) },
]
</script>

<template>
  <AppLayout>
    <PageHeader title="Exercise Library" subtitle="Discover and manage exercises.">
      <BaseButton v-if="canManage" variant="primary" @click="isCreateOpen = true">+ New Exercise</BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
      storage-key="exercises-view"
      search-placeholder="Search by name, muscle or tag…"
      show-refresh
      :loading="exerciseStore.isLoading"
      @refresh="exerciseStore.fetch()"
    >
      <template #filters>
        <BaseSelect v-model="muscleFilter" :options="muscleOptions" class="w-48" />
      </template>
    </EntityToolbar>

    <EmptyState v-if="!initialLoading && !filteredExercises.length" :icon="Dumbbell" title="No exercises found" description="Try adjusting your search or filters." />

    <Transition v-else name="view-swap" mode="out-in">
      <div v-if="view === 'grid'" key="grid">
        <ExerciseGrid
          :exercises="visibleExercises"
          :loading="initialLoading"
          :can-manage="canManage"
          @edit="handleCardClick"
          @delete="(ex) => (confirmDeleteTarget = ex)"
          @toggle-active="handleToggleActive"
          @open-muscle-dialog="(ex) => (muscleDialogTarget = ex)"
        />
        <div v-if="hasMore && !initialLoading" class="flex justify-center mt-8">
          <BaseButton variant="secondary" @click="displayCount += 8">Load More Exercises</BaseButton>
        </div>
      </div>
      <EntityTable
        v-else
        key="table"
        :items="filteredExercises"
        :columns="columns"
        :row-key="(e: ExcerciseOut) => String(e.id)"
        :loading="initialLoading"
        @row-click="handleCardClick"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(item.name) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ item.name }}</span>
          </div>
        </template>
        <template #cell-primaryMuscle="{ item }">
          <span class="text-text-secondary">{{ item.primaryMuscle || '—' }}</span>
        </template>
        <template #cell-activityType="{ item }">
          <BaseBadge :label="item.activityType" variant="default" />
        </template>
        <template #cell-isActive="{ item }">
          <BaseBadge :label="item.isActive ? 'Active' : 'Inactive'" :variant="item.isActive ? 'success' : 'default'" />
        </template>
        <template v-if="canManage" #actions="{ item }">
          <div class="flex items-center justify-end gap-1">
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              :aria-label="item.isActive ? 'Deactivate' : 'Activate'"
              @click="handleToggleActive(item)"
            >
              <Eye v-if="item.isActive" class="w-3.5 h-3.5" />
              <EyeOff v-else class="w-3.5 h-3.5" />
            </button>
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              aria-label="Edit"
              @click="openEdit(item)"
            >
              <Pencil class="w-3.5 h-3.5" />
            </button>
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-red-400 hover:bg-white/10 flex items-center justify-center"
              aria-label="Delete"
              @click="confirmDeleteTarget = item"
            >
              <Trash2 class="w-3.5 h-3.5" />
            </button>
          </div>
        </template>
      </EntityTable>
    </Transition>

    <ExerciseFormModal
      :open="isCreateOpen || editTarget !== null"
      :exercise="editTarget"
      @close="isCreateOpen = false; editTarget = null"
    />

    <ExerciseDetailModal
      :open="detailTarget !== null"
      :exercise="detailTarget"
      :can-edit="canManage"
      @close="detailTarget = null"
      @edit="openEdit(detailTarget!)"
    />

    <ConfirmDialog
      :open="confirmDeleteTarget !== null"
      title="Delete Exercise"
      message="Are you sure you want to delete this exercise?"
      confirm-label="Delete"
      variant="danger"
      @confirm="handleDelete(confirmDeleteTarget!)"
      @cancel="confirmDeleteTarget = null"
    />

    <MuscleDistributionDialog
      :open="muscleDialogTarget !== null"
      :exercise="muscleDialogTarget"
      @close="muscleDialogTarget = null"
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
