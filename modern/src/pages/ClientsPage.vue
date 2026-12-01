<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { usePageTitle } from '../composables/usePageTitle'
usePageTitle('Clients')
import type { ClientOut } from '../types'
import { useClientStore } from '../stores/clientStore'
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
import NudgeButton from '../components/NudgeButton.vue'
import ClientFormModal from './ClientsPage/components/ClientFormModal.vue'
import ConfirmDialog from '../components/ConfirmDialog.vue'
import { coverFor } from '../utils/entityCover'
import { useToast } from '../composables/useToast'
import { Pencil, Trash2, User } from '@lucide/vue'

const clientStore = useClientStore()
const router = useRouter()
const toast = useToast()

const search = ref('')
const view = ref<'grid' | 'table'>('grid')
const isCreateOpen = ref(false)
const editTarget = ref<ClientOut | null>(null)
const deleteTarget = ref<ClientOut | null>(null)
const copiedCode = ref<string | null>(null)

onMounted(() => clientStore.fetch())

function initials(name: string | null): string {
  if (!name) return '?'
  return name.split(' ').map((p) => p[0]).join('').toUpperCase().slice(0, 2)
}

const filtered = computed(() =>
  clientStore.clients.filter((c) =>
    !search.value || c.name?.toLowerCase().includes(search.value.toLowerCase())
  )
)

const initialLoading = computed(() => clientStore.isLoading && clientStore.clients.length === 0)

async function handleDelete() {
  if (!deleteTarget.value?.invitationCode) return
  try {
    await clientStore.remove(deleteTarget.value.invitationCode)
    toast.success('Client removed')
    deleteTarget.value = null
  } catch {
    toast.error('Failed to remove client')
  }
}

async function copyLink(code: string) {
  await navigator.clipboard.writeText(`${window.location.origin}/join/${code}`)
  copiedCode.value = code
  setTimeout(() => { copiedCode.value = null }, 2000)
}

function openDetail(client: ClientOut) {
  router.push(`/coach/clients/${client.invitationCode}`)
}

const columns: EntityColumn<ClientOut>[] = [
  { key: 'name', label: 'Name', sortable: true },
  { key: 'email', label: 'Email', sortable: true },
  { key: 'status', label: 'Status', sortable: true },
]
</script>

<template>
  <AppLayout>
    <PageHeader title="Clients" subtitle="Manage your training clients.">
      <BaseButton variant="primary" @click="isCreateOpen = true">+ Invite Client</BaseButton>
    </PageHeader>

    <EntityToolbar
      v-model:search="search"
      v-model:view="view"
      :views="[{ value: 'grid', label: 'Grid' }, { value: 'table', label: 'Table' }]"
      storage-key="clients-view"
      search-placeholder="Search clients…"
      show-refresh
      :loading="clientStore.isLoading"
      @refresh="clientStore.fetch()"
    />

    <EmptyState v-if="!initialLoading && !filtered.length" :icon="User" title="No clients yet" description="Invite your first client." />

    <Transition v-else name="view-swap" mode="out-in">
      <EntityGrid
        v-if="view === 'grid'"
        key="grid"
        :items="filtered"
        :row-key="(c: ClientOut) => c.invitationCode ?? ''"
        :loading="initialLoading"
        skeleton-height="224px"
      >
        <template #default="{ item }">
          <EntityGridCard :cover-seed="item.name" card-height="h-56" @click="openDetail(item)">
            <template #cover-icon>
              <span class="text-3xl font-black text-white/95 tracking-tight">{{ initials(item.name) }}</span>
            </template>
            <template #cover-badge>
              <BaseBadge :label="item.status ?? 'Invited'" :variant="item.status === 'Active' ? 'success' : 'warning'" />
            </template>
            <template #cover-actions>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-black/40 flex items-center justify-center"
                aria-label="Edit client"
                @click="editTarget = item"
              >
                <Pencil class="w-3.5 h-3.5" />
              </button>
              <button
                class="w-8 h-8 rounded-lg bg-black/20 text-white/90 backdrop-blur-sm hover:bg-red-500/70 flex items-center justify-center"
                aria-label="Remove client"
                @click="deleteTarget = item"
              >
                <Trash2 class="w-3.5 h-3.5" />
              </button>
            </template>
            <template #title>
              <p class="font-bold text-white truncate">{{ item.name }}</p>
            </template>
            <template #meta>
              <p v-if="item.firstName || item.lastName || item.email" class="text-xs text-text-secondary mt-1 truncate">
                <span v-if="item.firstName || item.lastName">
                  {{ [item.firstName, item.lastName].filter(Boolean).join(' ') }}
                </span>
                <span v-if="(item.firstName || item.lastName) && item.email"> · </span>
                <span v-if="item.email">{{ item.email }}</span>
              </p>
              <div
                v-if="item.status === 'Invited' && item.invitationCode"
                class="flex items-center gap-1.5 mt-2 min-w-0"
                @click.stop
              >
                <code class="text-[10px] bg-white/10 rounded px-1.5 py-0.5 font-mono text-text-secondary truncate">
                  {{ item.invitationCode }}
                </code>
                <button class="text-xs text-primary hover:underline shrink-0" @click="copyLink(item.invitationCode!)">
                  {{ copiedCode === item.invitationCode ? '✓ Copied' : 'Copy Link' }}
                </button>
              </div>
            </template>
            <template #footer>
              <NudgeButton :client-id="item.invitationCode ?? ''" />
            </template>
          </EntityGridCard>
        </template>
      </EntityGrid>
      <EntityTable
        v-else
        key="table"
        :items="filtered"
        :columns="columns"
        :row-key="(c: ClientOut) => c.invitationCode ?? ''"
        :loading="initialLoading"
        @row-click="openDetail"
      >
        <template #cell-name="{ item }">
          <div class="flex items-center gap-3 min-w-0">
            <span
              class="w-8 h-8 rounded-full shrink-0 flex items-center justify-center text-xs font-black text-white/95"
              :style="{ background: coverFor(item.name) }"
            >{{ initials(item.name) }}</span>
            <span class="font-semibold text-white truncate">{{ item.name }}</span>
          </div>
        </template>
        <template #cell-email="{ item }">
          <span class="text-text-secondary">{{ item.email || '—' }}</span>
        </template>
        <template #cell-status="{ item }">
          <BaseBadge :label="item.status ?? 'Invited'" :variant="item.status === 'Active' ? 'success' : 'warning'" />
        </template>
        <template #actions="{ item }">
          <div class="flex items-center justify-end gap-1">
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-white hover:bg-white/10 flex items-center justify-center"
              aria-label="Edit client"
              @click="editTarget = item"
            >
              <Pencil class="w-3.5 h-3.5" />
            </button>
            <button
              class="w-8 h-8 rounded-lg text-text-muted hover:text-red-400 hover:bg-white/10 flex items-center justify-center"
              aria-label="Remove client"
              @click="deleteTarget = item"
            >
              <Trash2 class="w-3.5 h-3.5" />
            </button>
          </div>
        </template>
      </EntityTable>
    </Transition>

    <ClientFormModal
      :open="isCreateOpen || editTarget !== null"
      :client="editTarget"
      @close="isCreateOpen = false; editTarget = null"
    />

    <ConfirmDialog
      :open="deleteTarget !== null"
      title="Remove Client"
      message="Remove this client?"
      confirm-label="Remove"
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
