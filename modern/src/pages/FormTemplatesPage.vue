<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { usePageTitle } from '../composables/usePageTitle'
usePageTitle('Form Templates')
import type { FormTemplateOut, StandaloneFormResponseOut } from '../types'
import { useFormTemplateStore } from '../stores/formTemplateStore'
import { useToast } from '../composables/useToast'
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
import FormTemplateFormModal from './FormTemplatesPage/components/FormTemplateFormModal.vue'
import FillTemplateModal from './FormTemplatesPage/components/FillTemplateModal.vue'
import TemplateAnswersModal from './FormTemplatesPage/components/TemplateAnswersModal.vue'
import TemplateSummaryModal from './FormTemplatesPage/components/TemplateSummaryModal.vue'
import { coverFor } from '../utils/entityCover'
import { ClipboardList, Pencil, PenSquare, Eye, BarChart3 } from '@lucide/vue'

const route = useRoute()
const router = useRouter()
const store = useFormTemplateStore()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table'>('grid')
const isCreateOpen = ref(false)
const editTarget = ref<FormTemplateOut | null>(null)

const fillTarget = ref<FormTemplateOut | null>(null)
const editResponse = ref<StandaloneFormResponseOut | null>(null)
const answersTarget = ref<FormTemplateOut | null>(null)
const summaryTarget = ref<FormTemplateOut | null>(null)

onMounted(() => {
  store.fetch()
})

function openEdit(template: FormTemplateOut) {
  editTarget.value = template
  router.push({ query: { edit: template.id } })
}

function openCreate() {
  isCreateOpen.value = true
  router.push({ query: { new: '1' } })
}

function handleEditResponse(template: FormTemplateOut, response: StandaloneFormResponseOut) {
  answersTarget.value = null
  editResponse.value = response
  fillTarget.value = template
}

function closeFillModal() {
  fillTarget.value = null
  editResponse.value = null
}

watch(() => route.query, async (query) => {
  if (query.edit) {
    if (editTarget.value?.id === query.edit) return
    try {
      editTarget.value = await store.get(query.edit as string)
      isCreateOpen.value = false
    } catch {
      toast.error('Form template not found')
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
  store.templates.filter((t) =>
    !search.value || t.name.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => store.isLoading && store.templates.length === 0)

const columns: EntityColumn<FormTemplateOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'fields', label: 'Fields', align: 'right', sortable: true, sortFn: (a, b) => (a.fields?.length ?? 0) - (b.fields?.length ?? 0) },
  { key: 'currentVersion', label: 'Version', align: 'right', sortable: true },
  { key: 'isActive', label: 'Status', align: 'center', sortable: true, sortFn: (a, b) => (b.isActive ? 1 : 0) - (a.isActive ? 1 : 0) },
]
</script>

<template>
  <AppLayout>
    <PageHeader title="Form Templates" subtitle="Define reusable questionnaires to fill in after client sessions.">
      <BaseButton variant="primary" @click="openCreate">+ New Template</BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
      storage-key="form-templates-view"
      search-placeholder="Search templates…"
      show-refresh
      :loading="store.isLoading"
      @refresh="store.fetch()"
    />

    <EmptyState v-if="!initialLoading && !filtered.length" :icon="ClipboardList" title="No templates yet" description="Create your first form template." />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(t: FormTemplateOut) => t.id"
        :loading="initialLoading"
        skeleton-height="208px"
      >
        <template #default="{ item }">
          <EntityGridCard :cover-seed="item.name" card-height="h-52" @click="openEdit(item)">
            <template #cover-icon>
              <ClipboardList class="w-10 h-10 text-white/90" />
            </template>
            <template #cover-badge>
              <BaseBadge :label="item.isActive ? 'Active' : 'Inactive'" :variant="item.isActive ? 'success' : 'default'" />
            </template>
            <template #cover-actions>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-black/40 flex items-center justify-center"
                aria-label="Edit template"
                @click="openEdit(item)"
              >
                <Pencil class="w-3.5 h-3.5" />
              </button>
            </template>
            <template #title>
              <p class="font-bold text-white truncate">{{ item.name }}</p>
            </template>
            <template #meta>
              <p class="text-xs text-text-muted mt-1 truncate">
                {{ item.fields?.length ?? 0 }} field{{ (item.fields?.length ?? 0) !== 1 ? 's' : '' }} · v{{ item.currentVersion }}
              </p>
              <p v-if="item.description" class="text-xs text-text-secondary mt-1 line-clamp-2">{{ item.description }}</p>
            </template>
            <template #footer>
              <div class="flex items-center gap-1">
                <button
                  class="px-2 h-7 rounded-md text-xs font-semibold text-primary hover:bg-primary/10 flex items-center gap-1"
                  @click="fillTarget = item; editResponse = null"
                >
                  <PenSquare class="w-3 h-3" /> Fill
                </button>
                <button
                  class="px-2 h-7 rounded-md text-xs font-semibold text-text-secondary hover:text-white hover:bg-white/5 flex items-center gap-1"
                  @click="answersTarget = item"
                >
                  <Eye class="w-3 h-3" /> Answers
                </button>
                <button
                  class="px-2 h-7 rounded-md text-xs font-semibold text-text-secondary hover:text-white hover:bg-white/5 flex items-center gap-1"
                  @click="summaryTarget = item"
                >
                  <BarChart3 class="w-3 h-3" /> Summary
                </button>
              </div>
            </template>
          </EntityGridCard>
        </template>
      </EntityGrid>
      <EntityTable
        v-else
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(t: FormTemplateOut) => t.id"
        :loading="initialLoading"
        @row-click="openEdit"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span class="w-7 h-7 rounded-lg shrink-0" :style="{ background: coverFor(item.name) }" aria-hidden="true" />
            <span class="font-semibold text-white truncate">{{ item.name }}</span>
          </div>
        </template>
        <template #cell-fields="{ item }">
          <span class="text-text-muted tabular-nums">{{ item.fields?.length ?? 0 }}</span>
        </template>
        <template #cell-currentVersion="{ item }">
          <span class="text-text-muted tabular-nums">v{{ item.currentVersion }}</span>
        </template>
        <template #cell-isActive="{ item }">
          <BaseBadge :label="item.isActive ? 'Active' : 'Inactive'" :variant="item.isActive ? 'success' : 'default'" />
        </template>
        <template #actions="{ item }">
          <div class="flex items-center justify-end gap-1">
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              aria-label="Fill"
              @click="fillTarget = item; editResponse = null"
            >
              <PenSquare class="w-3.5 h-3.5" />
            </button>
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              aria-label="Answers"
              @click="answersTarget = item"
            >
              <Eye class="w-3.5 h-3.5" />
            </button>
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              aria-label="Edit"
              @click="openEdit(item)"
            >
              <Pencil class="w-3.5 h-3.5" />
            </button>
          </div>
        </template>
      </EntityTable>
    </Transition>

    <FormTemplateFormModal
      :open="isCreateOpen || editTarget !== null"
      :template="editTarget"
      @close="router.replace({ query: {} })"
    />

    <FillTemplateModal
      :open="fillTarget !== null"
      :template="fillTarget"
      :existing-response="editResponse"
      @close="closeFillModal"
      @submitted="closeFillModal"
    />

    <TemplateAnswersModal
      :open="answersTarget !== null"
      :template="answersTarget"
      @close="answersTarget = null"
      @edit="(response) => handleEditResponse(answersTarget!, response)"
    />

    <TemplateSummaryModal
      :open="summaryTarget !== null"
      :template="summaryTarget"
      @close="summaryTarget = null"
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
