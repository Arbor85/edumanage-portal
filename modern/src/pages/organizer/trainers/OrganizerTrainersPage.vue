<script setup lang="ts">
import { onMounted, ref, computed } from 'vue'
import { useOrganizerStore } from '../../../stores/organizerStore'
import { useCourseStore } from '../../../stores/courseStore'
import { useToast } from '../../../composables/useToast'
import PageHeader from '../../../components/layout/PageHeader.vue'
import EmptyState from '../../../components/EmptyState.vue'
import ConfirmDialog from '../../../components/ConfirmDialog.vue'
import BaseButton from '../../../components/BaseButton.vue'
import EntityToolbar from '../../../components/entity-list/EntityToolbar.vue'
import EntityGrid from '../../../components/entity-list/EntityGrid.vue'
import EntityTable from '../../../components/entity-list/EntityTable.vue'
import type { EntityColumn } from '../../../components/entity-list/EntityTable.vue'
import TrainerCard from './components/TrainerCard.vue'
import { coverFor } from '../../../utils/entityCover'
import { Users, Copy, Check, Trash2 } from '@lucide/vue'
import type { AvailabilityCreate, OrganizationMemberOut } from '../../../types'

const organizerStore = useOrganizerStore()
const courseStore = useCourseStore()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table'>('grid')
const copied = ref(false)
const deleteTarget = ref<string | null>(null)

onMounted(async () => {
  await organizerStore.fetchOrg()
  await organizerStore.fetchTrainers()
  await organizerStore.fetchTrainerCourses()
  await courseStore.fetch()
})

function trainerName(t: OrganizationMemberOut): string {
  return [t.firstName, t.lastName].filter(Boolean).join(' ') || t.trainerUserId
}

const filtered = computed(() =>
  organizerStore.trainers.filter(t =>
    !search.value || trainerName(t).toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => organizerStore.isLoading && organizerStore.trainers.length === 0)

async function copyInviteLink() {
  if (!organizerStore.org) return
  await organizerStore.generateInvite()
  const link = `${window.location.origin}/trainer-join/${organizerStore.org.inviteCode}`
  await navigator.clipboard.writeText(link)
  copied.value = true
  setTimeout(() => { copied.value = false }, 2000)
}

async function handleDelete() {
  if (!deleteTarget.value) return
  try {
    await organizerStore.removeTrainer(deleteTarget.value)
    toast.success('Trainer removed')
  } catch {
    toast.error('Failed to remove trainer')
  } finally {
    deleteTarget.value = null
  }
}

async function handleAddAvailability(trainerId: string, payload: AvailabilityCreate) {
  await organizerStore.addTrainerAvailability(trainerId, payload)
}

async function handleDeleteAvailability(trainerId: string, slotId: string) {
  await organizerStore.deleteTrainerAvailability(trainerId, slotId)
}

async function handleAssignCourse(trainerId: string, courseId: string) {
  await organizerStore.addTrainerCourse({ trainerId, courseId })
}

async function handleRemoveCourse(associationId: string) {
  await organizerStore.deleteTrainerCourse(associationId)
}

function trainerCoursesFor(trainerId: string) {
  return organizerStore.trainerCourses.filter(a => a.trainerUserId === trainerId)
}

function availableCoursesFor(trainerId: string) {
  const assigned = new Set(trainerCoursesFor(trainerId).map(a => a.courseId))
  return courseStore.courses.filter(c => c.id && !assigned.has(c.id))
}

function joinedAt(iso: string) {
  try { return new Date(iso).toLocaleDateString() } catch { return iso }
}

const columns: EntityColumn<OrganizationMemberOut>[] = [
  { key: 'name', label: 'Name', sortable: true, sortFn: (a, b) => trainerName(a).localeCompare(trainerName(b)) },
  { key: 'courses', label: 'Courses', align: 'right', sortable: true, sortFn: (a, b) => trainerCoursesFor(a.trainerUserId).length - trainerCoursesFor(b.trainerUserId).length },
  { key: 'joinedAt', label: 'Joined', sortable: true },
]
</script>

<template>
  <div>
    <PageHeader title="Trainers" subtitle="Manage your organization's trainers.">
      <BaseButton variant="secondary" @click="copyInviteLink">
        <component :is="copied ? Check : Copy" class="w-4 h-4" />
        {{ copied ? 'Copied!' : 'Copy Invite Link' }}
      </BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
      storage-key="organizer-trainers-view"
      search-placeholder="Search trainers…"
      show-refresh
      :loading="organizerStore.isLoading"
      @refresh="organizerStore.fetchTrainers()"
    />

    <EmptyState
      v-if="!initialLoading && !filtered.length"
      :icon="Users"
      :title="search ? 'No trainers match' : 'No trainers yet'"
      :description="search ? 'Try a different search term.' : 'Share the invite link so trainers can join your organization.'"
      :action-label="search ? undefined : 'Copy Invite Link'"
      @action="copyInviteLink"
    />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(t: OrganizationMemberOut) => t.trainerUserId"
        :loading="initialLoading"
        skeleton-height="240px"
      >
        <template #default="{ item }">
          <TrainerCard
            :trainer="item"
            :availabilities="organizerStore.trainerAvailabilities[item.trainerUserId] ?? []"
            :trainer-courses="trainerCoursesFor(item.trainerUserId)"
            :available-courses="availableCoursesFor(item.trainerUserId)"
            :all-courses="courseStore.courses"
            @delete="deleteTarget = item.trainerUserId"
            @expand="organizerStore.fetchTrainerAvailability(item.trainerUserId)"
            @add-availability="(payload) => handleAddAvailability(item.trainerUserId, payload)"
            @delete-availability="(id) => handleDeleteAvailability(item.trainerUserId, id)"
            @assign-course="(courseId) => handleAssignCourse(item.trainerUserId, courseId)"
            @remove-course="handleRemoveCourse"
          />
        </template>
      </EntityGrid>
      <EntityTable
        v-else
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(t: OrganizationMemberOut) => t.trainerUserId"
        :loading="initialLoading"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(trainerName(item)) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ trainerName(item) }}</span>
          </div>
        </template>
        <template #cell-courses="{ item }">
          <span class="text-text-muted tabular-nums">{{ trainerCoursesFor(item.trainerUserId).length }}</span>
        </template>
        <template #cell-joinedAt="{ item }">
          <span class="text-text-secondary">{{ joinedAt(item.joinedAt) }}</span>
        </template>
        <template #actions="{ item }">
          <button
            class="w-8 h-8 rounded-lg text-text-muted hover:text-red-400 hover:bg-white/10 flex items-center justify-center ml-auto"
            aria-label="Remove trainer"
            @click="deleteTarget = item.trainerUserId"
          >
            <Trash2 class="w-3.5 h-3.5" />
          </button>
        </template>
      </EntityTable>
    </Transition>

    <ConfirmDialog
      :open="!!deleteTarget"
      title="Remove Trainer"
      message="Remove this trainer from your organization? They will lose access immediately."
      confirm-label="Remove"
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
