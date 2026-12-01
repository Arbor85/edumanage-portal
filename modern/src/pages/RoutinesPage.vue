<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Plus, Dumbbell, Pencil, RotateCw } from '@lucide/vue'
import AppLayout from '../components/layout/AppLayout.vue'
import EntityToolbar from '../components/entity-list/EntityToolbar.vue'
import EntityGrid from '../components/entity-list/EntityGrid.vue'
import EntityGridCard from '../components/entity-list/EntityGridCard.vue'
import EntityTable from '../components/entity-list/EntityTable.vue'
import type { EntityColumn } from '../components/entity-list/EntityTable.vue'
import RoutineFormModal from './RoutinesPage/components/RoutineFormModal.vue'
import { useRoutineStore } from '../stores/routineStore'
import { useExerciseStore } from '../stores/exerciseStore'
import { useToast } from '../composables/useToast'
import { coverFor } from '../utils/entityCover'
import type { RoutineOut } from '../types'

const route = useRoute()
const router = useRouter()
const routineStore = useRoutineStore()
const exerciseStore = useExerciseStore()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table'>('grid')
const isCreateOpen = ref(false)
const editTarget = ref<RoutineOut | null>(null)

onMounted(() => {
  routineStore.fetch()
  exerciseStore.fetch()
})

function openEdit(routine: RoutineOut) {
  editTarget.value = routine
  router.push({ query: { edit: routine.id! } })
}

function openCreate() {
  isCreateOpen.value = true
  router.push({ query: { new: '1' } })
}

watch(() => route.query, async (query) => {
  if (query.edit) {
    if (editTarget.value?.id === query.edit) return
    try {
      editTarget.value = await routineStore.get(query.edit as string)
      isCreateOpen.value = false
    } catch {
      toast.error('Routine not found')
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
  routineStore.routines.filter((r) =>
    !search.value || r.name?.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => routineStore.isLoading && routineStore.routines.length === 0)

const columns: EntityColumn<RoutineOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'exercises', label: 'Exercises', align: 'right', sortable: true, sortFn: (a, b) => (a.excercises?.length ?? 0) - (b.excercises?.length ?? 0) },
  { key: 'note', label: 'Note' },
]
</script>

<template>
  <AppLayout>
    <div class="w-full">
      <div class="pt-2 pb-4 flex items-end justify-between">
        <div>
          <p class="text-xs font-bold tracking-widest uppercase text-text-muted mb-1">Your workouts</p>
          <h1 class="text-3xl font-black text-text-primary dark:text-white">Routines</h1>
        </div>
        <div class="flex items-center gap-2">
          <button
            class="w-10 h-10 flex items-center justify-center rounded-xl bg-surface-card border border-white/10
                   text-text-secondary hover:text-white hover:border-white/20 active:scale-[0.97] transition-all
                   disabled:opacity-50 disabled:cursor-not-allowed"
            :disabled="routineStore.isLoading"
            aria-label="Refresh routines"
            @click="routineStore.fetch()"
          >
            <RotateCw class="w-4 h-4" :class="{ 'animate-spin': routineStore.isLoading }" />
          </button>
          <button
            class="flex items-center gap-1.5 px-4 h-10 bg-primary text-white font-bold text-sm rounded-xl
                   shadow-glow hover:bg-primary-dark active:scale-[0.97] transition-all"
            @click="openCreate"
          >
            <Plus class="w-4 h-4" />
            New Routine
          </button>
        </div>
      </div>

      <EntityToolbar
        v-model:search="search"
        v-model:view="view"
        :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
        storage-key="routines-view"
        search-placeholder="Search routines…"
      />

      <div v-if="!initialLoading && !filtered.length" class="text-center py-16">
        <Dumbbell class="w-10 h-10 text-text-muted mx-auto mb-3" />
        <p class="text-lg font-bold text-white mb-1">
          {{ routineStore.routines.length === 0 ? 'No routines yet' : 'No matches' }}
        </p>
        <p class="text-sm text-text-secondary mb-6">
          {{ routineStore.routines.length === 0
            ? 'Create your first workout routine to get started.'
            : 'Try a different search term.' }}
        </p>
        <button
          v-if="routineStore.routines.length === 0"
          class="px-5 py-2.5 bg-primary/10 border border-primary/30 text-primary font-semibold rounded-xl
                 hover:bg-primary/20 active:scale-[0.97] transition-all text-sm"
          @click="openCreate"
        >
          Create Routine
        </button>
      </div>

      <template v-else>
        <Transition name="view-swap" mode="out-in">
          <EntityGrid
            v-if="view === 'grid'"
            key="grid"
            :items="filtered"
            :row-key="(r: RoutineOut) => r.id ?? ''"
            :loading="initialLoading"
          >
            <template #default="{ item }">
              <EntityGridCard :cover-seed="item.name" @click="openEdit(item)">
                <template #cover-icon>
                  <Dumbbell class="w-10 h-10 text-white/90" />
                </template>
                <template #cover-actions>
                  <button
                    class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-black/40
                           flex items-center justify-center"
                    aria-label="Edit routine"
                    @click="openEdit(item)"
                  >
                    <Pencil class="w-3.5 h-3.5" />
                  </button>
                </template>
                <template #title>
                  <p class="font-bold text-white truncate">{{ item.name }}</p>
                </template>
                <template #meta>
                  <p class="text-xs text-text-muted mt-1 line-clamp-2">
                    {{ item.excercises?.length ?? 0 }}
                    exercise{{ (item.excercises?.length ?? 0) !== 1 ? 's' : '' }}
                    <span v-if="item.note"> · {{ item.note }}</span>
                  </p>
                </template>
              </EntityGridCard>
            </template>
          </EntityGrid>
          <EntityTable
            v-else
            key="table"
            :items="filtered"
            :columns="columns"
            :row-key="(r: RoutineOut) => r.id ?? ''"
            :loading="initialLoading"
            @row-click="openEdit"
          >
            <template #cell-name="{ item }">
              <div class="flex items-center gap-3 min-w-0">
                <span
                  class="w-7 h-7 rounded-lg shrink-0"
                  :style="{ background: coverFor(item.name) }"
                  aria-hidden="true"
                />
                <span class="font-semibold text-white truncate">{{ item.name }}</span>
              </div>
            </template>
            <template #cell-exercises="{ item }">
              <span class="text-text-muted tabular-nums">{{ item.excercises?.length ?? 0 }}</span>
            </template>
            <template #cell-note="{ item }">
              <span class="line-clamp-1 max-w-md text-text-secondary">{{ item.note || '—' }}</span>
            </template>
            <template #actions="{ item }">
              <button
                class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10
                       flex items-center justify-center transition-all ml-auto"
                aria-label="Edit routine"
                @click="openEdit(item)"
              >
                <Pencil class="w-3.5 h-3.5" />
              </button>
            </template>
          </EntityTable>
        </Transition>
      </template>
    </div>

    <RoutineFormModal
      :open="isCreateOpen || editTarget !== null"
      :routine="editTarget"
      @close="router.replace({ query: {} })"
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
  .view-swap-enter-active,
  .view-swap-leave-active { transition: none; }
}
</style>
