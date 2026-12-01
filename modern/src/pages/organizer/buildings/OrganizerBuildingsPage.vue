<script setup lang="ts">
import { onMounted, ref, computed, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useSchedulePlanStore } from '../../../stores/schedulePlanStore'
import { useToast } from '../../../composables/useToast'
import PageHeader from '../../../components/layout/PageHeader.vue'
import EmptyState from '../../../components/EmptyState.vue'
import ConfirmDialog from '../../../components/ConfirmDialog.vue'
import BaseButton from '../../../components/BaseButton.vue'
import EntityToolbar from '../../../components/entity-list/EntityToolbar.vue'
import EntityGrid from '../../../components/entity-list/EntityGrid.vue'
import EntityTable from '../../../components/entity-list/EntityTable.vue'
import type { EntityColumn } from '../../../components/entity-list/EntityTable.vue'
import BuildingCard from './components/BuildingCard.vue'
import BuildingFormModal from './components/BuildingFormModal.vue'
import { coverFor } from '../../../utils/entityCover'
import { Building2, Plus, Pencil, Trash2 } from '@lucide/vue'
import type { BuildingOut, BuildingAvailabilityCreate } from '../../../types'

const route = useRoute()
const router = useRouter()
const store = useSchedulePlanStore()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table'>('grid')
const isFormOpen = ref(false)
const editTarget = ref<BuildingOut | null>(null)
const deleteTarget = ref<BuildingOut | null>(null)

onMounted(() => store.fetchBuildings())

watch(() => route.query, async (query) => {
  if (query.edit) {
    if (editTarget.value?.id === query.edit && isFormOpen.value) return
    try {
      editTarget.value = await store.getBuilding(query.edit as string)
      isFormOpen.value = true
    } catch {
      toast.error('Building not found')
      router.replace({ query: {} })
    }
  } else if (query.new) {
    if (isFormOpen.value && !editTarget.value) return
    editTarget.value = null
    isFormOpen.value = true
  } else {
    isFormOpen.value = false
    editTarget.value = null
  }
}, { immediate: true })

const filtered = computed(() =>
  store.buildings.filter(b =>
    !search.value || b.name.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => store.isLoading && store.buildings.length === 0)

function openCreate() {
  editTarget.value = null
  isFormOpen.value = true
  router.push({ query: { new: '1' } })
}

function openEdit(building: BuildingOut) {
  editTarget.value = building
  isFormOpen.value = true
  router.push({ query: { edit: building.id } })
}

async function handleDelete() {
  if (!deleteTarget.value) return
  try {
    await store.removeBuilding(deleteTarget.value.id)
    toast.success('Building deleted')
  } catch {
    toast.error('Failed to delete building')
  } finally {
    deleteTarget.value = null
  }
}

async function handleAddAvailability(buildingId: string, payload: BuildingAvailabilityCreate) {
  await store.addBuildingAvailability(buildingId, payload)
}

async function handleDeleteAvailability(buildingId: string, slotId: string) {
  await store.deleteBuildingAvailability(buildingId, slotId)
}

const columns: EntityColumn<BuildingOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'address', label: 'Address', sortable: true },
  { key: 'capacity', label: 'Capacity', align: 'right', sortable: true },
]
</script>

<template>
  <div>
    <PageHeader title="Buildings" subtitle="Manage training venues and their availability.">
      <BaseButton variant="primary" @click="openCreate">
        <Plus class="w-4 h-4" /> Add Building
      </BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
      storage-key="organizer-buildings-view"
      search-placeholder="Search buildings…"
      show-refresh
      :loading="store.isLoading"
      @refresh="store.fetchBuildings()"
    />

    <EmptyState
      v-if="!initialLoading && !filtered.length"
      :icon="Building2"
      :title="search ? 'No buildings match' : 'No buildings yet'"
      :description="search ? 'Try a different search term.' : 'Add a building to start scheduling sessions.'"
      :action-label="search ? undefined : 'Add Building'"
      @action="openCreate"
    />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(b: BuildingOut) => b.id"
        :loading="initialLoading"
        skeleton-height="240px"
      >
        <template #default="{ item }">
          <BuildingCard
            :building="item"
            :availabilities="store.buildingAvailabilities[item.id] ?? []"
            @edit="openEdit"
            @delete="deleteTarget = item"
            @expand="store.fetchBuildingAvailability(item.id)"
            @add-availability="(payload) => handleAddAvailability(item.id, payload)"
            @delete-availability="(slotId) => handleDeleteAvailability(item.id, slotId)"
          />
        </template>
      </EntityGrid>
      <EntityTable
        v-else
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(b: BuildingOut) => b.id"
        :loading="initialLoading"
        @row-click="openEdit"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(item.name) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ item.name }}</span>
          </div>
        </template>
        <template #cell-address="{ item }">
          <span class="text-text-secondary">{{ item.address || '—' }}</span>
        </template>
        <template #cell-capacity="{ item }">
          <span class="text-text-muted tabular-nums">{{ item.capacity ?? '—' }}</span>
        </template>
        <template #actions="{ item }">
          <div class="flex items-center justify-end gap-1">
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
              @click="deleteTarget = item"
            >
              <Trash2 class="w-3.5 h-3.5" />
            </button>
          </div>
        </template>
      </EntityTable>
    </Transition>

    <BuildingFormModal
      :open="isFormOpen"
      :building="editTarget"
      @close="router.replace({ query: {} })"
    />

    <ConfirmDialog
      :open="!!deleteTarget"
      title="Delete Building"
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
