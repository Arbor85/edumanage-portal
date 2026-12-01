<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { usePageTitle } from '../composables/usePageTitle'
usePageTitle('Courses')
import type { CourseOut } from '../types'
import { useCourseStore } from '../stores/courseStore'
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
import CourseCalendarView from './CoursesPage/components/CourseCalendarView.vue'
import CourseFormModal from './CoursesPage/components/CourseFormModal.vue'
import ConfirmDialog from '../components/ConfirmDialog.vue'
import { useToast } from '../composables/useToast'
import { coverFor } from '../utils/entityCover'
import { Plus, GraduationCap, Pencil, Trash2 } from '@lucide/vue'

const route = useRoute()
const router = useRouter()
const courseStore = useCourseStore()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table' | 'calendar'>('grid')
const isCreateOpen = ref(false)
const editTarget = ref<CourseOut | null>(null)
const deleteTarget = ref<CourseOut | null>(null)

onMounted(() => courseStore.fetch())

function openEdit(course: CourseOut) {
  editTarget.value = course
  router.push({ query: { edit: course.id! } })
}

function openCreate() {
  isCreateOpen.value = true
  router.push({ query: { new: '1' } })
}

watch(() => route.query, async (query) => {
  if (query.edit) {
    if (editTarget.value?.id === query.edit) return
    try {
      editTarget.value = await courseStore.get(query.edit as string)
      isCreateOpen.value = false
    } catch {
      toast.error('Course not found')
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
  courseStore.courses.filter((c) =>
    !search.value || c.name?.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => courseStore.isLoading && courseStore.courses.length === 0)

async function handleDelete() {
  if (!deleteTarget.value?.id) return
  try {
    await courseStore.remove(deleteTarget.value.id)
    toast.success('Course deleted')
    deleteTarget.value = null
  } catch {
    toast.error('Failed to delete course')
  }
}

const columns: EntityColumn<CourseOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'type', label: 'Type', sortable: true },
  { key: 'size', label: 'Size', align: 'right', sortable: true },
  { key: 'durationMinutes', label: 'Duration (min)', align: 'right', sortable: true },
]
</script>

<template>
  <AppLayout>
    <PageHeader title="Courses" subtitle="Manage your training programs and courses.">
      <BaseButton variant="primary" @click="openCreate">
        <Plus class="w-4 h-4" /> New Course
      </BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }, { value: 'calendar', label: 'Calendar' }]"
      storage-key="courses-view"
      search-placeholder="Search courses…"
      show-refresh
      :loading="courseStore.isLoading"
      @refresh="courseStore.fetch()"
    />

    <EmptyState v-if="view !== 'calendar' && !initialLoading && !filtered.length" :icon="GraduationCap" title="No courses yet" description="Create your first course." />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(c: CourseOut) => c.id ?? ''"
        :loading="initialLoading"
      >
        <template #default="{ item }">
          <EntityGridCard :cover-seed="item.name" @click="openEdit(item)">
            <template #cover-icon>
              <GraduationCap class="w-10 h-10 text-white/90" />
            </template>
            <template v-if="item.type" #cover-badge>
              <BaseBadge :label="item.type" variant="default" />
            </template>
            <template #cover-actions>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-black/40 flex items-center justify-center"
                aria-label="Edit course"
                @click="openEdit(item)"
              >
                <Pencil class="w-3.5 h-3.5" />
              </button>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-red-500/70 flex items-center justify-center"
                aria-label="Delete course"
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
                {{ item.size ?? '—' }} max · {{ item.durationMinutes ?? '—' }} min
              </p>
              <p v-if="item.description" class="text-xs text-text-secondary mt-1 line-clamp-2">{{ item.description }}</p>
            </template>
          </EntityGridCard>
        </template>
      </EntityGrid>
      <EntityTable
        v-else-if="view === 'table'"
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(c: CourseOut) => c.id ?? ''"
        :loading="initialLoading"
        @row-click="openEdit"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(item.name) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ item.name }}</span>
          </div>
        </template>
        <template #cell-type="{ item }">
          <BaseBadge v-if="item.type" :label="item.type" variant="default" />
          <span v-else class="text-text-muted">—</span>
        </template>
        <template #cell-size="{ item }">
          <span class="text-text-muted tabular-nums">{{ item.size ?? '—' }}</span>
        </template>
        <template #cell-durationMinutes="{ item }">
          <span class="text-text-muted tabular-nums">{{ item.durationMinutes ?? '—' }}</span>
        </template>
        <template #actions="{ item }">
          <div class="flex items-center justify-end gap-1">
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              aria-label="Edit course"
              @click="openEdit(item)"
            >
              <Pencil class="w-3.5 h-3.5" />
            </button>
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-red-400 hover:bg-white/10 flex items-center justify-center"
              aria-label="Delete course"
              @click="deleteTarget = item"
            >
              <Trash2 class="w-3.5 h-3.5" />
            </button>
          </div>
        </template>
      </EntityTable>
      <CourseCalendarView v-else key="calendar" />
    </Transition>

    <CourseFormModal
      :open="isCreateOpen || editTarget !== null"
      :course="editTarget"
      @close="router.replace({ query: {} })"
    />

    <ConfirmDialog
      :open="deleteTarget !== null"
      title="Delete Course"
      message="Delete this course? This cannot be undone."
      confirm-label="Delete"
      variant="danger"
      @confirm="handleDelete"
      @cancel="deleteTarget = null"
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
